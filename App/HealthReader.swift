import Foundation
import HealthKit

struct SyncError: LocalizedError {
    let errorDescription: String?
    init(_ text: String) { errorDescription = text }
}

/// Reads what Google Health shares with this iPhone (steps, calories and macros), and which days have a Boostcamp workout.
/// iPhone apps share health data through Apple's Health store. Entries from any other app or from the iPhone itself are left out.
final class HealthReader {
    private struct Answer: Encodable {
        let source = "Google Health"
        /// False when Google Health hasn't shared anything here yet.
        let google: Bool
        let days: [String: Int]
        let food: [String: [String: Int]]
        let lifts: [String]

        private enum CodingKeys: String, CodingKey { case source, google, days, food, lifts }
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

    func readJSON(from: String, to: String) async throws -> String {
        guard let first = dayName.date(from: from), let last = dayName.date(from: to),
              let end = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: last)) else {
            throw SyncError("Those dates couldn't be read")
        }
        do {
            let answer = try await read(start: calendar.startOfDay(for: first), end: end)
            return String(decoding: try JSONEncoder().encode(answer), as: UTF8.self)
        } catch let error as HKError where error.code == .errorDatabaseInaccessible {
            throw SyncError("Unlock your iPhone and swipe down again")
        }
    }

    private func read(start: Date, end: Date) async throws -> Answer {
        guard HKHealthStore.isHealthDataAvailable() else {
            throw SyncError("Health data isn't available on this device")
        }
        let workouts = HKObjectType.workoutType()
        var types: Set<HKObjectType> = [steps, workouts]
        for food in foods { types.insert(food.type) }
        try await health.requestAuthorization(toShare: [], read: types)

        var google = false
        var days: [String: Int] = [:]
        if let shared = try await googleOnly(steps) {
            google = true
            days = try await dailyTotals(steps, unit: .count(), sources: shared, start: start, end: end)
        }
        var eaten: [String: [String: Int]] = [:]
        for food in foods {
            guard let shared = try await googleOnly(food.type) else { continue }
            google = true
            let totals = try await dailyTotals(food.type, unit: food.unit, sources: shared, start: start, end: end)
            for (day, total) in totals { eaten[day, default: [:]][food.name] = total }
        }
        let lifts = try await boostcampDays(start: start, end: end)
        return Answer(google: google, days: days, food: eaten, lifts: lifts)
    }

    private func googleOnly(_ type: HKSampleType) async throws -> Set<HKSource>? {
        let found = try await sources(type) { id, name in
            id.contains("fitbit") || name.contains("fitbit") || name.contains("google health")
        }
        return found.isEmpty ? nil : found
    }

    private func sources(_ type: HKSampleType, where matches: @escaping (String, String) -> Bool) async throws -> Set<HKSource> {
        try await withCheckedThrowingContinuation { done in
            health.execute(HKSourceQuery(sampleType: type, samplePredicate: nil) { _, found, error in
                if let error { return done.resume(throwing: error) }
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
                if let error { return done.resume(throwing: error) }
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
