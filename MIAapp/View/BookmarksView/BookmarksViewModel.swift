//
//  BookmarksViewModel.swift
//  MIAapp
//
//  Created by Sören Kirchner (privat) on 06.08.22.
//

import CloudKit
import Combine
import MIACore
import OSLog

@MainActor
final class BookmarksViewModel: ObservableObject {

    enum State: Equatable {

        case loading
        case loaded
        case unavailable
    }

    @Published
    private(set) var state: State = .loading

    @Published
    private(set) var isUpdating = false

    @Published
    private var recordsByBuildingID: [Int: [CKRecord.ID]] = [:]

    private let recordType = "bookmarks"
    private let bookmarkIDKey = "bookmarkID"
    private var isFetching = false

    init() {

        #if DEBUG
        if TestLaunch.usesIsolatedServices {

            state = TestLaunch.favoritesState
            for id in TestLaunch.favoriteIDs {
                recordsByBuildingID[id] = [CKRecord.ID(recordName: String(id))]
            }
        }
        #endif
    }

    func contains(id: Int) -> Bool {
        recordsByBuildingID[id] != nil
    }

    func fetch() async {

        #if DEBUG
        if TestLaunch.usesIsolatedServices { return }
        #endif

        guard !isFetching, !isUpdating else { return }

        let previousState = state
        isFetching = true
        state = .loading
        defer { isFetching = false }

        do {

            let container = CKContainer.default()
            guard try await container.accountStatus() == .available else {

                try Task.checkCancellation()
                recordsByBuildingID = [:]
                state = .unavailable
                return
            }

            let records = try await fetchRecords(in: container.privateCloudDatabase)
            try Task.checkCancellation()
            recordsByBuildingID = records
            state = .loaded
        } catch {

            if Task.isCancelled {
                state = previousState
            } else {

                recordsByBuildingID = [:]
                state = .unavailable
                Logger.general.error("Failed to load favorites: \(error)")
            }
        }
    }

    func toggle(id: Int) async {

        guard state == .loaded, !isUpdating else { return }

        let previousIDs = recordsByBuildingID[id]
        let record = previousIDs == nil ? makeRecord(for: id) : nil
        recordsByBuildingID[id] = record.map { [$0.recordID] }

        #if DEBUG
        if TestLaunch.usesIsolatedServices { return }
        #endif

        isUpdating = true
        defer { isUpdating = false }

        do {

            let database = CKContainer.default().privateCloudDatabase
            if let record {
                _ = try await database.save(record)
            } else if let previousIDs {

                let results = try await database.modifyRecords(saving: [], deleting: previousIDs)
                for result in results.deleteResults.values {
                    try result.get()
                }
            }
        } catch {

            recordsByBuildingID[id] = previousIDs
            state = .unavailable
            Logger.general.error("Failed to update favorite: \(error)")
        }
    }

    private func fetchRecords(in database: CKDatabase) async throws -> [Int: [CKRecord.ID]] {

        let query = CKQuery(recordType: recordType, predicate: NSPredicate(value: true))
        var page = try await database.records(matching: query, desiredKeys: [bookmarkIDKey])
        var records: [Int: [CKRecord.ID]] = [:]

        while true {

            try Task.checkCancellation()
            for (recordID, result) in page.matchResults {

                let record = try result.get()
                if let id = record[bookmarkIDKey] as? Int {
                    records[id, default: []].append(recordID)
                }
            }

            guard let cursor = page.queryCursor else { return records }
            page = try await database.records(continuingMatchFrom: cursor, desiredKeys: [bookmarkIDKey])
        }
    }

    private func makeRecord(for id: Int) -> CKRecord {

        let record = CKRecord(recordType: recordType)
        record[bookmarkIDKey] = id
        return record
    }
}
