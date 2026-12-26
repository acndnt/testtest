import AppIntents

// What Edit Widget offers for one copy of a widget. Everything starts as "Set in the app", which follows the widget's settings in 75Tracker.
// A choice made here changes only that copy.

let unset = "-"

/// An edit sheet the engine can read: every choice by the name the app's page uses for it.
protocol Mirrored {
    var picks: Picks { get }
}

struct Picks {
    var set: [String: String] = [:]
    var icons: [String: String?] = [:]
    var theme: String?
    var background = BackgroundChoice.app

    /// The same shape the page keeps a widget's settings in.
    var json: String {
        var all: [String: Any] = set.filter { $0.value != unset }
        let ic = icons.compactMapValues { $0 }.filter { $0.value != unset }
        if !ic.isEmpty { all["ic"] = ic }
        if let theme, theme != unset { all["th"] = theme }
        if background != .app { all["black"] = background == .black }
        guard let data = try? JSONSerialization.data(withJSONObject: all) else { return "{}" }
        return String(decoding: data, as: UTF8.self)
    }
}

// MARK: Fixed choices

enum BodySide: String, AppEnum {
    case app = "-"
    case front, back

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Body"
    static let caseDisplayRepresentations: [BodySide: DisplayRepresentation] = [
        .app: "Set in the app",
        .front: "Front",
        .back: "Back",
    ]
}

enum BodyOrder: String, AppEnum {
    case app = "-"
    case front, back

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Order"
    static let caseDisplayRepresentations: [BodyOrder: DisplayRepresentation] = [
        .app: "Set in the app",
        .front: "Front, then back",
        .back: "Back, then front",
    ]
}

enum StreakChoice: String, AppEnum {
    case app = "-"
    case both, a, e, no

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Streaks"
    static let caseDisplayRepresentations: [StreakChoice: DisplayRepresentation] = [
        .app: "Set in the app",
        .both: "Both streaks",
        .a: "Achieved streak",
        .e: "Exceeded streak",
        .no: "Hidden",
    ]
}

enum MainStreak: String, AppEnum {
    case app = "-"
    case a, e

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Big streak"
    static let caseDisplayRepresentations: [MainStreak: DisplayRepresentation] = [
        .app: "Set in the app",
        .a: "Achieved",
        .e: "Exceeded",
    ]
}

enum TextChoice: String, AppEnum {
    case app = "-"
    case day, pct, left, hits, tasks, ice, date, name

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Text"
    static let caseDisplayRepresentations: [TextChoice: DisplayRepresentation] = [
        .app: "Set in the app",
        .day: "Day of the challenge",
        .pct: "Percent of the days",
        .left: "Days left",
        .hits: "Days achieved",
        .tasks: "Tasks done",
        .ice: "Freezes left",
        .date: "Date",
        .name: "Challenge name",
    ]
}

enum TitleChoice: String, AppEnum {
    case app = "-"
    case day, date, pct, left

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Title"
    static let caseDisplayRepresentations: [TitleChoice: DisplayRepresentation] = [
        .app: "Set in the app",
        .day: "Day number",
        .date: "Date",
        .pct: "Percent of the days",
        .left: "Days left",
    ]
}

enum MiddleChoice: String, AppEnum {
    case app = "-"
    case avg, pct, tasks, day, a

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Middle of the rings"
    static let caseDisplayRepresentations: [MiddleChoice: DisplayRepresentation] = [
        .app: "Set in the app",
        .avg: "Average of the rings",
        .pct: "Percent of the days",
        .tasks: "Percent of tasks done",
        .day: "Day number",
        .a: "Achieved streak",
    ]
}

enum BackgroundChoice: String, AppEnum {
    case app = "-"
    case theme, black

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Background"
    static let caseDisplayRepresentations: [BackgroundChoice: DisplayRepresentation] = [
        .app: "Set in the app",
        .theme: "The theme's own",
        .black: "Pure black",
    ]
}

// MARK: Choices that come from the app

struct ValueChoice: AppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Value"
    static let defaultQuery = ValueQuery()

    let id: String
    let name: String

    var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title: "\(name)") }
}

struct ValueQuery: EntityQuery {
    func entities(for identifiers: [String]) async throws -> [ValueChoice] { all().filter { identifiers.contains($0.id) } }
    func suggestedEntities() async throws -> [ValueChoice] { all() }
    func defaultResult() async -> ValueChoice? { all().first }

    private func all() -> [ValueChoice] { Engine.shared.choices("value").map { ValueChoice(id: $0.id, name: $0.name) } }
}

