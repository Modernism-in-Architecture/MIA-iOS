enum HomeBuildingCardDisplayMode: String {

    static let storageKey = "homeBuildingCardDisplayMode"
    static let defaultMode = HomeBuildingCardDisplayMode.textOnPhoto

    case textOnPhoto
    case classic
    case glassCaption
    case photoFocusWide
}
