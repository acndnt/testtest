import Foundation
import HealthKit

struct SyncError: LocalizedError {
    let errorDescription: String?
    init(_ text: String) { errorDescription = text }
}

/// Reads one day's steps, calories, macros and sleep from Apple Health, and weight, waist and burned energy over time. It never writes
/// anything. Boostcamp writes a strength training session once a workout is finished, which is how a workout is confirmed. iPhone apps share health data through Apple's Health store. Steps come from Google Health's tracker, or from the app that was
/// picked in Setup.
/// Food comes from Fitia. What Fitia doesn't have that day comes from Google Health, and only when neither has any food does another
/// app count. Each number is read from one app, so food that two apps share is never counted twice. Sleep comes from Google Health, or
/// from another app when Google Health has none.
final class HealthReader {
    private struct Answer: Encodable {
        /// False when nothing from Google Health can be read here.
        let google: Bool
        /// The day's totals by name: steps, kcal, protein, carbs and fat. `wake` and `bed` are minutes after that day's midnight, so falling
        /// asleep at 12:30 the next morning is 1470. Anything that's missing isn't in Health.
        let numbers: [String: Int]
        /// The names of the apps the food came from.
        let food: [String]
        /// Whose steps these are, and whether Health showed any steps at all.
        var stepsFrom = ""
        var stepsRead = false
        /// The strength sessions that started that day, with the app that wrote each one and how long it lasted.
        var workouts: [Session] = []
    }

    private struct Session: Encodable {
        let app: String
        let name: String
        let min: Double
    }

    private enum Maker: Int {
        case fitia, google, other
    }

