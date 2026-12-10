@preconcurrency import AVFoundation
import Combine
import SwiftUI
import UIKit

@MainActor
final class GameViewModel: ObservableObject {
    @Published private(set) var score = 0
    @Published private(set) var highScore: Int
    @Published private(set) var combo = 0
    @Published private(set) var lives = 3
    @Published private(set) var animalsFed = 0
    @Published private(set) var gameState: GameState = .menu
    @Published var lastBannerMessage: String?
    @Published var damageFlashOpacity = 0.0
    @Published private(set) var scoreMultiplier = 1

    let scene = GameScene()
    private let store = ScoreStore()
    private var audioEngine: AVAudioEngine?
    private var chimePlayer: AVAudioPlayerNode?
    private var chimeFormat: AVAudioFormat?
    private var audioReady = false

    init() {
        highScore = store.highScore
        scene.onEvent = { [weak self] event in
            Task { @MainActor [weak self] in
                self?.handle(event)
            }
        }
        prepareAudio()
    }

    func start() {
        score = 0
        combo = 0
        lives = 3
        animalsFed = 0
        lastBannerMessage = nil
        damageFlashOpacity = 0
        gameState = .playing
        scene.startRun()
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    func pause() {
        guard gameState == .playing else { return }
        gameState = .paused
        scene.stopRun()
    }

    func resume() {
        guard gameState == .paused else { return }
        gameState = .playing
        scene.resumeRun()
    }

    func moveLane(_ direction: Int) {
        guard gameState == .playing else { return }
        scene.moveLane(direction)
    }

    func throwFood(_ food: FoodType) {
        guard gameState == .playing else { return }
        scene.throwFood(food)
        UIImpactFeedbackGenerator(style: .soft).impactOccurred()
    }

    func handleKey(_ key: String) {
        switch key {
        case "left": moveLane(-1)
        case "right": moveLane(1)
        case "1": throwFood(.meat)
        case "2": throwFood(.banana)
        case "3": throwFood(.apple)
        case "4": throwFood(.leaves)
        default: break
        }
    }

    private func handle(_ event: FeedEvent) {
        guard gameState == .playing else { return }
        switch event {
        case .progress(let currentScore, let multiplier):
            scoreMultiplier = multiplier
            score = max(score, currentScore)
        case .correctFeed(let animal):
            animalsFed += 1
            combo = min(5, combo + 1)
            score += 100 + max(0, combo - 1) * 25
            showBanner("\(animal.title) fed! +\(100 + max(0, combo - 1) * 25)")
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            playChime()
        case .damage(let reason):
            lives -= 1
            combo = 0
            showBanner(reason)
            UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
            withAnimation(.easeIn(duration: 0.08)) {
                damageFlashOpacity = 0.82
            }
            Task { @MainActor [weak self] in
                try? await Task.sleep(nanoseconds: 100_000_000)
                withAnimation(.easeOut(duration: 0.55)) {
                    self?.damageFlashOpacity = 0
                }
            }
            if lives <= 0 {
                scene.stopRun()
                gameState = .gameOver(reason: reason)
                store.record(score: score, animalsFed: animalsFed)
                highScore = store.highScore
            }
        }
    }

    private func showBanner(_ message: String) {
        lastBannerMessage = message
        Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 1_600_000_000)
            guard self?.lastBannerMessage == message else { return }
            self?.lastBannerMessage = nil
        }
    }

    private func prepareAudio() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.ambient, mode: .default, options: [.mixWithOthers])
            try session.setActive(true)

            let engine = AVAudioEngine()
            let player = AVAudioPlayerNode()
            engine.attach(player)
            engine.connect(player, to: engine.mainMixerNode, format: nil)

            guard session.sampleRate > 0,
                  let format = AVAudioFormat(
                    standardFormatWithSampleRate: session.sampleRate,
                    channels: 1
                  ) else {
                NSLog("ZooFeedRun audio engine could not determine the device sample rate")
                return
            }

            engine.prepare()
            try engine.start()
            audioEngine = engine
            chimePlayer = player
            chimeFormat = format
            audioReady = true
        } catch {
            audioReady = false
            audioEngine = nil
            chimePlayer = nil
            chimeFormat = nil
            NSLog("ZooFeedRun audio engine could not start: %@", error.localizedDescription)
        }
    }

    private func playChime() {
        guard audioReady, let player = chimePlayer, let format = chimeFormat else { return }
        let frameCount = AVAudioFrameCount(format.sampleRate * 0.2)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount),
              let channel = buffer.floatChannelData?[0] else { return }
        buffer.frameLength = frameCount
        for frame in 0..<Int(frameCount) {
            let time = Double(frame) / format.sampleRate
            let envelope = exp(-time * 5)
            let frequency = time < 0.1 ? 880.0 : 1174.66
            channel[frame] = Float(sin(2 * .pi * frequency * time) * envelope * 0.18)
        }
        player.scheduleBuffer(buffer)
        player.play()
    }
}
