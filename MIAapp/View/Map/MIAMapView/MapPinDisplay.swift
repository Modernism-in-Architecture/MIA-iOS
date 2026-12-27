import MapKit

struct MapPinDisplay {

    let rect: MKMapRect
    let distance: CLLocationDistance

    var showsShadow: Bool {
        distance < .shadowDistanceLimit
    }

    func visibleBuildings(in buildings: [MapBuilding]) -> [MapBuilding] {
        buildings.filter { includes($0.point) }
    }

    func includes(_ point: MKMapPoint) -> Bool {

        guard !rect.isNull, !rect.isEmpty else { return true }

        // Half a viewport of padding on each side, wrapping at the date line.
        let dx = (point.x - rect.midX).remainder(dividingBy: MKMapRect.world.width)
        return abs(dx) <= rect.width && abs(point.y - rect.midY) <= rect.height
    }

    @MainActor
    func pins(
        for buildings: [MapBuilding],
        width: CGFloat,
        project: (CLLocationCoordinate2D) -> CGPoint? = { _ in nil }
    ) -> [MapPinGroup] {

        let visible = visibleBuildings(in: buildings)

        // Keep the entire last zoom step free of clusters.
        guard distance > .defaultCameraDistance * 2,
              width > 0, !rect.isEmpty, !rect.isNull else {
            return visible.map { MapPinGroup(building: $0) }
        }

        // Compare nearby seeds only. Keep the seed fixed as the group's center moves.
        let radius = rect.width * 40 / width
        guard radius.isFinite, radius > 0 else { return visible.map { MapPinGroup(building: $0) } }
        var groups: [MapPinGroup] = []
        var cells: [Cell: [Int]] = [:]
        for building in visible {

            var point = building.point
            point.x = rect.midX + (point.x - rect.midX).remainder(dividingBy: MKMapRect.world.width)
            let x = Int(floor((point.x - rect.minX) / radius))
            let y = Int(floor((point.y - rect.minY) / radius))
            var nearest: Int?
            var best = radius * radius
            for column in (x - 1)...(x + 1) {

                for row in (y - 1)...(y + 1) {

                    for index in cells[Cell(x: column, y: row)] ?? [] {

                        let dx = groups[index].seed.x - point.x
                        let dy = groups[index].seed.y - point.y
                        let squared = dx * dx + dy * dy
                        if squared < best {

                            nearest = index
                            best = squared
                        }
                    }
                }
            }
            if let nearest {
                groups[nearest].add(point)
            } else {

                cells[Cell(x: x, y: y), default: []].append(groups.count)
                groups.append(MapPinGroup(building: building, point: point))
            }
        }
        return resolveOverlaps(groups, width: width, project: project)
    }

    @MainActor
    private func resolveOverlaps(
        _ groups: [MapPinGroup],
        width: CGFloat,
        project: (CLLocationCoordinate2D) -> CGPoint?
    ) -> [MapPinGroup] {

        let scale = width / rect.width
        var placed: [Marker] = []
        for group in groups {

            var candidate = group
            while true {

                let marker = Marker(group: candidate, position: project(candidate.coordinate))
                guard let index = placed.firstIndex(where: { marker.overlaps($0, scale: scale) }) else {

                    placed.append(marker)
                    break
                }

                // Both the radius and center can change. Recheck all neighbors after a merge.
                var existing = placed.remove(at: index).group
                existing.add(candidate.center, weight: candidate.count)
                candidate = existing
            }
        }
        return placed.map(\.group)
    }

    private struct Marker {

        let group: MapPinGroup
        let position: CGPoint?
        let radius: CGFloat

        @MainActor
        init(group: MapPinGroup, position: CGPoint?) {

            self.group = group
            self.position = position
            radius = group.count == 1 ? 18 : MapClusterBadge.diameter(for: group.count) / 2 + 2
        }

        func overlaps(_ other: Marker, scale: CGFloat) -> Bool {

            let dx: CGFloat
            let dy: CGFloat
            if let position, let target = other.position {

                dx = position.x - target.x
                dy = position.y - target.y
            } else {

                // MapKit can omit projections outside the screen in the padded area.
                dx = (group.center.x - other.group.center.x) * scale
                dy = (group.center.y - other.group.center.y) * scale
            }
            let spacing = radius + other.radius + 4
            return dx * dx + dy * dy < spacing * spacing
        }
    }

    private struct Cell: Hashable {

        let x: Int
        let y: Int
    }
}
