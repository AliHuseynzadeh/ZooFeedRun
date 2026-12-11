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

enum Biome: Int, CaseIterable, Equatable, Sendable {
    case sunnySavanna
    case tropicalJungle
    case candyMeadow

    var title: String {
        switch self {
        case .sunnySavanna: "Sunny Savanna"
        case .tropicalJungle: "Tropical Jungle"
        case .candyMeadow: "Candy Meadow"
        }
    }

    var welcomeMessage: String { "WELCOME TO \(title.uppercased())!" }
}

struct ZooLevel: Identifiable, Equatable, Sendable {
    let number: Int
    let biome: Biome
    let feedingGoal: Int

    var id: Int { number }
    var title: String { "Level \(number)" }

    static let all: [ZooLevel] = (1...12).map { number in
        ZooLevel(
            number: number,
            biome: Biome.allCases[(number - 1) / 4],
            feedingGoal: number + 4
        )
    }

    static func level(_ number: Int) -> ZooLevel? {
        all.first { $0.number == number }
    }
}

enum ZookeeperHat: String, CaseIterable, Identifiable, Sendable {
    case safari
    case crown
    case chef
    case space

    var id: String { rawValue }
    var title: String {
        switch self {
        case .safari: "Safari Hat"
        case .crown: "Royal Gold Crown"
        case .chef: "Chef Toque"
        case .space: "Space Helmet"
        }
    }
    var cost: Int {
        switch self {
        case .safari: 0
        case .crown: 15
        case .chef: 30
        case .space: 50
        }
    }
    var emoji: String {
        switch self {
        case .safari: "🧢"
        case .crown: "👑"
        case .chef: "👨‍🍳"
        case .space: "🚀"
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
    case encouragement(String)
    case progress(score: Int, multiplier: Int)
    case biomeChanged(Biome)
    case feverEnded
}

struct ScoreStore {
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var highScore: Int { defaults.integer(forKey: "ZooFeedRun.highScore") }
    var totalAnimalsFed: Int { defaults.integer(forKey: "ZooFeedRun.totalAnimalsFed") }
    var zooStars: Int { defaults.integer(forKey: "ZooFeedRun.zooStars") }

    var ownedHats: Set<ZookeeperHat> {
        let saved = defaults.stringArray(forKey: "ZooFeedRun.ownedHats") ?? [ZookeeperHat.safari.rawValue]
        return Set(saved.compactMap(ZookeeperHat.init(rawValue:))).union([.safari])
    }

    var equippedHat: ZookeeperHat {
        ZookeeperHat(rawValue: defaults.string(forKey: "ZooFeedRun.equippedHat") ?? "") ?? .safari
    }

    func animalFeedCount(_ animal: AnimalType) -> Int {
        defaults.integer(forKey: "ZooFeedRun.sticker.\(animal.rawValue)")
    }

    func awardStars(_ amount: Int) {
        guard amount > 0 else { return }
        defaults.set(zooStars + amount, forKey: "ZooFeedRun.zooStars")
    }

    func purchaseHat(_ hat: ZookeeperHat) -> Bool {
        guard !ownedHats.contains(hat), zooStars >= hat.cost else { return false }
        defaults.set(zooStars - hat.cost, forKey: "ZooFeedRun.zooStars")
        defaults.set((ownedHats.union([hat])).map(\.rawValue).sorted(), forKey: "ZooFeedRun.ownedHats")
        equipHat(hat)
        return true
    }

    func equipHat(_ hat: ZookeeperHat) {
        guard ownedHats.contains(hat) else { return }
        defaults.set(hat.rawValue, forKey: "ZooFeedRun.equippedHat")
    }

    func recordFeed(for animal: AnimalType) {
        defaults.set(animalFeedCount(animal) + 1, forKey: "ZooFeedRun.sticker.\(animal.rawValue)")
    }

    func record(score: Int, animalsFed: Int) {
        if score > highScore {
            defaults.set(score, forKey: "ZooFeedRun.highScore")
        }
        defaults.set(totalAnimalsFed + animalsFed, forKey: "ZooFeedRun.totalAnimalsFed")
    }
}
