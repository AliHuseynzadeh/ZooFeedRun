import Foundation

enum Lane: Int, CaseIterable, Equatable, Sendable {
    case left = -1
    case center = 0
    case right = 1

    var position: Float { Float(rawValue) * 2.4 }

    func moved(by amount: Int) -> Lane {
        Lane(rawValue: min(1, max(-1, rawValue + amount))) ?? .center
    }
}

enum FoodType: String, CaseIterable, Equatable, Hashable, Sendable {
    case meat
    case banana
    case apple
    case leaves
    case carrot

    var title: String {
        switch self {
        case .leaves: "Greens"
        default: rawValue.capitalized
        }
    }

    var symbol: String {
        switch self {
        case .meat: "🥩"
        case .banana: "🍌"
        case .apple: "🍎"
        case .leaves: "🥦"
        case .carrot: "🥕"
        }
    }
}

enum AnimalType: String, CaseIterable, Equatable, Hashable, Sendable {
    case lion
    case monkey
    case giraffe
    case zebra
    case elephant
    case panda

    var title: String { rawValue.capitalized }
    var emoji: String {
        switch self {
        case .lion: "🦁"
        case .monkey: "🐒"
        case .giraffe: "🦒"
        case .zebra: "🦓"
        case .elephant: "🐘"
        case .panda: "🐼"
        }
    }

    var colorComponents: (red: Double, green: Double, blue: Double) {
        switch self {
        case .lion: (0.96, 0.53, 0.14)
        case .monkey: (0.54, 0.29, 0.16)
        case .giraffe: (0.96, 0.69, 0.13)
        case .zebra: (0.24, 0.67, 0.87)
        case .elephant: (0.50, 0.58, 0.72)
        case .panda: (0.30, 0.72, 0.48)
        }
    }

    var food: FoodType {
        switch self {
        case .lion: .meat
        case .monkey: .banana
        case .giraffe, .zebra: .leaves
        case .elephant: .apple
        case .panda: .carrot
        }
    }

    static let defaultSelection: Set<AnimalType> = [.lion, .monkey, .giraffe, .zebra]
}

enum GameState: Equatable, Sendable {
    case menu
    case playing
    case paused
    case gameOver(reason: String)
}

enum FeedEvent: Equatable, Sendable {
    case correctFeed(animal: AnimalType)
    case damage(reason: String)
    case encouragement(String)
    case progress(score: Int, multiplier: Int)
}

struct ScoreStore {
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var highScore: Int { defaults.integer(forKey: "ZooFeedRun.highScore") }
    var totalAnimalsFed: Int { defaults.integer(forKey: "ZooFeedRun.totalAnimalsFed") }

    func record(score: Int, animalsFed: Int) {
        if score > highScore {
            defaults.set(score, forKey: "ZooFeedRun.highScore")
        }
        defaults.set(totalAnimalsFed + animalsFed, forKey: "ZooFeedRun.totalAnimalsFed")
    }
}
