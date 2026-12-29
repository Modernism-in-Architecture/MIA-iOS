import Combine
import Foundation
import MIACore
import UIKit
@testable import MIACoreNetworking
import XCTest
@testable import MIA

final class BuildingFetchingTests: XCTestCase {

    func testArchitectMappingPreservesNameAndRendersMarkdown() async throws {

        let session = FixtureURLProtocol.makeSession()
        defer { session.finishTasksAndInvalidate() }
        let mapper = ArchitectsMapper()
        let list = try await session.data(from: XCTUnwrap(URL(string: "https://modernism-in-architecture.org/api/v1/architects")))
        let architects = mapper.map(try JSONDecoder().decode(APIArchitects.self, from: list.0))
        XCTAssertEqual(architects.first?.fullName, "Gropius, Walter")

        let detail = try await session.data(from: XCTUnwrap(URL(string: "https://modernism-in-architecture.org/api/v1/architects/7")))
        let json = String(decoding: detail.0, as: UTF8.self)
            .replacingOccurrences(of: #""descriptionMarkdown": """#, with: #""descriptionMarkdown": "**Bauhaus**""#)
        let model = mapper.map(try JSONDecoder().decode(APIArchitectDetail.self, from: Data(json.utf8)))
        XCTAssertEqual(model.id, 7)
        XCTAssertEqual(String(model.attributedDescription.characters), "Bauhaus")
    }

    func testHTTPResponses() async throws {

        let session = fixtureSession()
        defer { session.finishTasksAndInvalidate() }

        switch await MIAClient.fetch(.building(id: 200), session: session) {

        case .success(let response):
            XCTAssertEqual(response.data, Data("fixture".utf8))
        case .failure(let error):
            XCTFail("Unexpected error: \(error)")
        }

        switch await MIAClient.fetch(.building(id: 404), session: session) {

        case .failure(.HTTPClientError(let response)):
            XCTAssertEqual(response.statusCode, 404)
        default:
            XCTFail("Expected a client error")
        }

        switch await MIAClient.fetch(.building(id: 503), session: session) {

        case .failure(.HTTPServerError(let response)):
            XCTAssertEqual(response.statusCode, 503)
        default:
            XCTFail("Expected a server error")
        }

        switch await MIAClient.fetch(.buildings, session: session) {

        case .failure(.InternalError):
            break
        default:
            XCTFail("Unknown fixture request must fail")
        }
    }

    @MainActor
    func testOlderDetailSuccessCannotReplaceNewerFailure() async {

        let fetcher = DelayedDetailFetcher()
        let model = BuildingViewModel(buildingFetcher: fetcher)
        let oldRequest = Task { await model.fetchData(for: 42) }
        await fetcher.waitForFirstRequest()
        await model.fetchData(for: 43)
        await fetcher.finishFirstRequest()
        await oldRequest.value
        guard case .error(.network) = model.detail else {
            return XCTFail("The newer failure must remain visible")
        }
    }

    @MainActor
    func testCancelledDetailFailureCannotReplaceNewerSuccess() async {

        let fetcher = DelayedDetailFetcher()
        let model = BuildingViewModel(buildingFetcher: fetcher)
        let oldRequest = Task { await model.fetchData(for: 43) }
        await fetcher.waitForFirstRequest()
        oldRequest.cancel()
        await model.fetchData(for: 42)
        await fetcher.finishFirstRequest()
        await oldRequest.value
        guard case .success(let detail) = model.detail else {
            return XCTFail("The newer detail must remain visible")
        }
        XCTAssertEqual(detail.id, 42)
    }

    @MainActor
    func testListAndDetailLoadingSuccess() async throws {

        let fetcher = StubBuildingFetcher()
        let list = BuildingsListViewModel(buildingFetcher: fetcher)
        let detail = BuildingViewModel(buildingFetcher: fetcher)
        guard case .loading = list.state, case .loading = detail.detail else {

            XCTFail("Expected initial loading states")
            return
        }

        await refreshAndWait(list)
        await detail.fetchData(for: 42)

        guard case .success(let buildings) = list.state, case .success(let building) = detail.detail else {

            XCTFail("Expected loaded building list and detail")
            return
        }
        XCTAssertTrue(buildings.isEmpty)
        XCTAssertEqual(building.id, 42)
    }

    @MainActor
    func testListAndDetailLoadingFailure() async {

        let fetcher = StubBuildingFetcher(shouldFail: true)
        let list = BuildingsListViewModel(buildingFetcher: fetcher)
        let detail = BuildingViewModel(buildingFetcher: fetcher)

        await refreshAndWait(list)
        await detail.fetchData(for: 42)

        guard case .error(.network) = list.state, case .error(.network) = detail.detail else {

            XCTFail("Expected network errors in both view models")
            return
        }
    }

    @MainActor
    func testListCanLoadAgainAfterNetworkError() async {

        let fetcher = StubBuildingFetcher(shouldFail: true)
        let viewModel = BuildingsListViewModel(buildingFetcher: fetcher)

        await refreshAndWait(viewModel)
        guard case .error(.network) = viewModel.state else {

            XCTFail("Expected the first load to fail")
            return
        }

        await fetcher.recover()
        await refreshAndWait(viewModel)
        guard case .success(let buildings) = viewModel.state else {

            XCTFail("Expected the existing refresh operation to recover")
            return
        }
        XCTAssertTrue(buildings.isEmpty)
    }

    func testDebugFixturesServeListDetailAndImage() async throws {

        let session = FixtureURLProtocol.makeSession()
        defer { session.finishTasksAndInvalidate() }
        let fetcher = RemoteBuildingFetcher(session: session)
        let buildings = try await fetcher.getBuildings()
        XCTAssertEqual(buildings.map(\.id), [42, 43])

        let detail = try await fetcher.getBuildingDetail(for: 42)
        XCTAssertEqual(detail.name, "Fixture House")
        let imageURL = try XCTUnwrap(detail.feedImageURL)
        let (data, _) = try await session.data(from: imageURL)
        XCTAssertNotNil(UIImage(data: data))

        let unknownURL = try XCTUnwrap(URL(string: "https://fixture.invalid/unknown"))
        do {

            _ = try await session.data(from: unknownURL)
            XCTFail("Unknown debug fixture request must fail")
        } catch let error as URLError {
            XCTAssertEqual(error.code, .resourceUnavailable)
        }
    }

    @MainActor
    private func refreshAndWait(_ viewModel: BuildingsListViewModel) async {

        let changed = XCTestExpectation(description: "Building list publishes the refresh result")
        let subscription = viewModel.$state.dropFirst().first().sink { _ in
            changed.fulfill()
        }

        await viewModel.refresh()
        let result = await XCTWaiter.fulfillment(of: [changed], timeout: 5)
        withExtendedLifetime(subscription) {
            XCTAssertEqual(result, .completed)
        }
    }

    private func fixtureSession() -> URLSession {

        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [HTTPFixtureProtocol.self]
        return URLSession(configuration: configuration)
    }
}

private actor DelayedDetailFetcher: BuildingFetching {

    private let started = AsyncStream<Void>.makeStream()
    private let resume = AsyncStream<Void>.makeStream()
    private var isFirstRequest = true

    func waitForFirstRequest() async {

        var iterator = started.stream.makeAsyncIterator()
        _ = await iterator.next()
    }

    func finishFirstRequest() {
        resume.continuation.finish()
    }

    func getBuildings() async throws(ManagerError) -> [Building] {
        []
    }

    func getBuildingDetail(for id: Int) async throws(ManagerError) -> BuildingDetail {

        if isFirstRequest {

            isFirstRequest = false
            started.continuation.finish()
            var iterator = resume.stream.makeAsyncIterator()
            _ = await iterator.next()
        }
        return try await StubBuildingFetcher(shouldFail: id == 43).getBuildingDetail(for: id)
    }
}

private actor StubBuildingFetcher: BuildingFetching {

    private var shouldFail: Bool

    init(shouldFail: Bool = false) {
        self.shouldFail = shouldFail
    }

    func recover() {
        shouldFail = false
    }

    func getBuildings() async throws(ManagerError) -> [Building] {

        if shouldFail { throw .network }
        return []
    }

    func getBuildingDetail(for id: Int) async throws(ManagerError) -> BuildingDetail {

        if shouldFail { throw .network }
        let bundle = Bundle(for: BuildingFetchingTests.self)
        guard let url = bundle.url(forResource: "building-detail", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let response = try? JSONDecoder().decode(APIBuildingDetail.self, from: data) else {
            throw .unknown
        }
        return BuildingsMapper().map(response)
    }
}

private final class HTTPFixtureProtocol: URLProtocol {

    override class func canInit(with request: URLRequest) -> Bool {
        true
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    override func startLoading() {

        guard let url = request.url,
              url.host == "modernism-in-architecture.org",
              url.path.hasPrefix("/api/v1/buildings/"),
              let status = Int(url.lastPathComponent),
              [200, 404, 503].contains(status),
              let response = HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: nil) else {

            client?.urlProtocol(self, didFailWithError: URLError(.resourceUnavailable))
            return
        }

        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data("fixture".utf8))
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}
