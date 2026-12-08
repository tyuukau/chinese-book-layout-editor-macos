import Foundation

enum SyntaxType: String, CaseIterable, Sendable, Codable {
    case keywords
    case commands
    case types
    case attributes
    case variables
    case values
    case numbers
    case strings
    case characters
    case comments

    var label: String {
        switch self {
        case .keywords: "Keywords"
        case .commands: "Commands"
        case .types: "Types"
        case .attributes: "Attributes"
        case .variables: "Variables"
        case .values: "Values"
        case .numbers: "Numbers"
        case .strings: "Strings"
        case .characters: "Characters"
        case .comments: "Comments"
        }
    }
}
