import AppIntents
import SwiftUI
import UIKit
import WidgetKit

@main
struct TrackerWidgets: WidgetBundle {
    var body: some Widget {
        SquaresWidget()
        BodySquaresWidget()
        StreakWidget()
        BodyValuesWidget()
        TaskWeekWidget()
        TasksWidget()
        TwoCurvesWidget()
        FourCurvesWidget()
        RingsWidget()
    }
}

// Each widget only has a name and an id. The app's own code draws all of them, so they always match it.
struct SquaresWidget: Widget {
    var body: some WidgetConfiguration {
        mirror("two", "Week and squares", "Your week, streaks and every day so far.")
    }
}
struct BodySquaresWidget: Widget {
    var body: some WidgetConfiguration {
        mirror("m1", "Body and squares", "Today's muscles beside your squares.")
    }
}
struct StreakWidget: Widget {
    var body: some WidgetConfiguration {
        mirror("d6", "Streak and both bodies", "Your streak, week and two values beside both bodies.")
    }
}
struct BodyValuesWidget: Widget {
    var body: some WidgetConfiguration {
        mirror("g0", "Body and values", "Today's muscles beside two values.")
    }
}
struct TaskWeekWidget: Widget {
    var body: some WidgetConfiguration {
        mirror("a2x", "Tasks with the week", "Tap a task to tick it off.")
    }
}
struct TasksWidget: Widget {
    var body: some WidgetConfiguration {
        mirror("a2", "Tasks", "Tap a task to tick it off.")
    }
}
struct TwoCurvesWidget: Widget {
    var body: some WidgetConfiguration {
        mirror("c8", "Two curves", "Two values around today's muscles.")
    }
}
struct FourCurvesWidget: Widget {
    var body: some WidgetConfiguration {
        mirror("c7", "Four curves", "Four values around today's muscles.")
    }
}
struct RingsWidget: Widget {
    var body: some WidgetConfiguration {
        mirror("r2", "Body and rings", "Three values as rings.")
    }
}

/// A plain widget, with nothing to edit on the Home Screen. An editable one has to be looked up by iOS through App Intents before its
/// picture is asked for, and on an iPhone where the app was signed with Feather that stopped working: only the empty stand-in showed.
/// The kind is a new name on purpose, so iOS doesn't carry anything over from the editable ones.
@MainActor
private func mirror(_ id: String, _ name: String, _ about: String) -> some WidgetConfiguration {
    StaticConfiguration(kind: "mirror." + id, provider: MirrorProvider(id: id)) { MirrorView(entry: $0) }
        .configurationDisplayName(name)
        .description(about)
        .supportedFamilies([.systemMedium])
        .contentMarginsDisabled()
}

// MARK: Timeline

struct MirrorEntry: TimelineEntry {
    enum Problem {
        case notShared, notOpened, notDrawn
    }

    let date: Date
    var key = ""
    var picture: Picture?
    var problem = Problem.notDrawn
}

struct MirrorProvider: TimelineProvider {
    let id: String

    func placeholder(in context: Context) -> MirrorEntry { entry(Date(), sample: true) }

    func getSnapshot(in context: Context, completion: @escaping (MirrorEntry) -> Void) {
        completion(entry(Date(), sample: context.isPreview))
    }

    /// Today, asked for again every hour, and sooner when it couldn't be drawn. From six in the evening the next day comes along too,
    /// so it starts at midnight by itself. Before that it would only double the time a change in the app takes to show.
    func getTimeline(in context: Context, completion: @escaping (Timeline<MirrorEntry>) -> Void) {
        let now = Date()
        var entries = [entry(now)]
        let calendar = Calendar.current
        if calendar.component(.hour, from: now) >= 18, let later = calendar.date(byAdding: .day, value: 1, to: now) {
            entries.append(entry(calendar.startOfDay(for: later)))
        }
        let wait: TimeInterval = entries.allSatisfy { $0.picture != nil } ? 60 * 60 : 5 * 60
        completion(Timeline(entries: entries, policy: .after(now.addingTimeInterval(wait))))
    }

    /// The widget gallery shows an empty challenge when there's nothing from the app yet.
    private func entry(_ date: Date, sample: Bool = false) -> MirrorEntry {
        if !sample, WidgetBox.state() == nil {
            return MirrorEntry(date: date, problem: WidgetBox.works ? .notOpened : .notShared)
        }
        let key = WidgetBox.key(date)
        return MirrorEntry(date: date, key: key, picture: Engine.shared.draw(id, day: key))
    }
}

// MARK: View

struct MirrorView: View {
    let entry: MirrorEntry

    // iOS blanks out pictures in the stand-in it shows first. This one is already the real picture, so it can stay visible.
    // A new picture replaces the old one at once. Fading between them would make a count that already changed flicker.
    var body: some View { shown.unredacted().transaction { $0.animation = nil } }

