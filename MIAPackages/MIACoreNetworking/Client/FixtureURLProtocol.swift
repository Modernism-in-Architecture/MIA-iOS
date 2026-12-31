#if DEBUG
import Foundation
import os

final class FixtureURLProtocol: URLProtocol {

    private static let failedFirstRequest = OSAllocatedUnfairLock(initialState: false)

    static func makeSession() -> URLSession {

        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [FixtureURLProtocol.self]
        configuration.urlCache = nil
        return URLSession(configuration: configuration)
    }

    override class func canInit(with request: URLRequest) -> Bool {
        true
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    override func startLoading() {

        guard request.httpMethod == "GET",
              let url = request.url,
              let fixture = Self.response(for: url),
              let response = HTTPURLResponse(
                  url: url,
                  statusCode: fixture.status,
                  httpVersion: nil,
                  headerFields: ["Content-Type": fixture.contentType]
              ) else {

            client?.urlProtocol(self, didFailWithError: URLError(.resourceUnavailable))
            return
        }

        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: fixture.data)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}

    private static func response(for url: URL) -> (status: Int, contentType: String, data: Data)? {

        switch (url.host, url.path) {

        case ("modernism-in-architecture.org", "/api/v1/buildings"):
            let shouldFail = ProcessInfo.processInfo.arguments.contains("--mia-fail-first-buildings")
                && failedFirstRequest.withLock { failed in

                    defer { failed = true }
                    return !failed
                }
            return (shouldFail ? 503 : 200, "application/json", Data((shouldFail ? "{}" : buildings).utf8))

        case ("modernism-in-architecture.org", "/api/v1/buildings/42"):
            return (200, "application/json", Data(buildingDetail.utf8))

        case ("modernism-in-architecture.org", "/api/v1/architects"):
            return (200, "application/json", Data(architects.utf8))

        case ("modernism-in-architecture.org", "/api/v1/architects/7"):
            return (200, "application/json", Data(architectDetail.utf8))

        case ("fixture.invalid", "/house.png"):
            guard let image = Data(base64Encoded: imageBase64) else { return nil }
            return (200, "image/png", image)

        case ("fixture.invalid", "/catalog-preview.png"):
            guard let image = Data(base64Encoded: imageBase64) else { return nil }
            return (200, "image/png", image)

        case ("fixture.invalid", "/unavailable-preview.png"):
            return (404, "text/plain", Data())

        case ("fixture.invalid", "/invalid-photo.png"):
            return (200, "image/png", Data("Invalid image".utf8))

        default:
            return nil
        }
    }

    private static let buildings = {

        let testsThumbnails = ProcessInfo.processInfo.arguments.contains("--mia-test-catalog-thumbnails")
        let otherBuildings = testsThumbnails ? thumbnailBuildings : fixtureLibrary

        return """
    {
      "data": [
        \(fixtureHouse),
        \(otherBuildings)
      ]
    }
    """
    }()

    private static let testsRelatedBuildings = ProcessInfo.processInfo.arguments.contains("--mia-test-related-buildings")
    private static let houseName = testsRelatedBuildings ? "Museum of Modern Architecture" : "Fixture House"

    private static let people = {

        let architect = #"{"id": 7, "firstName": "Walter", "lastName": "Gropius"}"#
        if ProcessInfo.processInfo.arguments.contains("--mia-test-multiple-architects") {
            return architect + #",{"id": 8, "firstName": "Margarete", "lastName": "Schütte-Lihotzky von Hohenberg"}"#
        }
        return architect
    }()

    private static let detailPeople = ProcessInfo.processInfo.arguments.contains("--mia-test-building-architects")
        || ProcessInfo.processInfo.arguments.contains("--mia-test-multiple-architects") ? people : ""

