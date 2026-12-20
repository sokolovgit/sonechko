import HearthCore
import SonechkoArt
import SonechkoContent

extension Family {
    /// Who stands at which window of the closed house. Everybody is seen once at most, and only those who live there.
    /// The cat likes a sill of its own, and a baby always has somebody with it.
    public func windows(_ plan: FrontPlan, _ residents: [PersonID], using random: inout some RandomNumberGenerator) -> [[PersonID]] {
        let babies = residents.filter { $0 != .cat && self[$0].look.build == .baby }
        let grown = residents.filter { $0 != .cat && !babies.contains($0) }.shuffled(using: &random)
        var seats = [[PersonID]](repeating: [], count: plan.windows.count), free = plan.windows.indices.shuffled(using: &random)
        func isWide(_ i: Int) -> Bool { plan.windows[i].glass.width > 110 }

        let hasCat = residents.contains(.cat), ownSill = hasCat && free.count > 1 && (free.count > grown.count || Bool.random(using: &random))
        if ownSill { seats[free.removeLast()].append(.cat) }
        for who in grown { seats[free.first { seats[$0].isEmpty } ?? free.filter(isWide).min { seats[$0].count < seats[$1].count }!].append(who) }
        for who in babies + (hasCat && !ownSill ? [.cat] : []) {
            let company = seats.indices.filter { isWide($0) && !seats[$0].isEmpty && seats[$0] != [.cat] }
            seats[company.min { seats[$0].count < seats[$1].count } ?? seats.indices.first(where: isWide)!].append(who)
        }
        return seats
    }
}
