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
    case cow
    case sheep
    case cat
    case dog

    var title: String { rawValue.capitalized }
    var emoji: String {
        switch self {
        case .lion: "🦁"
        case .monkey: "🐒"
        case .giraffe: "🦒"
        case .zebra: "🦓"
        case .elephant: "🐘"
        case .panda: "🐼"
        case .cow: "🐄"
        case .sheep: "🐑"
        case .cat: "🐈"
        case .dog: "🐕"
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
        case .cow: (0.86, 0.78, 0.65)
        case .sheep: (0.85, 0.79, 0.67)
        case .cat: (0.93, 0.53, 0.26)
        case .dog: (0.82, 0.57, 0.30)
        }
    }

    var food: FoodType {
        switch self {
        case .lion: .meat
        case .monkey: .banana
        case .giraffe, .zebra, .cow, .sheep: .leaves
        case .elephant: .apple
        case .panda: .carrot
        case .cat, .dog: .meat
        }
    }

    static let defaultSelection: Set<AnimalType> = [.lion, .monkey, .giraffe, .zebra]
}

enum Season: Int, CaseIterable, Equatable, Sendable {
    case spring
    case summer
    case autumn
    case winter

    var title: String {
        switch self {
        case .spring: "Spring Meadow"
        case .summer: "Sunny Summer"
        case .autumn: "Golden Autumn"
        case .winter: "Snowy Winter"
        }
    }

    var badge: String {
        switch self {
        case .spring: "🌸 SPRING"
        case .summer: "☀️ SUMMER"
        case .autumn: "🍂 AUTUMN"
        case .winter: "❄️ WINTER"
        }
    }

    var welcomeMessage: String { badge }
}

struct ZooLevel: Identifiable, Equatable, Sendable {
    let number: Int
    let season: Season
    let feedingGoal: Int

    var id: Int { number }
    var title: String { "Level \(number)" }
    var animalRoster: [AnimalType] {
        let animals = AnimalType.allCases
        let start = (number - 1) * 3 % animals.count
        return (0..<4).map { animals[(start + $0) % animals.count] }
    }

    static let all: [ZooLevel] = (1...12).map { number in
        ZooLevel(
            number: number,
            season: Season.allCases[(number - 1) / 3],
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
        case .space: "Astronaut Helmet"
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
    case seasonChanged(Season)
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
        let saved = defaults.stringArray(forKey: "unlockedHats")
            ?? defaults.stringArray(forKey: "ZooFeedRun.ownedHats")
            ?? [ZookeeperHat.safari.rawValue]
        return Set(saved.compactMap(ZookeeperHat.init(rawValue:))).union([.safari])
    }

    var equippedHat: ZookeeperHat {
        let hat = ZookeeperHat(rawValue: defaults.string(forKey: "ZooFeedRun.equippedHat") ?? "") ?? .safari
        return ownedHats.contains(hat) ? hat : .safari
    }

    var highestUnlockedLevel: Int {
        max(1, defaults.integer(forKey: "ZooFeedRun.unlockedLevel"))
    }

    var levelStarRatings: [Int] {
        let saved = defaults.string(forKey: "ZooFeedRun.levelStars")?
            .split(separator: ",")
            .compactMap { Int($0) } ?? []
        return Array((saved + Array(repeating: 0, count: ZooLevel.all.count)).prefix(ZooLevel.all.count))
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
        defaults.set((ownedHats.union([hat])).map(\.rawValue).sorted(), forKey: "unlockedHats")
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

    func recordLevelProgress(level: Int, earnedStars: Int, isComplete: Bool) {
        guard (1...ZooLevel.all.count).contains(level) else { return }
        var ratings = levelStarRatings
        ratings[level - 1] = max(ratings[level - 1], min(3, max(0, earnedStars)))
        defaults.set(ratings.map { String($0) }.joined(separator: ","), forKey: "ZooFeedRun.levelStars")

        if isComplete || earnedStars > 0 {
            defaults.set(max(highestUnlockedLevel, level + 1), forKey: "ZooFeedRun.unlockedLevel")
        }
    }
}
