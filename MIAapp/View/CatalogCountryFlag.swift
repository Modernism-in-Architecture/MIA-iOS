enum CatalogCountryFlag {

    static let storageKey = "catalog.search.countryFlags"

    private static let flags = [
        "austria": "🇦🇹",
        "belgium": "🇧🇪",
        "bosnia and herzegovina": "🇧🇦",
        "china": "🇨🇳",
        "croatia": "🇭🇷",
        "czechia": "🇨🇿",
        "germany": "🇩🇪",
        "greece": "🇬🇷",
        "hungary": "🇭🇺",
        "italy": "🇮🇹",
        "malta": "🇲🇹",
        "netherlands": "🇳🇱",
        "norway": "🇳🇴",
        "poland": "🇵🇱",
        "portugal": "🇵🇹",
        "serbia": "🇷🇸",
        "slovakia": "🇸🇰",
        "spain": "🇪🇸",
        "switzerland": "🇨🇭",
        "united kingdom": "🇬🇧",
        "usa": "🇺🇸",
        "vietnam": "🇻🇳",
    ]

    static func flag(for country: String) -> String? {

        let name = country.lowercased().split(whereSeparator: \.isWhitespace).joined(separator: " ")
        return flags[name]
    }
}
