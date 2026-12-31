import SwiftUI

struct HomeBuildingCardSettingsView: View {

    @Binding
    var displayMode: HomeBuildingCardDisplayMode

    @Binding
    var titleTypeface: HomeBuildingTitleTypeface

    @Environment(\.dismiss)
    private var dismiss

    @AppStorage(AppAppearance.storageKey, store: AppAppearance.settingsStore)
    private var appearance: AppAppearance = .system

    @AppStorage(CatalogCountryFlag.storageKey, store: AppAppearance.settingsStore)
    private var showsFlags = false

    var body: some View {

        NavigationStack {

            Form {

                Picker("Appearance", selection: $appearance) {

                    ForEach(AppAppearance.allCases, id: \.self) { option in
                        Text(option.title).tag(option)
                    }
                }
                .pickerStyle(.menu)
                .accessibilityValue(Text(appearance.title))
                .accessibilityIdentifier("app.appearance")
                .listRowBackground(Color.miaCardSurface)

                Toggle("Country flags", isOn: $showsFlags)
                    .accessibilityIdentifier("catalog.search.countryFlags")
                    .listRowBackground(Color.miaCardSurface)

                Picker("Building Cards", selection: $displayMode) {

                    Text("Photo Focus")
                        .tag(HomeBuildingCardDisplayMode.textOnPhoto)
                    Text("Photo Focus Wide")
                        .tag(HomeBuildingCardDisplayMode.photoFocusWide)
                    Text("Image & Text")
                        .tag(HomeBuildingCardDisplayMode.classic)
                    Text("Glass Caption")
                        .tag(HomeBuildingCardDisplayMode.glassCaption)
                }
                .pickerStyle(.inline)
                .listRowBackground(Color.miaCardSurface)

                Picker("Title Typeface", selection: $titleTypeface) {

                    Text("System Font")
                        .tag(HomeBuildingTitleTypeface.system)
                    Text("Jost Medium")
                        .tag(HomeBuildingTitleTypeface.jost)
                    Text("NeverMind Bauhaus")
                        .tag(HomeBuildingTitleTypeface.bauhaus)
                }
                .pickerStyle(.inline)
                .listRowBackground(Color.miaCardSurface)
            }
            .scrollContentBackground(.hidden)
            .background {
                Color.miaSurface.ignoresSafeArea()
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {

                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .accessibilityIdentifier("home.settings.done")
                }
            }
        }
        .preferredColorScheme(appearance.colorScheme)
    }
}
