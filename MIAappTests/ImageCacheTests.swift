import UIKit
import XCTest
@testable import MIACoreNetworking

final class ImageCacheTests: XCTestCase {

    func testExpiredImageIsRemoved() async {

        let cache = ImageCacheManager.instance
        let url = URL(fileURLWithPath: UUID().uuidString)
        await cache.add(image: UIImage(), for: url, until: .distantPast)
        let image = await cache.get(url: url)
        XCTAssertNil(image)
    }

    func testConcurrentReadsPreserveReplacement() async {

        let cache = ImageCacheManager.instance
        let url = URL(fileURLWithPath: UUID().uuidString)
        let replacement = UIImage()
        await cache.add(image: UIImage(), for: url, until: .distantPast)

        await withTaskGroup(of: Void.self) { group in

            for _ in 0..<8 {
                group.addTask { _ = await cache.get(url: url) }
            }
            group.addTask {
                await cache.add(image: replacement, for: url, until: .distantFuture)
            }
        }

        let image = await cache.get(url: url)
        XCTAssertTrue(image === replacement)
    }
}