struct TaskChoice: AppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Task"
    static let defaultQuery = TaskQuery()

    let id: String
    let name: String

    var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title: "\(name)") }
}

struct TaskQuery: EntityQuery {
    func entities(for identifiers: [String]) async throws -> [TaskChoice] { all().filter { identifiers.contains($0.id) } }
    func suggestedEntities() async throws -> [TaskChoice] { all() }
    func defaultResult() async -> TaskChoice? { all().first }

    private func all() -> [TaskChoice] { Engine.shared.choices("task").map { TaskChoice(id: $0.id, name: $0.name) } }
}

struct ThemeChoice: AppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Theme"
    static let defaultQuery = ThemeQuery()

    let id: String
    let name: String

    var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title: "\(name)") }
}

struct ThemeQuery: EntityQuery {
    func entities(for identifiers: [String]) async throws -> [ThemeChoice] { all().filter { identifiers.contains($0.id) } }
    func suggestedEntities() async throws -> [ThemeChoice] { all() }
    func defaultResult() async -> ThemeChoice? { all().first }

    private func all() -> [ThemeChoice] { Engine.shared.choices("theme").map { ThemeChoice(id: $0.id, name: $0.name) } }
}

struct IconChoice: AppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Icon"
    static let defaultQuery = IconQuery()

    let id: String
    let name: String

    var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title: "\(name)") }
}

struct IconQuery: EntityStringQuery {
    func entities(for identifiers: [String]) async throws -> [IconChoice] { all().filter { identifiers.contains($0.id) } }
    func suggestedEntities() async throws -> [IconChoice] { all() }
    func defaultResult() async -> IconChoice? { all().first }
    func entities(matching string: String) async throws -> [IconChoice] {
        all().filter { $0.name.localizedCaseInsensitiveContains(string) }
    }

    private func all() -> [IconChoice] { Engine.shared.choices("icon").map { IconChoice(id: $0.id, name: $0.name) } }
}

// MARK: One edit sheet for each widget

struct SquaresIntent: WidgetConfigurationIntent, Mirrored {
    static let title: LocalizedStringResource = "Week and squares"
    static let description = IntentDescription("Your week, streaks and every day so far.")

    @Parameter(title: "Streaks", default: .app) var fl: StreakChoice
    @Parameter(title: "Bottom left", default: .app) var a: TextChoice
    @Parameter(title: "Bottom right", default: .app) var b: TextChoice
    @Parameter(title: "Theme") var theme: ThemeChoice?
    @Parameter(title: "Background", default: .app) var background: BackgroundChoice

    var picks: Picks {
        Picks(
            set: ["fl": fl.rawValue, "a": a.rawValue, "b": b.rawValue],
            theme: theme?.id,
            background: background)
    }
}

struct BodySquaresIntent: WidgetConfigurationIntent, Mirrored {
    static let title: LocalizedStringResource = "Body and squares"
    static let description = IntentDescription("Today's muscles beside your squares.")

    @Parameter(title: "Body", default: .app) var side: BodySide
    @Parameter(title: "Title", default: .app) var h: TitleChoice
    @Parameter(title: "Streaks", default: .app) var fl: StreakChoice
    @Parameter(title: "Theme") var theme: ThemeChoice?
    @Parameter(title: "Background", default: .app) var background: BackgroundChoice

    var picks: Picks {
        Picks(
            set: ["side": side.rawValue, "h": h.rawValue, "fl": fl.rawValue],
            theme: theme?.id,
            background: background)
    }
}

struct StreakIntent: WidgetConfigurationIntent, Mirrored {
    static let title: LocalizedStringResource = "Streak and both bodies"
    static let description = IntentDescription("Your streak, week and two values beside both bodies.")

    @Parameter(title: "Order", default: .app) var side: BodyOrder
    @Parameter(title: "Big streak", default: .app) var main: MainStreak
    @Parameter(title: "First value") var a: ValueChoice?
    @Parameter(title: "First value icon") var aIcon: IconChoice?
    @Parameter(title: "Second value") var b: ValueChoice?
    @Parameter(title: "Second value icon") var bIcon: IconChoice?
    @Parameter(title: "Theme") var theme: ThemeChoice?
    @Parameter(title: "Background", default: .app) var background: BackgroundChoice

    var picks: Picks {
        Picks(
            set: ["side": side.rawValue, "main": main.rawValue, "a": a?.id ?? unset, "b": b?.id ?? unset],
            icons: ["a": aIcon?.id, "b": bIcon?.id],
            theme: theme?.id,
            background: background)
    }
}