    @ViewBuilder private var shown: some View {
        if let picture = entry.picture {
            GeometryReader { box in
                let scale = min(box.size.width / Drawing.space.width, box.size.height / Drawing.space.height)
                let size = CGSize(width: Drawing.space.width * scale, height: Drawing.space.height * scale)
                ZStack(alignment: .topLeading) {
                    art(picture.image).frame(width: size.width, height: size.height)
                    ForEach(picture.cells, id: \.id) { cell in
                        Group {
                            if picture.opens {
                                Link(destination: Tap(day: entry.key, task: cell.id, on: !cell.done).url) {
                                    art(cell.done ? cell.on : cell.off).contentShape(Rectangle())
                                }
                            } else {
                                Toggle(isOn: cell.done, intent: TickInWidget(day: entry.key, task: cell.id)) { Text(cell.name) }
                                    .toggleStyle(CellStyle(cell: cell, picture: picture, scale: scale, box: box.size))
                            }
                        }
                        .accessibilityLabel(Text(cell.name))
                        .accessibilityValue(Text(cell.done ? "Done" : "Not done"))
                        .frame(width: cell.frame.width * scale, height: cell.frame.height * scale)
                        .offset(x: cell.frame.minX * scale, y: cell.frame.minY * scale)
                    }
                }
                .frame(width: size.width, height: size.height, alignment: .topLeading)
                .position(x: box.size.width / 2, y: box.size.height / 2)
            }
            .containerBackground(for: .widget) {
                backdrop(picture)
            }
        } else {
            Text(message)
                .font(.subheadline)
                .multilineTextAlignment(.center)
                .foregroundStyle(.white)
                .padding()
                .containerBackground(for: .widget) {
                    LinearGradient(colors: [Color(parts: [0.17, 0.07, 0.1]), Color(parts: [0.05, 0.02, 0.03])],
                                   startPoint: .top, endPoint: .bottom)
                }
        }
    }

    private var message: String {
        switch entry.problem {
        case .notShared: "This copy of 75Tracker can't share with its widgets. Sign it again and keep its app extensions."
        case .notOpened: "Open 75Tracker once to fill this widget."
        case .notDrawn: "This widget couldn't be drawn. Open 75Tracker to try again."
        }
    }
}

@MainActor @ViewBuilder
private func art(_ image: UIImage) -> some View {
    // Tinted and clear Home Screens keep the widget's own colors.
    if #available(iOS 18.0, *) {
        Image(uiImage: image).resizable().widgetAccentedRenderingMode(.fullColor)
    } else {
        Image(uiImage: image).resizable()
    }
}

/// Shows a task ticked or not the moment it's tapped.
/// The count changes in the same moment, before the widget is drawn again: the new one is already here, hidden until the tap.
struct CellStyle: ToggleStyle {
    let cell: Picture.Cell
    let picture: Picture
    let scale: CGFloat
    let box: CGSize

    func makeBody(configuration: Configuration) -> some View {
        art(configuration.isOn ? cell.on : cell.off)
            .contentShape(Rectangle())
            .overlay(alignment: .topLeading) {
                if let count = cell.count {
                    CountPatch(count: count, picture: picture, scale: scale, box: box)
                        .offset(x: (picture.countArea.minX - cell.frame.minX) * scale, y: (picture.countArea.minY - cell.frame.minY) * scale)
                        .opacity(configuration.isOn == cell.done ? 0 : 1)
                }
            }
    }
}

/// A count with the widget's own background behind it, so it covers the count below.
struct CountPatch: View {
    // Tinted and clear Home Screens take the background away. The count then changes when the widget is drawn again.
    @Environment(\.widgetRenderingMode) private var mode
    let count: UIImage
    let picture: Picture
    let scale: CGFloat
    let box: CGSize

    var body: some View {
        let area = picture.countArea
        let top = (box.height - Drawing.space.height * scale) / 2 + area.minY * scale
        ZStack(alignment: .topLeading) {
            if mode == .fullColor {
                // The whole widget's background, moved so the part behind the count is the part that shows.
                backdrop(picture).frame(width: area.width * scale, height: box.height).offset(y: -top)
                art(count).frame(width: area.width * scale, height: area.height * scale)
            }
        }
        .frame(width: area.width * scale, height: area.height * scale, alignment: .topLeading)
        .clipped()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

private func backdrop(_ picture: Picture) -> LinearGradient {
    LinearGradient(colors: picture.background.map(Color.init(parts:)), startPoint: .top, endPoint: .bottom)
}

extension Color {
    init(parts: [Double]) {
        self.init(red: parts[0], green: parts[1], blue: parts[2])
    }
}
