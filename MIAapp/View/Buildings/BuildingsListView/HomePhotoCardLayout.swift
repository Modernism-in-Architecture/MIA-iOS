import SwiftUI

struct HomePhotoCardLayout: Layout {

    let inset: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {

        let width = proposal.replacingUnspecifiedDimensions().width
        let glass = subviews[0].sizeThatFits(glassProposal(width: width))
        let symbolHeight = subviews.count > 1 ? subviews[1].sizeThatFits(.unspecified).height : 0
        return CGSize(width: width, height: height(width: width, glassHeight: glass.height, symbolHeight: symbolHeight))
    }

    func height(width: CGFloat, glassHeight: CGFloat, symbolHeight: CGFloat) -> CGFloat {

        let photoStrip = max(width / 4, symbolHeight + 8)
        return max(width / 1.05, glassHeight + inset + photoStrip)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {

        subviews[0].place(
            at: CGPoint(x: bounds.minX + inset, y: bounds.maxY - inset),
            anchor: .bottomLeading,
            proposal: glassProposal(width: bounds.width)
        )
        if subviews.count > 1 {
            subviews[1].place(
                at: CGPoint(x: bounds.maxX, y: bounds.minY),
                anchor: .topTrailing,
                proposal: .unspecified
            )
        }
    }

    private func glassProposal(width: CGFloat) -> ProposedViewSize {
        ProposedViewSize(width: max(0, width - 2 * inset), height: nil)
    }
}
