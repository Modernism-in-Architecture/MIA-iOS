//
//  BuildingsListCellView.swift
//  MIAapp
//
//  Created by Sören Kirchner on 18.10.21.
//

import SwiftUI
import MIACore
import MIACoreUI

struct BuildingsListCellView: View {

    @EnvironmentObject
    private var cloudKitBookmarksController: BookmarksViewModel

    @ScaledMetric(relativeTo: .caption)
    private var photoCaptionSpacing: CGFloat = 8

    let building: Building
    let searchText: String
    var displayMode: HomeBuildingCardDisplayMode = .classic
    var titleTypeface: HomeBuildingTitleTypeface = .system

    private let photoCardAspectRatio: CGFloat = 1.05
    private let cardCornerRadius: CGFloat = 10
    private let glassCornerRadius: CGFloat = 16
    private let glassCaptionInset: CGFloat = 12
    private let classicCaptionPadding: CGFloat = 16

    var body: some View {

        if !searchText.isEmpty {
            caption(titleFont: nil, lineLimit: 1)
        } else {

            Group {

                switch displayMode {

                case .textOnPhoto:
                    photoCard

                case .classic:
                    classicCard
                }
            }
            .clipShape(.rect(cornerRadius: cardCornerRadius))
            .contentShape(.rect(cornerRadius: cardCornerRadius))
            .shadow(color: .shadow, radius: 3, x: 2, y: 2)
        }
    }

    private var photoCard: some View {

        ZStack(alignment: .bottomLeading) {

            Color.clear
                .aspectRatio(photoCardAspectRatio, contentMode: .fit)
                .accessibilityHidden(true)

            caption(
                titleFont: titleTypeface.font(relativeTo: .headline, systemFont: .headline),
                lineLimit: nil,
                spacing: photoCaptionSpacing
            )
                .fixedSize(horizontal: false, vertical: true)
                .padding(glassCaptionInset)
                .glassEffect(.regular, in: .rect(cornerRadius: glassCornerRadius))
                .padding(glassCaptionInset)
        }
        .background {

            MIAAsyncImageView(building.feedImage, background: Color.miaCardSurface)
                .clipped()
                .accessibilityHidden(true)
        }
        .overlay(alignment: .top) {
            bookmark
        }
    }

    private var classicCard: some View {

        VStack(alignment: .leading, spacing: 0) {

            MIAAsyncHeaderImage(url: building.feedImage, background: Color.miaCardSurface)
                .overlay(alignment: .top) {
                    bookmark
                }

            caption(titleFont: titleTypeface.font(relativeTo: .body, systemFont: .body), lineLimit: 1)
                .padding(classicCaptionPadding)
        }
        .background(Color.miaCardSurface)
    }

    private func caption(titleFont: Font?, lineLimit: Int?, spacing: CGFloat? = nil) -> some View {

        VStack(alignment: .leading, spacing: spacing) {

            Text(building.name)
                .font(titleFont)
                .accessibilityIdentifier("buildings.row.\(building.id)")
            Text("\(building.city), \(building.country)")
                .font(.caption)
                .accessibilityIdentifier("buildings.location.\(displayMode.rawValue).\(building.id)")
        }
        .lineLimit(lineLimit)
    }

    private var bookmark: some View {

        HStack {

            Spacer()
            if cloudKitBookmarksController.contains(id: building.id) {

                Image(systemName: "bookmark.fill")
                    .font(.title)
                    .foregroundStyle(.red)
                    .padding(.trailing, 20)
                    .offset(y: -3)
                    .shadow(color: .bookmarkShadow, radius: 2, x: 1, y: 1)
            }
        }
    }
}