    private static let fixtureHouse = {

        let testsThumbnails = ProcessInfo.processInfo.arguments.contains("--mia-test-catalog-thumbnails")
        let failsMapImage = ProcessInfo.processInfo.arguments.contains("--mia-fail-map-image")
        let previewPath = testsThumbnails ? "catalog-preview.png" : "house.png"
        let comparesFlags = ProcessInfo.processInfo.arguments.contains("--mia-compare-flags")
        let city = comparesFlags ? "Bajina Bašta (Бајина Башта)" : "Dessau"
        let country = comparesFlags ? "Serbia" : "Germany"
        return """
        {
          "id": 42,
          "name": "\(houseName)",
          "yearOfConstruction": "1929",
          "city": "\(city)",
          "country": "\(country)",
          "architects": [\(people)],
          "latitude": 51.84,
          "longitude": 12.23,
          "feedImage": "https://fixture.invalid/\(failsMapImage ? "unavailable-preview.png" : "house.png")",
          "previewImage": "https://fixture.invalid/\(previewPath)"
        }
        """
    }()

    private static let fixtureLibrary = """
        {
          "id": 43,
          "name": "Fixture Library",
          "yearOfConstruction": "1931",
          "city": "Berlin",
          "country": "Germany",
          "latitude": 52.52,
          "longitude": 13.40,
          "feedImage": "https://fixture.invalid/house.png",
          "previewImage": "https://fixture.invalid/house.png"
        }
    """

    private static let thumbnailBuildings = """
    {
      "id": 43,
      "name": "Fixture House with a Long Name for the Museum of Modern Architecture",
      "yearOfConstruction": "1931",
      "city": "Dessau",
      "country": "Germany",
      "latitude": 51.85,
      "longitude": 12.24,
      "feedImage": "https://fixture.invalid/house.png"
    },
    {
      "id": 44,
      "name": "Fixture Library",
      "yearOfConstruction": "1932",
      "city": "Dessau",
      "country": "Germany",
      "latitude": 51.86,
      "longitude": 12.25,
      "feedImage": "https://fixture.invalid/house.png",
      "previewImage": "https://fixture.invalid/unavailable-preview.png"
    }
    """

    private static let galleryImages: [String] = {

        let house = "https://fixture.invalid/house.png"
        let arguments = ProcessInfo.processInfo.arguments
        if arguments.contains("--mia-empty-gallery") { return [] }
        if arguments.contains("--mia-test-gallery") {
            return [house, "https://fixture.invalid/unavailable-preview.png", house, "https://fixture.invalid/invalid-photo.png"]
        }
        return [house]
    }()

    private static let buildingDetail = """
    {
      "data": {
        "id": 42,
        "name": "\(houseName)",
        "yearOfConstruction": "1929",
        "isProtected": false,
        "address": "",
        "zipCode": "",
        "city": "",
        "country": "Germany",
        "latitude": 51.84,
        "longitude": 12.23,
        "feedImage": "https://fixture.invalid/house.png",
        "galleryImages": [\(galleryImages.map { "\"\($0)\"" }.joined(separator: ", "))],
        "subtitle": "Deterministic fixture detail",
        "todaysUse": "",
        "buildingType": "",
        "history": "",
        "historyMarkdown": "",
        "description": "",
        "descriptionMarkdown": "",
        "directions": "",
        "architects": [\(detailPeople)],
        "absoluteURL": "https://fixture.invalid/buildings/42"
      }
    }
    """

    private static let architects = """
    {"data": [{"id": 7, "firstName": "Walter", "lastName": "Gropius"}]}
    """

    private static let architectDetail = """
    {
      "data": {
        "id": 7,
        "firstName": "Walter",
        "lastName": "Gropius",
        "birthDay": null,
        "birthPlace": "",
        "birthCountry": "",
        "deathDay": null,
        "deathPlace": "",
        "deathCountry": "",
        "description": "",
        "descriptionMarkdown": "",
        "relatedBuildings": [\(testsRelatedBuildings ? fixtureHouse + ", " + fixtureLibrary : "")],
        "absoluteURL": "https://fixture.invalid/architects/7"
      }
    }
    """

    private static let imageBase64 =
        "iVBORw0KGgoAAAANSUhEUgAAAAQAAAAECAIAAAAmkwkpAAAAEElEQVR4nGNwSGiAIwbiOADQQxIBwx/megAAAABJRU5ErkJggg=="
}
#endif