struct BodyValuesIntent: WidgetConfigurationIntent, Mirrored {
    static let title: LocalizedStringResource = "Body and values"
    static let description = IntentDescription("Today's muscles beside two values.")

    @Parameter(title: "Body", default: .app) var side: BodySide
    @Parameter(title: "Title", default: .app) var h: TitleChoice
    @Parameter(title: "Streaks", default: .app) var fl: StreakChoice
    @Parameter(title: "First value") var a: ValueChoice?
    @Parameter(title: "First value icon") var aIcon: IconChoice?
    @Parameter(title: "Second value") var b: ValueChoice?
    @Parameter(title: "Second value icon") var bIcon: IconChoice?
    @Parameter(title: "Theme") var theme: ThemeChoice?
    @Parameter(title: "Background", default: .app) var background: BackgroundChoice

    var picks: Picks {
        Picks(
            set: [
                "side": side.rawValue,
                "h": h.rawValue,
                "fl": fl.rawValue,
                "a": a?.id ?? unset,
                "b": b?.id ?? unset,
            ],
            icons: ["a": aIcon?.id, "b": bIcon?.id],
            theme: theme?.id,
            background: background)
    }
}

struct TaskWeekIntent: WidgetConfigurationIntent, Mirrored {
    static let title: LocalizedStringResource = "Tasks with the week"
    static let description = IntentDescription("Tap a task to tick it off.")

    @Parameter(title: "Streaks", default: .app) var fl: StreakChoice
    @Parameter(title: "Bottom right", default: .app) var a: TextChoice
    @Parameter(title: "Task 1") var task1: TaskChoice?
    @Parameter(title: "Task 1 icon") var task1Icon: IconChoice?
    @Parameter(title: "Task 2") var task2: TaskChoice?
    @Parameter(title: "Task 2 icon") var task2Icon: IconChoice?
    @Parameter(title: "Task 3") var task3: TaskChoice?
    @Parameter(title: "Task 3 icon") var task3Icon: IconChoice?
    @Parameter(title: "Task 4") var task4: TaskChoice?
    @Parameter(title: "Task 4 icon") var task4Icon: IconChoice?
    @Parameter(title: "Task 5") var task5: TaskChoice?
    @Parameter(title: "Task 5 icon") var task5Icon: IconChoice?
    @Parameter(title: "Task 6") var task6: TaskChoice?
    @Parameter(title: "Task 6 icon") var task6Icon: IconChoice?
    @Parameter(title: "Theme") var theme: ThemeChoice?
    @Parameter(title: "Background", default: .app) var background: BackgroundChoice

    var picks: Picks {
        Picks(
            set: [
                "fl": fl.rawValue,
                "a": a.rawValue,
                "0": task1?.id ?? unset,
                "1": task2?.id ?? unset,
                "2": task3?.id ?? unset,
                "3": task4?.id ?? unset,
                "4": task5?.id ?? unset,
                "5": task6?.id ?? unset,
            ],
            icons: [
                "0": task1Icon?.id,
                "1": task2Icon?.id,
                "2": task3Icon?.id,
                "3": task4Icon?.id,
                "4": task5Icon?.id,
                "5": task6Icon?.id,
            ],
            theme: theme?.id,
            background: background)
    }
}

struct TasksIntent: WidgetConfigurationIntent, Mirrored {
    static let title: LocalizedStringResource = "Tasks"
    static let description = IntentDescription("Tap a task to tick it off.")

    @Parameter(title: "Streaks", default: .app) var fl: StreakChoice
    @Parameter(title: "Task 1") var task1: TaskChoice?
    @Parameter(title: "Task 1 icon") var task1Icon: IconChoice?
    @Parameter(title: "Task 2") var task2: TaskChoice?
    @Parameter(title: "Task 2 icon") var task2Icon: IconChoice?
    @Parameter(title: "Task 3") var task3: TaskChoice?
    @Parameter(title: "Task 3 icon") var task3Icon: IconChoice?
    @Parameter(title: "Task 4") var task4: TaskChoice?
    @Parameter(title: "Task 4 icon") var task4Icon: IconChoice?
    @Parameter(title: "Task 5") var task5: TaskChoice?
    @Parameter(title: "Task 5 icon") var task5Icon: IconChoice?
    @Parameter(title: "Task 6") var task6: TaskChoice?
    @Parameter(title: "Task 6 icon") var task6Icon: IconChoice?
    @Parameter(title: "Theme") var theme: ThemeChoice?
    @Parameter(title: "Background", default: .app) var background: BackgroundChoice

