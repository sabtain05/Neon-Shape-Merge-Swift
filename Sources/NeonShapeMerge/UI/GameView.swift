import SwiftUI

public struct GameView: View {
    @StateObject private var controller = GameController()
    @State private var showNameModal = false
    @State private var nameModalIsEdit = false
    @State private var nameInput = ""

    public init() {}

    public var body: some View {
        ZStack {
            GameConstants.bgColor
                .ignoresSafeArea()

            VStack(spacing: 0) {
                TopHudBar(
                    score: controller.engine.score,
                    highScore: controller.engine.activeHighScore,
                    rival: controller.network.computeNextRival(
                        isDaily: controller.engine.isDailyMode,
                        currentScore: controller.engine.score
                    ),
                    isDailyMode: controller.engine.isDailyMode,
                    isMuted: controller.audio.isMuted,
                    holdLevel: controller.engine.holdLevel,
                    nextLevel: controller.engine.nextLevel,
                    elapsedTime: controller.engine.elapsedTime,
                    onToggleMode: { controller.switchMode() },
                    onToggleMute: { controller.audio.toggleMute() },
                    onRestart: { controller.restart() },
                    onOpenName: {
                        nameInput = controller.network.username
                        nameModalIsEdit = true
                        showNameModal = true
                    },
                    onHoldSwap: { controller.engine.doHoldSwap() }
                )

                GeometryReader { geo in
                    ZStack {
                        TimelineView(.animation) { timeline in
                            GameCanvasView(engine: controller.engine)
                                .onChange(of: timeline.date) { date in
                                    controller.stepFrame(at: date)
                                }
                        }
                        .contentShape(Rectangle())
                        .gesture(
                            DragGesture(minimumDistance: 0)
                                .onChanged { value in
                                    guard controller.engine.phase == .playing, !showNameModal else { return }
                                    controller.engine.setAimX(toBoxX(value.location.x, in: geo.size))
                                }
                                .onEnded { value in
                                    guard controller.engine.phase == .playing, !showNameModal else { return }
                                    controller.engine.setAimX(toBoxX(value.location.x, in: geo.size))
                                    controller.engine.dropCurrentOrb()
                                }
                        )

                        if controller.engine.phase == .title {
                            titleOverlay
                        } else if controller.engine.phase == .gameOver {
                            gameOverOverlay
                        }
                    }
                }
                .padding(.horizontal, 10)

                EvolutionRingBar(
                    maxTierReached: controller.engine.maxTierReached,
                    elapsedTime: controller.engine.elapsedTime
                )

                NetworkPanelView(
                    isDailyMode: controller.engine.isDailyMode,
                    totalPlayers: controller.network.totalPlayers,
                    playerId: controller.network.playerId,
                    board: controller.engine.isDailyMode
                        ? controller.network.dailyBoard
                        : controller.network.classicBoard,
                    ticker: controller.network.ticker
                )
            }

            if showNameModal {
                NameModalView(
                    text: $nameInput,
                    isEdit: nameModalIsEdit,
                    onSave: { entered in
                        showNameModal = false
                        Task { await controller.network.registerProfile(entered) }
                    },
                    onSecondary: {
                        showNameModal = false
                        if !nameModalIsEdit {
                            Task { await controller.network.registerProfile("") }
                        }
                    }
                )
            }
        }
        .task {
            let hasName = await controller.bootstrap()
            if !hasName {
                nameInput = ""
                nameModalIsEdit = false
                showNameModal = true
            }
        }
    }

    private var titleOverlay: some View {
        ZStack {
            Color.black.opacity(0.78)
            VStack(spacing: 16) {
                Text("NEON SHAPE-MERGE")
                    .font(.system(size: 28, weight: .black, design: .rounded))
                    .foregroundColor(GameConstants.neonCyan)
                    .shadow(color: GameConstants.neonCyan, radius: 14)
                Text("DRAG TO AIM  •  RELEASE TO DROP")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.white.opacity(0.72))
                    .tracking(1.0)
                Text("TAP TO START")
                    .font(.system(size: 18, weight: .heavy))
                    .foregroundColor(.white)
                    .padding(.top, 6)
            }
            .multilineTextAlignment(.center)
        }
        .onTapGesture {
            controller.engine.reset()
        }
    }

    private var gameOverOverlay: some View {
        ZStack {
            Color.black.opacity(0.80)
            VStack(spacing: 12) {
                Text("GAME OVER")
                    .font(.system(size: 34, weight: .black, design: .rounded))
                    .foregroundColor(GameConstants.dangerRed)
                Text(controller.engine.isDailyMode ? "DAILY FINAL SCORE" : "FINAL SCORE")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(.white.opacity(0.7))
                Text("\(controller.engine.score)")
                    .font(.system(size: 34, weight: .black, design: .rounded))
                    .foregroundColor(GameConstants.neonCyan)
                Text("TAP TO RESTART")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
                    .padding(.top, 8)
            }
        }
        .onTapGesture {
            controller.restart()
        }
    }

    private func toBoxX(_ localX: CGFloat, in size: CGSize) -> Double {
        let scale = min(size.width / GameConstants.boxWidth, size.height / GameConstants.boxHeight)
        let offsetX = (size.width - GameConstants.boxWidth * scale) * 0.5
        return (Double(localX) - Double(offsetX)) / max(Double(scale), 0.001)
    }
}

