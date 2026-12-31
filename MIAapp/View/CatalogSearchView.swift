import SwiftUI
import MIACore
import MIACoreNetworking

struct CatalogSearchView: View {

    @EnvironmentObject
    private var buildingsViewModel: BuildingsListViewModel

    @EnvironmentObject
    private var architectsViewModel: ArchitectsListViewModel

    @AppStorage(CatalogCountryFlag.storageKey, store: AppAppearance.settingsStore)
    private var showsFlags = false

    let query: String

    var body: some View {

        let results = CatalogSearch.search(
            query,
            buildings: buildingsViewModel.state,
            architects: architectsViewModel.state
        )

        Group {

            if results.isQueryEmpty {

                ContentUnavailableView(
                    "Search the catalog",
                    systemImage: "magnifyingglass",
                    description: Text("Enter a building, place, or architect.")
                )
            } else if results.isComplete && results.buildings.isEmpty && results.architects.isEmpty {

                ContentUnavailableView.search(text: query)
                    .accessibilityIdentifier("catalog.search.no-results")
            } else {

                List {

                    if !results.isComplete {
                        availability(for: results)
                    }

                    if results.prefersArchitectsFirst {

                        architectSection(results)
                        buildingSection(results.buildings)
                    } else {

                        buildingSection(results.buildings)
                        architectSection(results)
                    }
                }
                .scrollContentBackground(.hidden)
                .accessibilityIdentifier("catalog.search.results")
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.miaSurface)
        .navigationTitle("Search")
    }

    @ViewBuilder
    private func availability(for results: CatalogSearch.Result) -> some View {

        if results.buildingAvailability == .loading || results.architectAvailability == .loading {
            ProgressView("Loading catalog")
                .listRowBackground(Color.miaCardSurface)
        }

        if results.buildingAvailability == .failed {

            Button("Retry loading buildings") {
                buildingsViewModel.fetch()
            }
            .listRowBackground(Color.miaCardSurface)
        }

        if results.architectAvailability == .failed {

            Button("Retry loading architects") {
                architectsViewModel.fetch()
            }
            .listRowBackground(Color.miaCardSurface)
        }
    }

    @ViewBuilder
    private func buildingSection(_ buildings: [Building]) -> some View {

        if !buildings.isEmpty {

            Section("Buildings") {

                ForEach(buildings) { building in

                    NavigationLink(value: MIARouter.DetailsRoute.building(id: building.id)) {

                        HStack(spacing: 12) {

                            CatalogBuildingThumbnail(url: building.previewImage)
                                .id(building.previewImage)

                            VStack(alignment: .leading) {

                                Text(building.name)
                                location(for: building)
                                    .accessibilityLabel(Text("\(building.city), \(building.country)"))
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                            .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .listRowBackground(Color.miaCardSurface)
                    .accessibilityIdentifier("catalog.search.building.\(building.id)")
                }
            }
        }
    }

    private func location(for building: Building) -> Text {

        if showsFlags,
           let flag = CatalogCountryFlag.flag(for: building.country) {

            return Text("\(building.city), \(flag)\u{00A0}\(building.country)")
        }
        return Text("\(building.city), \(building.country)")
    }

    @ViewBuilder
    private func architectSection(_ results: CatalogSearch.Result) -> some View {

        if !results.architects.isEmpty {

            Section("Architects") {

                ForEach(results.architects) { architect in

                    NavigationLink(value: MIARouter.DetailsRoute.architect(id: architect.id)) {

                        VStack(alignment: .leading) {

                            Text(architect.fullName)
                            if let counts = results.architectCounts[architect.id] {
                                ArchitectCountLabels(counts: counts)
                            }
                        }
                        .fixedSize(horizontal: false, vertical: true)
                    }
                    .listRowBackground(Color.miaCardSurface)
                    .accessibilityIdentifier("catalog.search.architect.\(architect.id)")
                }
            }
        }
    }
}

struct ArchitectCountLabels: View {

    @Environment(\.dynamicTypeSize)
    private var dynamicTypeSize

    let counts: CatalogSearch.ArchitectCounts

    var body: some View {

        let buildings = counts.buildings == 1 ? Text("1 building") : Text("\(counts.buildings) buildings")
        let cities = counts.cities == 1 ? Text("1 city") : Text("\(counts.cities) cities")
        let countries = counts.countries == 1 ? Text("1 country") : Text("\(counts.countries) countries")

        return ViewThatFits(in: .horizontal) {

            if !dynamicTypeSize.isAccessibilitySize {
                Text("\(buildings) · \(cities) · \(countries)")
                    .fixedSize(horizontal: true, vertical: false)
            }
            VStack(alignment: .leading, spacing: 2) {
                buildings
                cities
                countries
            }
        }
        .font(.subheadline)
        .foregroundStyle(.secondary)
        .accessibilityLabel(Text("\(buildings), \(cities), \(countries)"))
    }
}
