//
//  BookmarkToolbarView.swift
//  MIAapp
//
//  Created by Sören Kirchner on 27.06.22.
//

import SwiftUI

struct BookmarkToolbarView: View {

    @EnvironmentObject
    private var favorites: BookmarksViewModel

    let id: Int

    var body: some View {

        Button {
            Task { await favorites.toggle(id: id) }
        } label: {

            Label(
                isBookmarked ? "Remove from Favorites" : "Add to Favorites",
                systemImage: isBookmarked ? "bookmark.fill" : "bookmark"
            )
        }
        .labelStyle(.iconOnly)
        .foregroundStyle(isBookmarked ? Color.red : Color.primary)
        .disabled(favorites.state != .loaded || favorites.isUpdating)
        .accessibilityIdentifier("building.favorite.toggle")
    }

    private var isBookmarked: Bool {
        favorites.contains(id: id)
    }
}
