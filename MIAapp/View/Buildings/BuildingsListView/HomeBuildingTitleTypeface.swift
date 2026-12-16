import SwiftUI

enum HomeBuildingTitleTypeface: String {

    case system
    case jost
    case bauhaus

    func font(relativeTo style: Font.TextStyle, systemFont: Font) -> Font {

        switch self {

        case .system:
            systemFont

        case .jost:
            .custom("Jost-Medium", size: 17, relativeTo: style)

        case .bauhaus:
            .custom("NeverMindBauhaus-Medium", size: 17, relativeTo: style)
        }
    }
}
