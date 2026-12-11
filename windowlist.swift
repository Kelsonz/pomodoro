import CoreGraphics
import Foundation
let list = CGWindowListCopyWindowInfo([.optionAll], kCGNullWindowID) as? [[String: Any]] ?? []
for w in list {
    let owner = w[kCGWindowOwnerName as String] as? String ?? ""
    if owner.contains("番茄") {
        let number = w[kCGWindowNumber as String] as? Int ?? -1
        let b = w[kCGWindowBounds as String] as? [String: Any] ?? [:]
        print("\(number)|\(b["X"] ?? 0)|\(b["Y"] ?? 0)|\(b["Width"] ?? 0)|\(b["Height"] ?? 0)")
    }
}