    private let health = HKHealthStore()
    private let steps = HKQuantityType(.stepCount)
    private let sleep = HKCategoryType(.sleepAnalysis)
    private let weight = HKQuantityType(.bodyMass)
    private let waist = HKQuantityType(.waistCircumference)
    private let active = HKQuantityType(.activeEnergyBurned)
    private let resting = HKQuantityType(.basalEnergyBurned)
    private let trained = HKObjectType.workoutType()
    private let foods: [(name: String, type: HKQuantityType, unit: HKUnit)] = [
        ("kcal", HKQuantityType(.dietaryEnergyConsumed), .kilocalorie()),
        ("protein", HKQuantityType(.dietaryProtein), .gram()),
        ("carbs", HKQuantityType(.dietaryCarbohydrates), .gram()),
        ("fat", HKQuantityType(.dietaryFatTotal), .gram()),
    ]
    private let calendar = Calendar(identifier: .gregorian)
    private let dayName: DateFormatter = {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    /// Remembers across launches that the Health question has been shown. The name changes when there's more to read, so it's asked once more.
    private let askedKey = "askedForAppleHealthWithWorkouts"

    /// The Health question comes up once, on the first swipe (`mayAsk`). After that only the button in Setup (`again`) brings it back.
    /// Reading by itself never shows it, so opening the app can't either. `sleepOnly` is for older nights, whose other numbers are settled.
    func readJSON(day: String, mayAsk: Bool, again: Bool, sleepOnly: Bool, stepsFrom: String) async throws -> String {
        let (start, end) = try bounds(day)
        return try await reading(mayAsk: mayAsk, again: again) {
            let answer = sleepOnly
                ? Answer(google: false, numbers: try await sleepTimes(start: start, end: end), food: [])
                : try await collect(start: start, end: end, stepsFrom: stepsFrom)
            return String(decoding: try JSONEncoder().encode(answer), as: UTF8.self)
        }
    }

    /// Every app and device that counted steps that day, for the list in Setup.
    func stepAppsJSON(day: String) async throws -> String {
        let (start, end) = try bounds(day)
        return try await reading(mayAsk: false, again: false) {
            String(decoding: try JSONEncoder().encode(StepApps.choices(try await stepSamples(start: start, end: end))), as: UTF8.self)
        }
    }

    private struct Body: Encodable {
        var kg: Double?
        var cm: Double?
        var act: Double?
        var bas: Double?
    }

    /// Weight in kg and waist in cm, the first of each day, and the kcal burned by moving and at rest.
    func bodyJSON(from: String, to: String, mayAsk: Bool) async throws -> String {
        let start = try bounds(from).0, end = try bounds(to).1
        return try await reading(mayAsk: mayAsk, again: false) {
            var days: [String: Body] = [:]
            for (day, v) in try await firstOfDay(weight, unit: .gramUnit(with: .kilo), start: start, end: end) { days[day, default: Body()].kg = v }
            for (day, v) in try await firstOfDay(waist, unit: .meterUnit(with: .centi), start: start, end: end) { days[day, default: Body()].cm = v }
            for (day, v) in try await dailyTotals(active, unit: .kilocalorie(), start: start, end: end) { days[day, default: Body()].act = v }
            for (day, v) in try await dailyTotals(resting, unit: .kilocalorie(), start: start, end: end) { days[day, default: Body()].bas = v }
            return String(decoding: try JSONEncoder().encode(["days": days]), as: UTF8.self)
        }
    }

    private func bounds(_ day: String) throws -> (Date, Date) {
        guard let date = dayName.date(from: day),
              let end = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: date)) else { throw SyncError("That day couldn't be read") }
        return (calendar.startOfDay(for: date), end)
    }

    private func reading(mayAsk: Bool, again: Bool, _ work: () async throws -> String) async throws -> String {
        guard HKHealthStore.isHealthDataAvailable() else { throw SyncError("Apple Health isn't available on this device") }
        do {
            if again || (mayAsk && !UserDefaults.standard.bool(forKey: askedKey)) { try await ask() }
            return try await work()
        } catch let error as HKError where error.code == .errorDatabaseInaccessible {
            throw SyncError("Unlock your iPhone and swipe down again")
        }
    }

    private func ask() async throws {
        // Set before asking, so a question that gets interrupted doesn't come back by itself.
        UserDefaults.standard.set(true, forKey: askedKey)
        do {
            try await health.requestAuthorization(toShare: [], read: Set(foods.map { $0.type as HKObjectType } + [steps, sleep, weight, waist, active, resting, trained]))
        } catch {
            // Nothing was shown, so the next swipe may ask.
            UserDefaults.standard.set(false, forKey: askedKey)
            throw error
        }
    }

    private func collect(start: Date, end: Date, stepsFrom: String) async throws -> Answer {
        var numbers: [String: Int] = [:]
        let apps = StepApps.choices(try await stepSamples(start: start, end: end))
        let used = StepApps.pick(apps, id: stepsFrom)
        if let used { numbers["steps"] = used.n }
        var google = apps.contains(where: \.auto)
        let meals = try await mealsByApp(start: start, end: end)
        if meals.contains(where: { $0.maker == .google }) { google = true }
        var from: [String] = []
        for app in ranked(meals) {
            for (name, total) in app.totals where numbers[name] == nil {
                numbers[name] = total
                if !from.contains(app.name) { from.append(app.name) }
            }
        }
        numbers.merge(try await sleepTimes(start: start, end: end)) { first, _ in first }
        return Answer(
            google: google, numbers: numbers, food: from, stepsFrom: used?.name ?? "", stepsRead: !apps.isEmpty,
            workouts: try await strength(start: start, end: end))
    }

    private func strength(start: Date, end: Date) async throws -> [Session] {
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end, options: .strictStartDate)
        return try await withCheckedThrowingContinuation { done in
            health.execute(HKSampleQuery(
                sampleType: trained, predicate: predicate, limit: HKObjectQueryNoLimit, sortDescriptors: nil
            ) { _, found, error in
                if let error {
                    return Self.isUndecided(error) ? done.resume(returning: []) : done.resume(throwing: error)
                }
                done.resume(returning: (found ?? []).compactMap { sample -> Session? in
                    guard let workout = sample as? HKWorkout else { return nil }
                    let source = workout.sourceRevision.source
                    // Boostcamp's own sessions count whatever kind it files them under.
                    guard [.traditionalStrengthTraining, .functionalStrengthTraining].contains(workout.workoutActivityType)
                        || (source.name + source.bundleIdentifier).lowercased().contains("boostcamp") else { return nil }
                    return Session(app: source.bundleIdentifier, name: source.name, min: (workout.duration / 60).rounded())
                })
            })
        }
    }

    private func stepSamples(start: Date, end: Date) async throws -> [StepApps.Sample] {
        try await samples(steps, start: start, end: end).map { sample in
            let source = sample.sourceRevision.source, device = sample.device
            let kind = device?.model ?? sample.sourceRevision.productType ?? ""
            return StepApps.Sample(
                app: source.bundleIdentifier, name: source.name, device: device?.name ?? device?.model ?? "",
                phone: device != nil ? kind.hasPrefix("iPhone") || device?.name == "iPhone" : source.bundleIdentifier.hasPrefix("com.apple.health") && kind.hasPrefix("iPhone"),
                count: sample.quantity.doubleValue(for: .count()), start: sample.startDate, end: sample.endDate)
        }
    }

    private func samples(_ type: HKQuantityType, start: Date, end: Date) async throws -> [HKQuantitySample] {
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end, options: .strictStartDate)
        return try await withCheckedThrowingContinuation { done in
            health.execute(HKSampleQuery(
                sampleType: type, predicate: predicate, limit: HKObjectQueryNoLimit, sortDescriptors: nil
            ) { _, found, error in
                if let error {
                    return Self.isUndecided(error) ? done.resume(returning: []) : done.resume(throwing: error)
                }
                done.resume(returning: (found ?? []).compactMap { $0 as? HKQuantitySample })
            })
        }
    }

    private func firstOfDay(_ type: HKQuantityType, unit: HKUnit, start: Date, end: Date) async throws -> [String: Double] {
        var days: [String: Double] = [:]
        for sample in try await samples(type, start: start, end: end).sorted(by: { $0.startDate < $1.startDate }) {
            let day = dayName.string(from: sample.startDate)
            if days[day] == nil { days[day] = sample.quantity.doubleValue(for: unit) }
        }
        return days
    }

    /// When the day began and when it ended: the end of the night before it, and the start of the night after it.
    private func sleepTimes(start: Date, end: Date) async throws -> [String: Int] {
        guard let from = calendar.date(byAdding: .day, value: -1, to: start),
              let to = calendar.date(byAdding: .day, value: 1, to: end) else { return [:] }
        let pieces = try await sleepPieces(from: from, to: to)
        var times: [String: Int] = [:]
        if let night = Nights.main(pieces, endingFrom: start, to: end) { times["wake"] = clock(night.end, after: start) }
        if let night = Nights.main(pieces, endingFrom: end, to: to), night.start > start.addingTimeInterval(12 * 3600) {
            times["bed"] = clock(night.start, after: start)
        }
        return times
    }

    /// Minutes by the clock on the wall, so the night the clocks change still reads right.
    private func clock(_ date: Date, after start: Date) -> Int {
        let t = calendar.dateComponents([.hour, .minute], from: date)
        let days = calendar.dateComponents([.day], from: start, to: calendar.startOfDay(for: date)).day ?? 0
        return days * 1440 + (t.hour ?? 0) * 60 + (t.minute ?? 0)
    }

    private func sleepPieces(from: Date, to: Date) async throws -> [Nights.Piece] {
        let predicate = HKQuery.predicateForSamples(withStart: from, end: to, options: [])
        return try await withCheckedThrowingContinuation { done in
            health.execute(HKSampleQuery(
                sampleType: sleep, predicate: predicate, limit: HKObjectQueryNoLimit, sortDescriptors: nil
            ) { _, found, error in
                if let error {
                    return Self.isUndecided(error) ? done.resume(returning: []) : done.resume(throwing: error)
                }
                done.resume(returning: (found ?? []).compactMap { sample -> Nights.Piece? in
                    guard let sample = sample as? HKCategorySample,
                          sample.value != HKCategoryValueSleepAnalysis.awake.rawValue else { return nil }
                    let source = sample.sourceRevision.source
                    return Nights.Piece(
                        app: source.bundleIdentifier, preferred: Self.maker(source) == .google,
                        asleep: sample.value != HKCategoryValueSleepAnalysis.inBed.rawValue,
                        start: sample.startDate, end: sample.endDate)
                })
            })
        }
    }

    /// Fitia first, then Google Health. Without either, the one other app that logged that day most fully.
    private func ranked(_ meals: [Meals]) -> [Meals] {
        let logged = meals.filter { !$0.totals.isEmpty }
        let known = logged.filter { $0.maker != .other }.sorted { $0.maker.rawValue < $1.maker.rawValue }
        if !known.isEmpty { return known }
        let best = logged.max { a, b in
            a.totals.count == b.totals.count ? a.id > b.id : a.totals.count < b.totals.count
        }
        return best.map { [$0] } ?? []
    }

    private static func maker(_ source: HKSource) -> Maker {
        let (id, name) = (source.bundleIdentifier.lowercased(), source.name.lowercased())
        if id.contains("fitia") || name.contains("fitia") { return .fitia }
        return StepApps.isGoogle(id, name) ? .google : .other
    }

    private struct Meals {
        let id: String
        let name: String
        let maker: Maker
        var totals: [String: Int] = [:]
    }

    /// The day's calories and macros, kept apart by the app that logged them.
    private func mealsByApp(start: Date, end: Date) async throws -> [Meals] {
        var apps: [String: Meals] = [:]
        for food in foods {
            let bySource = Dictionary(grouping: try await sources(food.type, where: { _, _ in true }), by: \.bundleIdentifier)
            for (id, found) in bySource {
                guard let source = found.first else { continue }
                var app = apps[id] ?? Meals(id: id, name: source.name, maker: Self.maker(source))
                let total = try await loggedTotal(food.type, unit: food.unit, sources: Set(found), start: start, end: end)
                if total > 0 { app.totals[food.name] = total }
                apps[id] = app
            }
        }
        return Array(apps.values)
    }

    /// Adds up every entry an app logged that day and rounds once at the end, the way the app shows its own total. Health's own daily
    /// sums can merge entries that overlap in time, or spread one entry over two days.
    private func loggedTotal(
        _ type: HKQuantityType, unit: HKUnit, sources: Set<HKSource>, start: Date, end: Date
    ) async throws -> Int {
        let predicate = inRange(start, end, sources)
        return try await withCheckedThrowingContinuation { done in
            health.execute(HKSampleQuery(
                sampleType: type, predicate: predicate, limit: HKObjectQueryNoLimit, sortDescriptors: nil
            ) { _, found, error in
                if let error {
                    return Self.isUndecided(error) ? done.resume(returning: 0) : done.resume(throwing: error)
                }
                let sum = (found ?? []).reduce(0.0) { $0 + (($1 as? HKQuantitySample)?.quantity.doubleValue(for: unit) ?? 0) }
                done.resume(returning: Int(sum.rounded()))
            })
        }
    }

    /// A kind of data nobody has decided on yet counts as empty, so the rest still syncs.
    private static func isUndecided(_ error: any Error) -> Bool {
        (error as? HKError)?.code == .errorAuthorizationNotDetermined
    }

    private func sources(_ type: HKSampleType, where matches: @escaping (String, String) -> Bool) async throws -> Set<HKSource> {
        try await withCheckedThrowingContinuation { done in
            health.execute(HKSourceQuery(sampleType: type, samplePredicate: nil) { _, found, error in
                if let error {
                    return Self.isUndecided(error) ? done.resume(returning: []) : done.resume(throwing: error)
                }
                done.resume(returning: (found ?? []).filter { matches($0.bundleIdentifier.lowercased(), $0.name.lowercased()) })
            })
        }
    }

    private func inRange(_ start: Date, _ end: Date, _ sources: Set<HKSource>) -> NSPredicate {
        NSCompoundPredicate(andPredicateWithSubpredicates: [
            HKQuery.predicateForSamples(withStart: start, end: end, options: .strictStartDate),
            HKQuery.predicateForObjects(from: sources),
        ])
    }

    /// What Health itself shows for each day, with apps and devices that overlap counted once.
    private func dailyTotals(
        _ type: HKQuantityType, unit: HKUnit, start: Date, end: Date
    ) async throws -> [String: Double] {
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end, options: .strictStartDate)
        return try await withCheckedThrowingContinuation { done in
            let query = HKStatisticsCollectionQuery(
                quantityType: type, quantitySamplePredicate: predicate, options: .cumulativeSum,
                anchorDate: start, intervalComponents: DateComponents(day: 1))
            query.initialResultsHandler = { [dayName] _, result, error in
                if let error {
                    return Self.isUndecided(error) ? done.resume(returning: [:]) : done.resume(throwing: error)
                }
                var days: [String: Double] = [:]
                for day in result?.statistics() ?? [] {
                    if let sum = day.sumQuantity() {
                        days[dayName.string(from: day.startDate)] = sum.doubleValue(for: unit).rounded()
                    }
                }
                done.resume(returning: days)
            }
            health.execute(query)
        }
    }
}
