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
            return (200, "application/json", Data(#"{"data":[]}"#.utf8))
        case ("fixture.invalid", "/house.png"):
            guard let image = Data(base64Encoded: imageBase64) else { return nil }
            return (200, "image/png", image)
        default:
            return nil
        }
    }

    private static let buildings = """
    {
      "data": [
        {
          "id": 42,
          "name": "Fixture House",
          "yearOfConstruction": "1929",
          "city": "Dessau",
          "country": "Germany",
          "latitude": 51.84,
          "longitude": 12.23,
          "feedImage": "https://fixture.invalid/house.png",
          "previewImage": "https://fixture.invalid/house.png"
        }
      ]
    }
    """

    private static let buildingDetail = """
    {
      "data": {
        "id": 42,
        "name": "Fixture House",
        "yearOfConstruction": "1929",
        "isProtected": false,
        "address": "",
        "zipCode": "",
        "city": "",
        "country": "Germany",
        "latitude": 51.84,
        "longitude": 12.23,
        "feedImage": "https://fixture.invalid/house.png",
        "galleryImages": [
          "https://fixture.invalid/house.png"
        ],
        "subtitle": "Deterministic fixture detail",
        "todaysUse": "",
        "buildingType": "",
        "history": "",
        "historyMarkdown": "",
        "description": "",
        "descriptionMarkdown": "",
        "directions": "",
        "architects": [],
        "absoluteURL": "https://fixture.invalid/buildings/42"
      }
    }
    """

    private static let imageBase64 =
        "iVBORw0KGgoAAAANSUhEUgAAAAQAAAAECAIAAAAmkwkpAAAAEElEQVR4nGNwSGiAIwbiOADQQxIBwx/megAAAABJRU5ErkJggg=="
}
#endif
