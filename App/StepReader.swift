import CoreMotion
import Foundation
import HealthKit

struct StepError: LocalizedError {
    let errorDescription: String?
    init(_ text: String) { errorDescription = text }
}

/// Reads daily step totals from Apple Health. When Google Health (Fitbit) has shared steps there,
/// only its steps are used, so the totals match it and nothing is counted twice.
final class StepReader {
    private struct Answer: Encodable {
        let source: String
        let days: [String: Int]
    }

    private let health = HKHealthStore()
    private let pedometer = CMPedometer()
    private let type = HKQuantityType(.stepCount)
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
            throw StepError("Those dates couldn't be read")
        }
        let start = calendar.startOfDay(for: first)
        let answer: Answer
        do {
            answer = try await fromHealth(start: start, end: end)
        } catch let error as HKError where error.code == .errorDatabaseInaccessible {
            throw StepError("Unlock your iPhone and swipe down again")
        } catch {
            // A copy installed without Apple Health access can still count this iPhone's own steps.
            answer = try await fromMotion(start: start, end: end)
        }
        return String(decoding: try JSONEncoder().encode(answer), as: UTF8.self)
    }

    private func fromHealth(start: Date, end: Date) async throws -> Answer {
        guard HKHealthStore.isHealthDataAvailable() else { throw StepError("Apple Health isn't available") }
        try await health.requestAuthorization(toShare: [], read: [type])

        let all = try await sources()
        let google = all.filter {
            let id = $0.bundleIdentifier.lowercased(), name = $0.name.lowercased()
            return id.contains("fitbit") || name.contains("fitbit") || name.contains("google health")
        }
        let inRange = HKQuery.predicateForSamples(withStart: start, end: end, options: .strictStartDate)
        let predicate = google.isEmpty
            ? inRange
            : NSCompoundPredicate(andPredicateWithSubpredicates: [inRange, HKQuery.predicateForObjects(from: google)])

        let totals = try await dailyTotals(predicate: predicate, start: start, end: end)
        return Answer(source: google.isEmpty ? "Apple Health" : "Google Health", days: totals)
    }

    private func sources() async throws -> Set<HKSource> {
        try await withCheckedThrowingContinuation { done in
            health.execute(HKSourceQuery(sampleType: type, samplePredicate: nil) { _, found, error in
                if let error { done.resume(throwing: error) } else { done.resume(returning: found ?? []) }
            })
        }
    }

    private func dailyTotals(predicate: NSPredicate, start: Date, end: Date) async throws -> [String: Int] {
        try await withCheckedThrowingContinuation { done in
            let query = HKStatisticsCollectionQuery(
                quantityType: type, quantitySamplePredicate: predicate, options: .cumulativeSum,
                anchorDate: start, intervalComponents: DateComponents(day: 1))
            query.initialResultsHandler = { [dayName] _, result, error in
                if let error { return done.resume(throwing: error) }
                var days: [String: Int] = [:]
                for day in result?.statistics() ?? [] {
                    if let sum = day.sumQuantity() {
                        days[dayName.string(from: day.startDate)] = Int(sum.doubleValue(for: .count()).rounded())
                    }
                }
                done.resume(returning: days)
            }
            health.execute(query)
        }
    }

    /// The iPhone keeps only the last seven days of its own step counts.
    private func fromMotion(start: Date, end: Date) async throws -> Answer {
        guard CMPedometer.isStepCountingAvailable() else {
            throw StepError("Apple Health isn't available to this copy of the app")
        }
        let today = calendar.startOfDay(for: Date())
        var day = max(start, calendar.date(byAdding: .day, value: -6, to: today) ?? today)
        var days: [String: Int] = [:]
        while day < end, let next = calendar.date(byAdding: .day, value: 1, to: day) {
            days[dayName.string(from: day)] = try await motionSteps(from: day, to: min(next, Date()))
            day = next
        }
        return Answer(source: "this iPhone only", days: days)
    }

    private func motionSteps(from: Date, to: Date) async throws -> Int {
        try await withCheckedThrowingContinuation { done in
            pedometer.queryPedometerData(from: from, to: to) { data, error in
                if let error { done.resume(throwing: error) } else { done.resume(returning: data?.numberOfSteps.intValue ?? 0) }
            }
        }
    }
}
