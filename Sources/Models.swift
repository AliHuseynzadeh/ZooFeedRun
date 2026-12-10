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

    var title: String { rawValue.capitalized }
    var symbol: String {
        switch self {
        case .meat: "M"
        case .banana: "B"
        case .apple: "A"
        case .leaves: "L"
        }
    }
}

enum AnimalType: String, CaseIterable, Equatable, Hashable, Sendable {
    case lion
    case monkey
    case elephant
    case giraffe

    var title: String { rawValue.capitalized }
    var food: FoodType {
        switch self {
        case .lion: .meat
        case .monkey: .banana
        case .elephant: .apple
        case .giraffe: .leaves
        }
    }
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
