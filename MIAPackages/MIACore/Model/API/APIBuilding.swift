//
//  APIBuilding.swift
//  MIAapp
//
//  Created by Sören Kirchner (privat) on 08.07.23.
//

import Foundation

public struct APIBuildings: Decodable {
    
    var data: [APIBuilding]
}

extension APIBuildings {

    public struct APIBuilding: Decodable, Identifiable, Hashable {

        public let id: Int
        let name: String
        let yearOfConstruction: String
        let city: String
        let country: String
        let latitude: Double
        let longitude: Double
        let feedImage: URL
        let previewImage: URL?
        let architectIDs: [Int]

        private enum CodingKeys: String, CodingKey {

            case id, name, yearOfConstruction, city, country, latitude, longitude
            case feedImage, previewImage, architects
        }

        public init(from decoder: Decoder) throws {

            let container = try decoder.container(keyedBy: CodingKeys.self)
            id = try container.decode(Int.self, forKey: .id)
            name = try container.decode(String.self, forKey: .name)
            yearOfConstruction = try container.decode(String.self, forKey: .yearOfConstruction)
            city = try container.decodeIfPresent(String.self, forKey: .city) ?? ""
            country = try container.decodeIfPresent(String.self, forKey: .country) ?? ""
            latitude = try container.decode(Double.self, forKey: .latitude)
            longitude = try container.decode(Double.self, forKey: .longitude)
            feedImage = try container.decode(URL.self, forKey: .feedImage)
            previewImage = try container.decodeIfPresent(URL.self, forKey: .previewImage)

            let architects = (try? container.decode([ArchitectReference].self, forKey: .architects)) ?? []
            var seenIDs = Set<Int>()
            architectIDs = architects.compactMap(\.id).filter { seenIDs.insert($0).inserted }
        }

        private struct ArchitectReference: Decodable {

            let id: Int?

            private enum CodingKeys: String, CodingKey {
                case id
            }

            init(from decoder: Decoder) {

                let container = try? decoder.container(keyedBy: CodingKeys.self)
                id = try? container?.decode(Int.self, forKey: .id)
            }
        }
    }
}
