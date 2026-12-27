import Foundation
import HealthKit

struct SyncError: LocalizedError {
    let errorDescription: String?
    init(_ text: String) { errorDescription = text }
}

/// Reads one day's steps, calories and macros from Apple Health. It never writes anything.
/// iPhone apps share health data through Apple's Health store. Steps come only from Google Health.
/// Food comes from Fitia. What Fitia doesn't have that day comes from Google Health, and only when neither has any food does another
/// app count. Each number is read from one app, so food that two apps share is never counted twice.
final class HealthReader {
    private struct Answer: Encodable {
        /// False when nothing from Google Health can be read here.
        let google: Bool
        /// The day's totals by name: steps, kcal, protein, carbs and fat. A total that's missing isn't in Health.
        let numbers: [String: Int]
        /// The names of the apps the food came from.
        let food: [String]
    }

    private enum Maker: Int {
        case fitia, google, other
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

    /// Remembers across launches that the Health question has been shown.
    private let askedKey = "askedForAppleHealth"

    /// The Health question comes up once, on the first swipe (`mayAsk`). After that only the button in Setup (`again`) brings it back.
    /// Reading by itself never shows it, so opening the app can't either.
    func readJSON(day: String, mayAsk: Bool, again: Bool) async throws -> String {
        guard let date = dayName.date(from: day) else { throw SyncError("That day couldn't be read") }
        guard HKHealthStore.isHealthDataAvailable() else { throw SyncError("Apple Health isn't available on this device") }
        let start = calendar.startOfDay(for: date)
        guard let end = calendar.date(byAdding: .day, value: 1, to: start) else { throw SyncError("That day couldn't be read") }
        do {
            if again || (mayAsk && !UserDefaults.standard.bool(forKey: askedKey)) { try await ask() }
            let answer = try await collect(start: start, end: end)
            return String(decoding: try JSONEncoder().encode(answer), as: UTF8.self)
        } catch let error as HKError where error.code == .errorDatabaseInaccessible {
            throw SyncError("Unlock your iPhone and swipe down again")
        }
    }

    private func ask() async throws {
        // Set before asking, so a question that gets interrupted doesn't come back by itself.
        UserDefaults.standard.set(true, forKey: askedKey)
        do {
            try await health.requestAuthorization(toShare: [], read: Set(foods.map { $0.type as HKObjectType } + [steps]))
        } catch {
            // Nothing was shown, so the next swipe may ask.
            UserDefaults.standard.set(false, forKey: askedKey)
            throw error
        }
    }

    private func collect(start: Date, end: Date) async throws -> Answer {
        let day = dayName.string(from: start)
        var google = false
        var numbers: [String: Int] = [:]
        if let shared = try await googleOnly(steps) {
            google = true
            numbers["steps"] = try await dailyTotals(steps, unit: .count(), sources: shared, start: start, end: end)[day]
        }
        let meals = try await mealsByApp(start: start, end: end)
        if meals.contains(where: { $0.maker == .google }) { google = true }
        var from: [String] = []
        for app in ranked(meals) {
            for (name, total) in app.totals where numbers[name] == nil {
                numbers[name] = total
                if !from.contains(app.name) { from.append(app.name) }
            }
        }
        return Answer(google: google, numbers: numbers, food: from)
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

    private func googleOnly(_ type: HKSampleType) async throws -> Set<HKSource>? {
        let found = try await sources(type, where: isGoogle)
        return found.isEmpty ? nil : found
    }

    private func isGoogle(_ id: String, _ name: String) -> Bool {
        id.contains("fitbit") || name.contains("fitbit") || name.contains("google health")
    }

    private func maker(_ source: HKSource) -> Maker {
        let (id, name) = (source.bundleIdentifier.lowercased(), source.name.lowercased())
        if id.contains("fitia") || name.contains("fitia") { return .fitia }
        return isGoogle(id, name) ? .google : .other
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
                var app = apps[id] ?? Meals(id: id, name: source.name, maker: maker(source))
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
}
