import Foundation

/// Sorts a day's steps by the app that wrote them and the device that counted them. Google Health can pass on more than one device's
/// steps, and the iPhone's own count sits in Health beside them, so each one is kept apart and none are ever added up by accident.
enum StepApps {
    struct Sample {
        let app: String
        let name: String
        /// The tracker, watch or phone, when the app says which.
        let device: String
        let phone: Bool
        let count: Double
        let start: Date
        let end: Date
    }

    struct Choice: Encodable, Equatable {
        let id: String
        let name: String
        let device: String
        let phone: Bool
        /// The one that's used unless another is picked.
        var auto: Bool
        let n: Int
    }

    static func isGoogle(_ id: String, _ name: String) -> Bool {
        let (id, name) = (id.lowercased(), name.lowercased())
        return id.hasPrefix("com.fitbit") || id.hasPrefix("com.google.") || name == "google health" || name == "fitbit"
    }

    /// Every app and device with its own count, most steps first. An app with more than one device also gets a line for all of them.
    static func choices(_ samples: [Sample]) -> [Choice] {
        var list: [Choice] = []
        for (app, all) in Dictionary(grouping: samples, by: \.app) {
            guard let first = all.first else { continue }
            let devices = Dictionary(grouping: all, by: \.device)
            for (device, own) in devices {
                list.append(Choice(id: app + "|" + device, name: first.name, device: device, phone: own.allSatisfy(\.phone), auto: false, n: count(own)))
            }
            if devices.count > 1 {
                list.append(Choice(id: app + "|*", name: first.name, device: "All devices", phone: false, auto: false, n: count(all)))
            }
        }
        list.sort { $0.n == $1.n ? $0.id < $1.id : $0.n > $1.n }
        // Google Health's tracker, or whatever Google Health has when it doesn't name one. No other app is used unasked.
        let google = list.indices.filter { i in
            let parts = list[i].id.split(separator: "|", maxSplits: 1, omittingEmptySubsequences: false)
            return isGoogle(String(parts[0]), list[i].name) && parts.last != "*"
        }
        if let i = google.first(where: { !list[$0].phone && !list[$0].device.isEmpty }) ?? google.first(where: { !list[$0].phone }) ?? google.first {
            list[i].auto = true
        }
        return list
    }

    static func pick(_ list: [Choice], id: String) -> Choice? {
        id.isEmpty ? list.first(where: \.auto) : list.first { $0.id == id }
    }

    /// The same stretch written twice counts once.
    private static func count(_ samples: [Sample]) -> Int {
        var seen: Set<String> = []
        return Int(samples.reduce(0.0) { sum, s in
            seen.insert("\(s.device) \(s.start.timeIntervalSince1970) \(s.end.timeIntervalSince1970)").inserted ? sum + s.count : sum
        }.rounded())
    }
}
