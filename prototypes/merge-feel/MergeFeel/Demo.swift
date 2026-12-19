#if targetEnvironment(simulator)
import Foundation

/// Simulator-only autoplay, started with the launch argument -demo, for recording and review.
enum Demo {
    static let on = ProcessInfo.processInfo.arguments.contains("-demo")

    static func play(_ session: Session) async {
        let game = session.game, scene = session.scene
        func wait(_ s: Double) async { try? await Task.sleep(for: .seconds(s)) }
        game.reset()
        await wait(1)
        for _ in 0..<8 {
            for i in game.cells.indices { if case .producer? = game.piece(at: i)?.kind { scene.demoTap(i); await wait(0.16) } }
        }
        await wait(0.8)
        game.callLadybug()
        await wait(2.6)
        scene.demoLucky()
        await wait(2)
        game.setUpRun()
        scene.rebuild()
        await wait(1)
        while let a = game.cells.indices.first(where: { i in game.cells.indices.contains { game.canMerge(i, $0) } }),
              let b = game.cells.indices.first(where: { game.canMerge(a, $0) }) {
            scene.demoMerge(a, b)
            await wait(0.5)
        }
        await wait(0.8)
        game.grantArmchair()
        scene.rebuild()
        await wait(0.6)
        if let slot = game.wishes.firstIndex(where: { $0.kind == .item(.sewing, 7) }) {
            scene.deliver(game.wishes[slot], toX: 65 + 130 * CGFloat(slot))
        }
    }
}
#endif
