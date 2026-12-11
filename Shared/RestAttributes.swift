import ActivityKit
import Foundation

// What the Dynamic Island / lock screen countdown needs to know
struct RestAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        var endDate: Date
        var done: Bool
    }
    var totalSeconds: Int
}

func fmt(_ s: Int) -> String { "\(s / 60):" + String(format: "%02d", s % 60) }
