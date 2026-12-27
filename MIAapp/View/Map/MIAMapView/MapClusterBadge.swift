import SwiftUI

struct MapClusterBadge: View {

    let count: Int

    static func diameter(for count: Int) -> CGFloat {
        min(56, 28 + 5 * log2(Double(max(3, count)) / 3)).rounded()
    }

    var body: some View {

        let diameter = Self.diameter(for: count)
        Text(String(count))
            .font(.system(size: diameter * 0.21 + 8, weight: .bold, design: .rounded))
            .monospacedDigit()
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .foregroundStyle(.black)
            .padding(.horizontal, 4)
            .frame(width: diameter, height: diameter)
            .background(Color(.imageCircle), in: Circle())
            .overlay(Circle().strokeBorder(.black.opacity(0.55), lineWidth: 1))
            .overlay(Circle().inset(by: -1).stroke(.white, lineWidth: 2))
            .frame(minWidth: 44, minHeight: 44)
            .contentShape(Circle())
    }
}
