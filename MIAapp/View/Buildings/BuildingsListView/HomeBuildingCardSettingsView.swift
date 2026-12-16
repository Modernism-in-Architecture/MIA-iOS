import SwiftUI

struct HomeBuildingCardSettingsView: View {

    @Binding
    var displayMode: HomeBuildingCardDisplayMode

    @Binding
    var titleTypeface: HomeBuildingTitleTypeface

    @Environment(\.dismiss)
    private var dismiss

    var body: some View {

        NavigationStack {

            Form {

                Picker("Building Cards", selection: $displayMode) {

                    Text("Photo Focus")
                        .tag(HomeBuildingCardDisplayMode.textOnPhoto)
                    Text("Image & Text")
                        .tag(HomeBuildingCardDisplayMode.classic)
                }
                .pickerStyle(.inline)

                Picker("Title Typeface", selection: $titleTypeface) {

                    Text("System")
                        .tag(HomeBuildingTitleTypeface.system)
                    Text("Jost Medium")
                        .tag(HomeBuildingTitleTypeface.jost)
                    Text("NeverMind Bauhaus")
                        .tag(HomeBuildingTitleTypeface.bauhaus)
                }
                .pickerStyle(.inline)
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
    }
}