    var picks: Picks {
        Picks(
            set: [
                "fl": fl.rawValue,
                "0": task1?.id ?? unset,
                "1": task2?.id ?? unset,
                "2": task3?.id ?? unset,
                "3": task4?.id ?? unset,
                "4": task5?.id ?? unset,
                "5": task6?.id ?? unset,
            ],
            icons: [
                "0": task1Icon?.id,
                "1": task2Icon?.id,
                "2": task3Icon?.id,
                "3": task4Icon?.id,
                "4": task5Icon?.id,
                "5": task6Icon?.id,
            ],
            theme: theme?.id,
            background: background)
    }
}

struct TwoCurvesIntent: WidgetConfigurationIntent, Mirrored {
    static let title: LocalizedStringResource = "Two curves"
    static let description = IntentDescription("Two values around today's muscles.")

    @Parameter(title: "Body", default: .app) var side: BodySide
    @Parameter(title: "Left curve") var a: ValueChoice?
    @Parameter(title: "Left curve icon") var aIcon: IconChoice?
    @Parameter(title: "Right curve") var b: ValueChoice?
    @Parameter(title: "Right curve icon") var bIcon: IconChoice?
    @Parameter(title: "Theme") var theme: ThemeChoice?
    @Parameter(title: "Background", default: .app) var background: BackgroundChoice

    var picks: Picks {
        Picks(
            set: ["side": side.rawValue, "a": a?.id ?? unset, "b": b?.id ?? unset],
            icons: ["a": aIcon?.id, "b": bIcon?.id],
            theme: theme?.id,
            background: background)
    }
}

struct FourCurvesIntent: WidgetConfigurationIntent, Mirrored {
    static let title: LocalizedStringResource = "Four curves"
    static let description = IntentDescription("Four values around today's muscles.")

    @Parameter(title: "Body", default: .app) var side: BodySide
    @Parameter(title: "Left, outside") var a: ValueChoice?
    @Parameter(title: "Left, outside icon") var aIcon: IconChoice?
    @Parameter(title: "Left, inside") var b: ValueChoice?
    @Parameter(title: "Left, inside icon") var bIcon: IconChoice?
    @Parameter(title: "Right, outside") var c: ValueChoice?
    @Parameter(title: "Right, outside icon") var cIcon: IconChoice?
    @Parameter(title: "Right, inside") var d: ValueChoice?
    @Parameter(title: "Right, inside icon") var dIcon: IconChoice?
    @Parameter(title: "Theme") var theme: ThemeChoice?
    @Parameter(title: "Background", default: .app) var background: BackgroundChoice

    var picks: Picks {
        Picks(
            set: [
                "side": side.rawValue,
                "a": a?.id ?? unset,
                "b": b?.id ?? unset,
                "c": c?.id ?? unset,
                "d": d?.id ?? unset,
            ],
            icons: ["a": aIcon?.id, "b": bIcon?.id, "c": cIcon?.id, "d": dIcon?.id],
            theme: theme?.id,
            background: background)
    }
}

struct RingsIntent: WidgetConfigurationIntent, Mirrored {
    static let title: LocalizedStringResource = "Body and rings"
    static let description = IntentDescription("Three values as rings.")

    @Parameter(title: "Body", default: .app) var side: BodySide
    @Parameter(title: "Outer ring") var a: ValueChoice?
    @Parameter(title: "Outer ring icon") var aIcon: IconChoice?
    @Parameter(title: "Middle ring") var b: ValueChoice?
    @Parameter(title: "Middle ring icon") var bIcon: IconChoice?
    @Parameter(title: "Inner ring") var c: ValueChoice?
    @Parameter(title: "Inner ring icon") var cIcon: IconChoice?
    @Parameter(title: "Middle of the rings", default: .app) var mid: MiddleChoice
    @Parameter(title: "Theme") var theme: ThemeChoice?
    @Parameter(title: "Background", default: .app) var background: BackgroundChoice

    var picks: Picks {
        Picks(
            set: [
                "side": side.rawValue,
                "a": a?.id ?? unset,
                "b": b?.id ?? unset,
                "c": c?.id ?? unset,
                "mid": mid.rawValue,
            ],
            icons: ["a": aIcon?.id, "b": bIcon?.id, "c": cIcon?.id],
            theme: theme?.id,
            background: background)
    }
}
