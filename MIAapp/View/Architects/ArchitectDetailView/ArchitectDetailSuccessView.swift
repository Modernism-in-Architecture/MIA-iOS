//
//  ArchitectDetailView.swift
//  MIAapp
//
//  Created by Sören Kirchner on 08.02.22.
//

import SwiftUI
import MIACore
import MIACoreUI

struct ArchitectDetailSuccessView: View {
    
    @AppStorage(HomeBuildingCardDisplayMode.storageKey, store: AppAppearance.settingsStore)
    private var displayMode = HomeBuildingCardDisplayMode.defaultMode

    let detail: ArchitectDetail

    var body: some View {
        
        ScrollView {
            
            VStack(alignment: .leading) {
                
                MIASection("Architect") {
                    architectDetails
                }
                MIASection("Description", ignoreIf: detail.description.isEmpty) {
                    MIAFoldableText(text: detail.attributedDescription)
                }
                MIASection("Buildings", ignoreIf: detail.relatedBuildings.isEmpty) {
                    BuildingCardGrid(buildings: detail.relatedBuildings, displayMode: displayMode)
                        .padding(.top, 10)
                }
            }
            .padding()
        }
        .navigationBarTitle(detail.fullName)
        .toolbar {
            MIAShareView(url: detail.absoluteURL)
        }
    }
    
    var architectDetails: some View {
        
        VStack(alignment: .leading) {
            
            Text(detail.fullName)
                .font(.headline)
                .padding(.bottom, 5)
            if !detail.birth.isEmpty {
                
                Text("\(Image(systemName: "heart.circle")) \(detail.birth)")
                    .lineLimit(1)
            }
            if !detail.death.isEmpty {
                
                Text("\(Image(systemName: "heart.slash.circle")) \(detail.death)")
                    .lineLimit(1)
            }
        }
    }
}
