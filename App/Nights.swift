import Foundation

/// Finds the main sleep in the pieces that a watch or phone saved: naps and short breaks at night don't count.
enum Nights {
    struct Piece {
        let app: String
        /// The person's own choice of app for sleep comes first.
        let preferred: Bool
        /// Time in bed only stands in when an app has nothing better.
        let asleep: Bool
        let start: Date
        let end: Date
    }

    /// Being up for longer than this ends a sleep.
    private static let longestBreak: TimeInterval = 90 * 60
    private static let shortestNight: TimeInterval = 3 * 3600

    /// The longest sleep that ended between `from` and `to`. All of it comes from one app, so two apps never mix.
    static func main(_ pieces: [Piece], endingFrom from: Date, to: Date) -> DateInterval? {
        for preferred in [true, false] {
            for asleep in [true, false] {
                let fitting = pieces.filter { $0.preferred == preferred && $0.asleep == asleep }
                let nights = Dictionary(grouping: fitting, by: \.app).values
                    .flatMap(joined)
                    .filter { $0.end > from && $0.end <= to && $0.duration >= shortestNight }
                if let longest = nights.max(by: { ($0.duration, $1.start) < ($1.duration, $0.start) }) { return longest }
            }
        }
        return nil
    }

    private static func joined(_ pieces: [Piece]) -> [DateInterval] {
        var nights: [DateInterval] = []
        for piece in pieces.sorted(by: { $0.start < $1.start }) where piece.end >= piece.start {
            if let last = nights.last, piece.start.timeIntervalSince(last.end) <= longestBreak {
                nights[nights.count - 1] = DateInterval(start: last.start, end: max(last.end, piece.end))
            } else {
                nights.append(DateInterval(start: piece.start, end: piece.end))
            }
        }
        return nights
    }
}
