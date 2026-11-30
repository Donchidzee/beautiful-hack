import Foundation

enum AppTab: Hashable {
    case protection
    case assistant
    case journey

    var title: String {
        switch self {
        case .protection: "Protezione"
        case .assistant: "Assistente"
        case .journey: "Percorso"
        }
    }

    var symbolName: String {
        switch self {
        case .protection: "shield.lefthalf.filled"
        case .assistant: "bubble.left.and.text.bubble.right"
        case .journey: "point.topleft.down.to.point.bottomright.curvepath"
        }
    }
}
