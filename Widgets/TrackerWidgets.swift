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

// Each widget only has a name, an id and an edit sheet. The app's own code draws all of them, so they always match it.
struct SquaresWidget: Widget {
    var body: some WidgetConfiguration {
        mirror("two", SquaresIntent.self, "Week and squares", "Your week, streaks and every day so far.")
    }
}
struct BodySquaresWidget: Widget {
    var body: some WidgetConfiguration {
        mirror("m1", BodySquaresIntent.self, "Body and squares", "Today's muscles beside your squares.")
    }
}
struct StreakWidget: Widget {
    var body: some WidgetConfiguration {
        mirror("d6", StreakIntent.self, "Streak and both bodies", "Your streak, week and two values beside both bodies.")
    }
}
struct BodyValuesWidget: Widget {
    var body: some WidgetConfiguration {
        mirror("g0", BodyValuesIntent.self, "Body and values", "Today's muscles beside two values.")
    }
}
struct TaskWeekWidget: Widget {
    var body: some WidgetConfiguration {
        mirror("a2x", TaskWeekIntent.self, "Tasks with the week", "Tap a task to tick it off.")
    }
}
struct TasksWidget: Widget {
    var body: some WidgetConfiguration {
        mirror("a2", TasksIntent.self, "Tasks", "Tap a task to tick it off.")
    }
}
struct TwoCurvesWidget: Widget {
    var body: some WidgetConfiguration {
        mirror("c8", TwoCurvesIntent.self, "Two curves", "Two values around today's muscles.")
    }
}
struct FourCurvesWidget: Widget {
    var body: some WidgetConfiguration {
        mirror("c7", FourCurvesIntent.self, "Four curves", "Four values around today's muscles.")
    }
}
struct RingsWidget: Widget {
    var body: some WidgetConfiguration {
        mirror("r2", RingsIntent.self, "Body and rings", "Three values as rings.")
    }
}

/// Every widget's id, the ones with tasks first.
let mirrors = ["a2", "a2x", "two", "m1", "d6", "g0", "c8", "c7", "r2"]

@MainActor
private func mirror<I: WidgetConfigurationIntent & Mirrored>(
    _ id: String, _ intent: I.Type, _ name: String, _ about: String
) -> some WidgetConfiguration {
    AppIntentConfiguration(kind: id, intent: intent, provider: MirrorProvider<I>(id: id)) { MirrorView(entry: $0) }
        .configurationDisplayName(name)
        .description(about)
        .supportedFamilies([.systemMedium])
        .contentMarginsDisabled()
}

// MARK: Timeline

struct MirrorEntry: TimelineEntry {
    enum Problem {
        case loading, notShared, notOpened, notDrawn
    }

    let date: Date
    var widget = ""
    var key = ""
    var picture: Picture?
    var problem = Problem.notDrawn
}

struct MirrorProvider<I: WidgetConfigurationIntent & Mirrored>: AppIntentTimelineProvider {
    let id: String

    /// Shown for a moment, on every widget at once. It stays empty, so it costs nothing.
    func placeholder(in context: Context) -> MirrorEntry { MirrorEntry(date: Date(), problem: .loading) }

    func snapshot(for intent: I, in context: Context) async -> MirrorEntry {
        entries([Date()], intent.picks.json, sample: context.isPreview)[0]
    }

    /// Now and the next midnight, so a new day starts by itself. The system asks again every hour too, and sooner for one
    /// that couldn't be drawn.
    func timeline(for intent: I, in context: Context) async -> Timeline<MirrorEntry> {
        let now = Date()
        let calendar = Calendar.current
        let later = calendar.date(byAdding: .day, value: 1, to: now).map(calendar.startOfDay)
        let entries = self.entries([now] + (later.map { [$0] } ?? []), intent.picks.json)
        let wait: TimeInterval = entries.allSatisfy { $0.picture != nil } ? 60 * 60 : 5 * 60
        return Timeline(entries: entries, policy: .after(now.addingTimeInterval(wait)))
    }

    /// The widget gallery shows an empty challenge when there's nothing from the app yet.
    private func entries(_ dates: [Date], _ picks: String, sample: Bool = false) -> [MirrorEntry] {
        if !sample, WidgetBox.state() == nil {
            let problem: MirrorEntry.Problem = WidgetBox.works ? .notOpened : .notShared
            return dates.map { MirrorEntry(date: $0, problem: problem) }
        }
        let keys = dates.map(WidgetBox.key)
        let pictures = Engine.shared.draw(id, days: keys, picks: picks)
        return dates.indices.map { MirrorEntry(date: dates[$0], widget: id, key: keys[$0], picture: pictures[$0]) }
    }
}

// MARK: View

struct MirrorView: View {
    let entry: MirrorEntry

    var body: some View {
        if let picture = entry.picture {
            GeometryReader { box in
                let scale = min(box.size.width / Drawing.space.width, box.size.height / Drawing.space.height)
                let size = CGSize(width: Drawing.space.width * scale, height: Drawing.space.height * scale)
                ZStack(alignment: .topLeading) {
                    art(picture.image).frame(width: size.width, height: size.height)
                    ForEach(picture.cells, id: \.id) { cell in
                        Toggle(isOn: cell.done, intent: TickTask(day: entry.key, task: cell.id, widget: entry.widget)) { Text(cell.name) }
                            .toggleStyle(CellStyle(cell: cell))
                            .frame(width: cell.frame.width * scale, height: cell.frame.height * scale)
                            .offset(x: cell.frame.minX * scale, y: cell.frame.minY * scale)
                    }
                }
                .frame(width: size.width, height: size.height, alignment: .topLeading)
                .position(x: box.size.width / 2, y: box.size.height / 2)
            }
            .containerBackground(for: .widget) {
                LinearGradient(colors: picture.background.map(Color.init(parts:)), startPoint: .top, endPoint: .bottom)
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
        case .loading: ""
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
struct CellStyle: ToggleStyle {
    let cell: Picture.Cell

    func makeBody(configuration: Configuration) -> some View {
        art(configuration.isOn ? cell.on : cell.off)
            .contentShape(Rectangle())
            .accessibilityLabel(Text(cell.name))
            .accessibilityValue(Text(configuration.isOn ? "Done" : "Not done"))
    }
}

extension Color {
    init(parts: [Double]) {
        self.init(red: parts[0], green: parts[1], blue: parts[2])
    }
}

// MARK: Ticking

/// Leaves a tick for the app, which stays the one place where days are kept. The widgets count it in until the app opens.
struct TickTask: AppIntent {
    static let title: LocalizedStringResource = "Tick a task"
    static let isDiscoverable: Bool = false

    @Parameter(title: "Day") var day: String
    @Parameter(title: "Task") var task: String
    @Parameter(title: "Widget") var widget: String

    init() {}

    init(day: String, task: String, widget: String) {
        self.day = day
        self.task = task
        self.widget = widget
    }

    /// A tick that couldn't be kept isn't thrown. The widget redraws without it, and Settings says why.
    func perform() async throws -> some IntentResult {
        do {
            try WidgetBox.flip(task, day: day)
            LastTime.tapped("")
        } catch {
            LastTime.tapped((error as? Keychain.Failure).map { "code \($0.status)" } ?? error.localizedDescription)
        }
        // The one that was tapped comes first, so its count doesn't wait for the others to be drawn.
        WidgetCenter.shared.reloadTimelines(ofKind: widget)
        for other in mirrors where other != widget { WidgetCenter.shared.reloadTimelines(ofKind: other) }
        return .result()
    }
}