@MainActor
final class GameController: ObservableObject {
    let storage = StorageService()
    let audio: AudioHapticService
    let network: NetworkService
    let engine: PhysicsEngine
    private var lastFrameDate: Date?

    init() {
        let store = storage
        let audioService = AudioHapticService(storage: store)
        let netService = NetworkService(storage: store)
        self.audio = audioService
        self.network = netService
        self.engine = PhysicsEngine()

        self.engine.callbacks = EngineCallbacks(
            onDrop: { [weak audioService] lvl in audioService?.playDrop(level: lvl) },
            onSwap: { [weak audioService] in audioService?.playSwap() },
            onCollision: { [weak audioService] spd, lvl in audioService?.playCollision(speed: spd, level: lvl) },
            onMerge: { [weak audioService] lvl, combo in audioService?.playMerge(level: lvl, combo: combo) },
            onSupernova: { [weak audioService] in audioService?.playSupernova() },
            onGameOver: { [weak self] in
                self?.audio.playGameOver()
                if let daily = self?.engine.isDailyMode {
                    self?.storage.remove(forKey: self?.boardKey(daily: daily) ?? "")
                }
            },
            onHighScore: { [weak self] isDaily, score in
                self?.saveScores()
                Task { await self?.network.submitScore(isDaily: isDaily, score: score) }
            },
            onHighTierMerge: { [weak netService] tier in
                Task { await netService?.pushMergeTicker(tier: tier) }
            },
            onBoardChanged: { [weak self] in
                self?.saveBoardState()
            }
        )
    }

    func bootstrap() async -> Bool {
        loadScores()
        loadBoardState()
        let hasName = await network.initProfile()
        network.startPolling()
        return hasName
    }

    func stepFrame(at date: Date) {
        defer { lastFrameDate = date }
        guard let prev = lastFrameDate else { return }
        let dt = date.timeIntervalSince(prev)
        engine.update(dt: dt)
        objectWillChange.send()
    }

    func restart() {
        storage.remove(forKey: boardKey(daily: engine.isDailyMode))
        engine.reset()
        objectWillChange.send()
    }

    func switchMode() {
        if engine.phase == .playing { saveBoardState() }
        engine.isDailyMode.toggle()
        engine.activeDaySeed = utcDateSeed()
        loadScores()
        engine.particles.removeAll()
        engine.shockwaves.removeAll()
        engine.floatingTexts.removeAll()
        if let saved = storage.string(forKey: boardKey(daily: engine.isDailyMode)),
           engine.deserializeBoard(saved) {
            objectWillChange.send()
        } else {
            engine.reset()
            objectWillChange.send()
        }
    }

    private func boardKey(daily: Bool) -> String {
        daily ? "neon_board_daily" : "neon_board_classic"
    }

    private func loadScores() {
        engine.highScoreClassic = storage.int(forKey: "neon_high_classic")
        engine.highScoreDaily = storage.int(forKey: "neon_high_daily_\(utcDateSeed())")
    }

    private func saveScores() {
        storage.set(engine.highScoreClassic, forKey: "neon_high_classic")
        storage.set(engine.highScoreDaily, forKey: "neon_high_daily_\(engine.activeDaySeed)")
    }

    private func saveBoardState() {
        guard engine.phase == .playing else { return }
        storage.set(engine.serializeBoard(), forKey: boardKey(daily: engine.isDailyMode))
    }

    private func loadBoardState() {
        if let saved = storage.string(forKey: boardKey(daily: engine.isDailyMode)),
           engine.deserializeBoard(saved) {
            return
        }
        engine.phase = .title
    }
}
