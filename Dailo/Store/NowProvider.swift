import Foundation

protocol NowProvider: Sendable {
    var now: Date { get }
}

struct SystemNowProvider: NowProvider {
    var now: Date { Date() }
}

struct FixedNowProvider: NowProvider {
    let now: Date
}
