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
    @Published private(set) var treatsThrown = 0
    @Published private(set) var selectedAnimals = AnimalType.defaultSelection
    @Published private(set) var currentLevel: Int?
    @Published private(set) var speedMultiplier = 1.0
    @Published private(set) var happyZooStars = 0
    @Published private(set) var stickerProgress = 0
    @Published private(set) var isLevelComplete = false
    @Published private(set) var highestUnlockedLevel: Int
    @Published private(set) var levelStarRatings: [Int]
    @Published private(set) var encouragement = "Pick your zoo friends!"
    @Published private(set) var gameState: GameState = .menu
    @Published var lastBannerMessage: String?
    @Published private(set) var scoreMultiplier = 1
    @Published private(set) var zooStars: Int
    @Published private(set) var ownedHats: Set<ZookeeperHat>
    @Published private(set) var equippedHat: ZookeeperHat
    @Published private(set) var animalFeedCounts: [AnimalType: Int]
    @Published private(set) var fedAnimalTypes: [AnimalType] = []
    @Published private(set) var starsEarnedThisRun = 0
    @Published private(set) var feverProgress = 0.0
    @Published private(set) var isFeverActive = false
    @Published private(set) var currentSeason: Season = .spring

    let scene = GameScene()
    private let store: ScoreStore
    private var didRecordRun = false
    private var audioEngine: AVAudioEngine?
    private var chimePlayer: AVAudioPlayerNode?
    private var chimeBuffer: AVAudioPCMBuffer?
    private var audioReady = false

    init() {
        let progressStore = ScoreStore()
        store = progressStore
        highScore = progressStore.highScore
        zooStars = progressStore.zooStars
        ownedHats = progressStore.ownedHats
        equippedHat = progressStore.equippedHat
        highestUnlockedLevel = progressStore.highestUnlockedLevel
        levelStarRatings = progressStore.levelStarRatings
        animalFeedCounts = Dictionary(uniqueKeysWithValues: AnimalType.allCases.map { ($0, progressStore.animalFeedCount($0)) })
        scene.onEvent = { [weak self] event in
            Task { @MainActor [weak self] in
                self?.handle(event)
            }
        }
        scene.setHat(equippedHat)
        NodeFactory.prewarmFoodImages()
        prepareAudio()
    }

    func start() {
        beginRun(level: nil)
    }

    func start(level number: Int) {
        guard ZooLevel.level(number) != nil else {
            showBanner("That level is not available yet.")
            return
        }
        beginRun(level: number)
    }

    func restart() {
        if let currentLevel {
            start(level: currentLevel)
        } else {
            start()
        }
    }

    private func beginRun(level number: Int?) {
        guard !selectedAnimals.isEmpty else { return }
        currentLevel = number
        score = 0
        combo = 0
        lives = 3
        animalsFed = 0
        treatsThrown = 0
        happyZooStars = 0
        stickerProgress = 0
        isLevelComplete = false
        starsEarnedThisRun = 0
        fedAnimalTypes = []
        feverProgress = 0
        isFeverActive = false
        let startingSeason = number.flatMap(ZooLevel.level)?.season ?? .spring
        currentSeason = startingSeason
        didRecordRun = false
        encouragement = "Let's feed some friends!"
        lastBannerMessage = nil
        gameState = .playing
        scene.startRun(
            animals: AnimalType.allCases.filter { selectedAnimals.contains($0) },
            speedMultiplier: speedMultiplier,
            hat: equippedHat,
            season: startingSeason,
            cyclesSeasons: number == nil
        )
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    func toggleAnimal(_ animal: AnimalType) {
        guard gameState == .menu else { return }
        if selectedAnimals.contains(animal) {
            guard selectedAnimals.count > 1 else {
                showBanner("Choose at least one zoo friend!")
                return
            }
            selectedAnimals.remove(animal)
        } else {
            guard selectedAnimals.count < 4 else {
                showBanner("You can choose up to 4 friends!")
                return
            }
            selectedAnimals.insert(animal)
        }
        playChime()
        UIImpactFeedbackGenerator(style: .soft).impactOccurred()
    }

    func cycleSpeed() {
        let speeds = [1.0, 2.0, 3.0, 4.0]
        let next = (speeds.firstIndex(of: speedMultiplier).map { $0 + 1 } ?? 0) % speeds.count
        speedMultiplier = speeds[next]
        scene.setSpeedMultiplier(speedMultiplier)
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    func returnToSelection() {
        scene.stopRun()
        recordRun()
        currentLevel = nil
        gameState = .menu
    }

    func selectHat(_ hat: ZookeeperHat) {
        if ownedHats.contains(hat) {
            store.equipHat(hat)
            equippedHat = hat
        } else if store.purchaseHat(hat) {
            zooStars = store.zooStars
            ownedHats = store.ownedHats
            equippedHat = hat
            showBanner("\(hat.title) unlocked!")
        } else {
            showBanner("Earn \(hat.cost - zooStars) more Zoo Stars to unlock it!")
            return
        }
        scene.setHat(hat)
        playChime()
        UIImpactFeedbackGenerator(style: .soft).impactOccurred()
    }

    func stickerStars(for animal: AnimalType) -> Int {
        min(3, animalFeedCounts[animal, default: 0] / 5)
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
        treatsThrown += 1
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
        case "5": throwFood(.carrot)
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
            fedAnimalTypes.append(animal)
            store.recordFeed(for: animal)
            animalFeedCounts[animal, default: 0] += 1
            let starReward = isFeverActive ? 2 : 1
            starsEarnedThisRun += starReward
            store.awardStars(starReward)
            zooStars = store.zooStars
            happyZooStars = zooStars
            stickerProgress += 1
            if stickerProgress == 5 {
                stickerProgress = 0
            }
            encouragement = animalsFed.isMultiple(of: 10) ? "SUPER FEEDER!" : animalsFed.isMultiple(of: 3) ? "GREAT JOB!" : "YUM!"
            showBanner("\(encouragement) \(animal.title) is happy! +\(starReward) ⭐")
            if let currentLevel,
               let level = ZooLevel.level(currentLevel),
               animalsFed >= level.feedingGoal {
                isLevelComplete = true
                recordLevelProgress()
                gameState = .gameOver(reason: "\(level.title) complete! You fed \(level.feedingGoal) zoo friends.")
                scene.stopRun()
                recordRun()
            }
            if !isFeverActive {
                feverProgress = min(1, feverProgress + 0.2)
                if feverProgress >= 1 {
                    feverProgress = 0
                    isFeverActive = true
                    scene.startRainbowFever()
                    showBanner("🌈 SUPER FEEDER FRENZY! 🌈")
                }
            }
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            playChime()
        case .damage(_):
            lives = max(0, lives - 1)
            combo = 0
            encouragement = "No worries - try the next treat!"
            showBanner(encouragement)
            UIImpactFeedbackGenerator(style: .soft).impactOccurred()
            if lives == 0 {
                if case .gameOver = gameState { return }
                recordLevelProgress()
                gameState = .gameOver(reason: "Your zoo friends are cheering for you!")
                scene.stopRun()
                recordRun()
            }
        case .encouragement(let message):
            encouragement = message
            showBanner(message)
        case .seasonChanged(let season):
            currentSeason = season
            showBanner(season.welcomeMessage)
        case .feverEnded:
            isFeverActive = false
            feverProgress = 0
            showBanner("Rainbow Fever complete! Keep feeding!")
        }
    }

    private func recordRun() {
        guard !didRecordRun else { return }
        didRecordRun = true
        store.record(score: score, animalsFed: animalsFed)
        highScore = store.highScore
    }

    private func recordLevelProgress() {
        guard let currentLevel,
              let level = ZooLevel.level(currentLevel) else { return }
        let earnedStars: Int
        if animalsFed >= level.feedingGoal {
            earnedStars = 3
        } else if animalsFed >= (level.feedingGoal * 7 + 9) / 10 {
            earnedStars = 2
        } else if animalsFed >= (level.feedingGoal * 4 + 9) / 10 {
            earnedStars = 1
        } else {
            earnedStars = 0
        }
        store.recordLevelProgress(level: currentLevel, earnedStars: earnedStars, isComplete: isLevelComplete)
        highestUnlockedLevel = store.highestUnlockedLevel
        levelStarRatings = store.levelStarRatings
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
        audioReady = false
        audioEngine = nil
        chimePlayer = nil
        chimeBuffer = nil
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.ambient, mode: .default, options: [.mixWithOthers])
            try session.setActive(true)

            let engine = AVAudioEngine()
            let player = AVAudioPlayerNode()
            engine.attach(player)
            engine.connect(player, to: engine.mainMixerNode, format: nil)

            engine.prepare()
            try engine.start()
            let format = player.outputFormat(forBus: 0)
            guard format.sampleRate > 0,
                  format.channelCount > 0,
                  let buffer = Self.makeChimeBuffer(format: format) else {
                NSLog("ZooFeedRun audio engine could not create a chime for the player output format")
                return
            }

            audioEngine = engine
            chimePlayer = player
            chimeBuffer = buffer
            audioReady = true
        } catch {
            audioReady = false
            audioEngine = nil
            chimePlayer = nil
            chimeBuffer = nil
            NSLog("ZooFeedRun audio engine could not start: %@", error.localizedDescription)
        }
    }

    private func playChime() {
        guard audioReady,
              let engine = audioEngine,
              let player = chimePlayer,
              let buffer = chimeBuffer,
              player.engine != nil else { return }

        if !engine.isRunning {
            do {
                try engine.start()
            } catch {
                NSLog("ZooFeedRun audio engine could not restart: %@", error.localizedDescription)
                return
            }
        }

        let outputFormat = player.outputFormat(forBus: 0)
        guard engine.isRunning,
              buffer.frameLength > 0,
              buffer.format.isEqual(outputFormat) else { return }
        player.scheduleBuffer(buffer)
        player.play()
    }

    private static func makeChimeBuffer(format: AVAudioFormat) -> AVAudioPCMBuffer? {
        let frameCount = AVAudioFrameCount(format.sampleRate * 0.2)
        guard frameCount > 0,
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount),
              let channels = buffer.floatChannelData else { return nil }
        buffer.frameLength = frameCount
        for channelIndex in 0..<Int(format.channelCount) {
            let channel = channels[channelIndex]
            for frame in 0..<Int(frameCount) {
                let time = Double(frame) / format.sampleRate
                let envelope = exp(-time * 5)
                let frequency = time < 0.1 ? 880.0 : 1174.66
                channel[frame] = Float(sin(2 * .pi * frequency * time) * envelope * 0.18)
            }
        }
        return buffer
    }
}
