import SwiftUI

struct HomeBuildingCardSettingsView: View {

    @Binding
    var displayMode: HomeBuildingCardDisplayMode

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
