import Foundation
import HealthKit

struct SyncError: LocalizedError {
    let errorDescription: String?
    init(_ text: String) { errorDescription = text }
}

/// Reads what Google Health shares with this iPhone (steps, calories and macros), and which days have a Boostcamp workout.
/// iPhone apps share health data through Apple's Health store. Steps come only from Google Health.
/// Food comes from Google Health too, unless another app logged it more fully that day: Google Health can show food it read from
/// Apple Health, and that food stays under the name of the app that logged it.
final class HealthReader {
    private struct Answer: Encodable {
        let source = "Google Health"
        /// False when Google Health hasn't shared anything here yet.
        let google: Bool
        let days: [String: Int]
        let food: [String: [String: Int]]
        /// The app each day's food came from.
        let foodFrom: [String: String]
        let lifts: [String]
        var isEmpty: Bool { !google && days.isEmpty && food.isEmpty && lifts.isEmpty }

        private enum CodingKeys: String, CodingKey { case source, google, days, food, foodFrom, lifts }
    }

    private let health = HKHealthStore()
    private let steps = HKQuantityType(.stepCount)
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

    /// Remembers across launches that the Health question has been shown, because iPhone can keep offering it.
    private let askedKey = "askedForHealth"
    private var askedThisLaunch = false

    /// `mayAsk` is true only when someone swiped down. Syncing by itself never brings up the Health question.
    func readJSON(from: String, to: String, mayAsk: Bool) async throws -> String {
        guard let first = dayName.date(from: from), let last = dayName.date(from: to),
              let end = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: last)) else {
            throw SyncError("Those dates couldn't be read")
        }
        do {
            let answer = try await read(start: calendar.startOfDay(for: first), end: end, mayAsk: mayAsk)
            return String(decoding: try JSONEncoder().encode(answer), as: UTF8.self)
        } catch let error as HKError where error.code == .errorDatabaseInaccessible {
            throw SyncError("Unlock your iPhone and swipe down again")
        }
    }

    private var types: Set<HKObjectType> {
        Set(foods.map { $0.type as HKObjectType } + [steps, HKObjectType.workoutType()])
    }

    /// Asks on the first swipe. After that it only asks again if nothing at all can be read and iPhone says it's still undecided,
    /// and then once per launch at most.
    private func read(start: Date, end: Date, mayAsk: Bool) async throws -> Answer {
        guard HKHealthStore.isHealthDataAvailable() else {
            throw SyncError("Health data isn't available on this device")
        }
        if mayAsk, !UserDefaults.standard.bool(forKey: askedKey) { try await ask() }
        let answer = try await collect(start: start, end: end)
        guard mayAsk, !askedThisLaunch, answer.isEmpty,
              try await health.statusForAuthorizationRequest(toShare: [], read: types) == .shouldRequest else { return answer }
        try await ask()
        return try await collect(start: start, end: end)
    }

    private func ask() async throws {
        askedThisLaunch = true
        try await health.requestAuthorization(toShare: [], read: types)
        UserDefaults.standard.set(true, forKey: askedKey)
    }

    private func collect(start: Date, end: Date) async throws -> Answer {
        var google = false
        var days: [String: Int] = [:]
        if let shared = try await googleOnly(steps) {
            google = true
            days = try await dailyTotals(steps, unit: .count(), sources: shared, start: start, end: end)
        }
        let meals = try await mealsByApp(start: start, end: end)
        if meals.contains(where: \.google) { google = true }
        var eaten: [String: [String: Int]] = [:]
        var foodFrom: [String: String] = [:]
        for day in Set(meals.flatMap { $0.days.keys }) {
            // One app per day, so food that two apps share is never counted twice. Google Health wins a tie.
            let best = meals.max { a, b in
                let (x, y) = (a.days[day]?.count ?? 0, b.days[day]?.count ?? 0)
                if x != y { return x < y }
                if a.google != b.google { return b.google }
                return a.id > b.id
            }
            guard let best, let food = best.days[day] else { continue }
            eaten[day] = food
            foodFrom[day] = best.google ? "Google Health" : best.name
        }
        let lifts = try await boostcampDays(start: start, end: end)
        return Answer(google: google, days: days, food: eaten, foodFrom: foodFrom, lifts: lifts)
    }

    private func googleOnly(_ type: HKSampleType) async throws -> Set<HKSource>? {
        let found = try await sources(type, where: isGoogle)
        return found.isEmpty ? nil : found
    }

    private func isGoogle(_ id: String, _ name: String) -> Bool {
        id.contains("fitbit") || name.contains("fitbit") || name.contains("google health")
    }

    private struct Meals {
        let id: String
        let name: String
        let google: Bool
        var days: [String: [String: Int]] = [:]
    }

    /// Daily calories and macros, kept apart by the app that logged them.
    private func mealsByApp(start: Date, end: Date) async throws -> [Meals] {
        var apps: [String: Meals] = [:]
        for food in foods {
            for source in try await sources(food.type, where: { _, _ in true }) {
                let id = source.bundleIdentifier
                var app = apps[id] ?? Meals(
                    id: id, name: source == HKSource.default() ? "your food app" : source.name, google: isGoogle(id.lowercased(), source.name.lowercased()))
                let totals = try await dailyTotals(food.type, unit: food.unit, sources: [source], start: start, end: end)
                for (day, total) in totals where total > 0 { app.days[day, default: [:]][food.name] = total }
                apps[id] = app
            }
        }
        return Array(apps.values)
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

    private func dailyTotals(
        _ type: HKQuantityType, unit: HKUnit, sources: Set<HKSource>, start: Date, end: Date
    ) async throws -> [String: Int] {
        let predicate = inRange(start, end, sources)
        return try await withCheckedThrowingContinuation { done in
            let query = HKStatisticsCollectionQuery(
                quantityType: type, quantitySamplePredicate: predicate, options: .cumulativeSum,
                anchorDate: start, intervalComponents: DateComponents(day: 1))
            query.initialResultsHandler = { [dayName] _, result, error in
                if let error {
                    return Self.isUndecided(error) ? done.resume(returning: [:]) : done.resume(throwing: error)
                }
                var days: [String: Int] = [:]
                for day in result?.statistics() ?? [] {
                    if let sum = day.sumQuantity() {
                        days[dayName.string(from: day.startDate)] = Int(sum.doubleValue(for: unit).rounded())
                    }
                }
                done.resume(returning: days)
            }
            health.execute(query)
        }
    }

    /// Boostcamp shares that a strength session happened and how long it took, not which muscles it trained.
    private func boostcampDays(start: Date, end: Date) async throws -> [String] {
        let type = HKObjectType.workoutType()
        let from = try await sources(type) { id, name in id.contains("boostcamp") || name.contains("boostcamp") }
        guard !from.isEmpty else { return [] }
        let predicate = inRange(start, end, from)
        return try await withCheckedThrowingContinuation { done in
            health.execute(HKSampleQuery(
                sampleType: type, predicate: predicate, limit: HKObjectQueryNoLimit, sortDescriptors: nil
            ) { [dayName] _, found, error in
                if let error { return done.resume(throwing: error) }
                done.resume(returning: Set((found ?? []).map { dayName.string(from: $0.startDate) }).sorted())
            })
        }
    }
}
