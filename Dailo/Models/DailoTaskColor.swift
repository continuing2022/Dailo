import SwiftUI

enum DailoTaskColor: String, CaseIterable, Codable, Sendable, Equatable {
    case mint
    case butter
    case sky
    case peach
    case lilac
    case rose

    var color: Color {
        switch self {
        case .mint: .dailoMint
        case .butter: .dailoButter
        case .sky: .dailoSky
        case .peach: .dailoPeach
        case .lilac: .dailoLilac
        case .rose: .dailoRose
        }
    }
}
