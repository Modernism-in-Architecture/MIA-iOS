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
    private var captionSpacing: CGFloat = 8

    let building: Building
    let searchText: String
    var displayMode: HomeBuildingCardDisplayMode = .classic
    var titleTypeface: HomeBuildingTitleTypeface = .system
    var isHomeCard = false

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

                case .textOnPhoto, .photoFocusWide, .glassCaption:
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

        let edgeToEdge = displayMode == .glassCaption
        let titleFont = edgeToEdge
            ? titleTypeface.font(relativeTo: .body, systemFont: .body)
            : titleTypeface.font(relativeTo: .headline, systemFont: .headline)

        return HomePhotoCardLayout(inset: edgeToEdge ? 0 : glassCaptionInset) {

            caption(
                titleFont: titleFont,
                lineLimit: nil,
                spacing: min(captionSpacing, 16)
            )
                .fixedSize(horizontal: false, vertical: true)
                .padding(edgeToEdge ? classicCaptionPadding : glassCaptionInset)
                .frame(maxWidth: displayMode == .textOnPhoto ? nil : .infinity, alignment: .leading)
                .glassEffect(.regular, in: .rect(cornerRadius: edgeToEdge ? 0 : glassCornerRadius))
            bookmark
        }
        .background {

            MIAAsyncImageView(building.feedImage, background: Color.miaCardSurface)
                .clipped()
                .accessibilityHidden(true)
        }
    }

    private var classicCard: some View {

        VStack(alignment: .leading, spacing: 0) {

            MIAAsyncHeaderImage(url: building.feedImage, background: Color.miaCardSurface)
                .fixedSize(horizontal: false, vertical: isHomeCard)
                .accessibilityHidden(isHomeCard)
                .overlay(alignment: .topTrailing) {
                    bookmark
                }

            caption(
                titleFont: titleTypeface.font(relativeTo: .body, systemFont: .body),
                lineLimit: isHomeCard ? nil : 1,
                spacing: isHomeCard ? min(captionSpacing, 16) : nil
            )
                .fixedSize(horizontal: false, vertical: isHomeCard)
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

    @ViewBuilder
    private var bookmark: some View {

        if cloudKitBookmarksController.contains(id: building.id) {

            Image(systemName: "bookmark.fill")
                .font(.title)
                .foregroundStyle(.red)
                .padding(.trailing, 20)
                .offset(y: -3)
                .shadow(color: .bookmarkShadow, radius: 2, x: 1, y: 1)
                .accessibilityHidden(isHomeCard)
        }
    }
}
