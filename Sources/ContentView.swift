import SceneKit
import SwiftUI
import UIKit

struct ContentView: View {
    @ObservedObject var game: GameViewModel
    @State private var logoBounced = false
    @State private var showCollection = false

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                SceneHost(scene: game.scene)
                    .ignoresSafeArea()
                    .gesture(
                        DragGesture(minimumDistance: 24)
                            .onEnded { value in
                                let distance = value.translation.width
                                guard abs(distance) > 30 else { return }
                                game.moveLane(distance < 0 ? -1 : 1)
                            }
                    )

                if game.gameState == .menu {
                    menuOverlay
                } else if game.gameState == .paused {
                    overlayCard(title: "SAFARI PAUSED", subtitle: "Take a breather, ranger.", reason: nil, button: "RESUME SAFARI", action: game.resume)
                } else if case .gameOver(let reason) = game.gameState {
                    postcardOverlay(reason: reason)
                } else if game.gameState == .playing {
                    gameplayHUD(bottomInset: geometry.safeAreaInsets.bottom)
                }

                KeyboardCapture { key in game.handleKey(key) }
                    .frame(width: 1, height: 1)
                    .opacity(0.01)
                    .allowsHitTesting(false)
            }
            .background(Color(red: 0.16, green: 0.26, blue: 0.2))
        }
        .statusBarHidden()
        .sheet(isPresented: $showCollection) {
            collectionSheet
        }
    }

    private var menuOverlay: some View {
        VStack(spacing: 12) {
            Spacer(minLength: 4)
            VStack(spacing: 4) {
                Text("🦁  ZOO FEED RUN  🦒")
                    .font(.system(size: 27, weight: .black, design: .rounded))
                    .shadow(color: .black.opacity(0.22), radius: 5, y: 4)
                Text("Choose your zoo friends!")
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.9))
            }
            .scaleEffect(logoBounced ? 1.025 : 1)
            .animation(.easeInOut(duration: 0.85).repeatForever(autoreverses: true), value: logoBounced)

            HStack {
                statPill("Selected: \(game.selectedAnimals.count) / 4", icon: "pawprint.fill", tint: Color(red: 0.52, green: 1, blue: 0.66))
                Spacer()
                Button { showCollection = true } label: {
                    statPill("ZOOSTARS \(game.zooStars)", icon: "star.circle.fill", tint: .yellow)
                }
                .buttonStyle(BouncyButtonStyle())
                statPill("BEST \(game.highScore)", icon: "trophy.fill", tint: .yellow)
            }
            .padding(.horizontal, 4)

            Button { showCollection = true } label: {
                HStack(spacing: 8) {
                    Text(game.equippedHat.emoji).font(.system(size: 20))
                    Text("HATS & STICKER BOOK").font(.system(size: 11, weight: .black, design: .rounded))
                    Image(systemName: "book.closed.fill")
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 17)
                .padding(.vertical, 9)
                .background(.black.opacity(0.34), in: Capsule())
                .overlay(Capsule().stroke(.white.opacity(0.55), lineWidth: 1.5))
            }
            .buttonStyle(BouncyButtonStyle())

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 9) {
                ForEach(AnimalType.allCases, id: \.self) { animal in
                    animalCard(animal)
                }
            }
            .padding(.horizontal, 4)

            if let message = game.lastBannerMessage {
                Text(message)
                    .font(.system(size: 12, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }

            Button(action: game.start) {
                HStack(spacing: 9) {
                    Text("PLAY!")
                    Image(systemName: "arrow.right")
                }
                .font(.system(size: 23, weight: .black, design: .rounded))
                .tracking(1)
                .foregroundStyle(Color(red: 0.28, green: 0.2, blue: 0.08))
                .frame(maxWidth: 280).padding(.vertical, 14)
                .background(LinearGradient(colors: [Color(red: 1, green: 0.91, blue: 0.34), Color(red: 1, green: 0.66, blue: 0.13)], startPoint: .top, endPoint: .bottom), in: Capsule())
                .overlay(Capsule().stroke(.white.opacity(0.8), lineWidth: 3))
                .shadow(color: .black.opacity(0.3), radius: 0, y: 6)
            }
            .buttonStyle(BouncyButtonStyle())
            Text("Swipe to change lanes · Tap a treat to feed!")
                .font(.system(size: 10, weight: .heavy, design: .rounded))
                .foregroundStyle(.white.opacity(0.84))
            Spacer(minLength: 8)
        }
        .padding(.horizontal, 18)
        .padding(.top, 12)
        .padding(.bottom, 8)
        .onAppear { logoBounced = true }
    }

    private func animalCard(_ animal: AnimalType) -> some View {
        let isSelected = game.selectedAnimals.contains(animal)
        let swatch = animal.colorComponents
        let tint = Color(red: swatch.red, green: swatch.green, blue: swatch.blue)
        return Button {
            withAnimation(.spring(response: 0.28, dampingFraction: 0.62)) {
                game.toggleAnimal(animal)
            }
        } label: {
            HStack(spacing: 8) {
                Text(animal.emoji).font(.system(size: 31))
                    .scaleEffect(isSelected ? 1.08 : 1)
                VStack(alignment: .leading, spacing: 2) {
                    Text(animal.title)
                        .font(.system(size: 14, weight: .black, design: .rounded))
                        .foregroundStyle(.white)
                    HStack(spacing: 3) {
                        Image(uiImage: NodeFactory.foodIconImage(animal.food))
                            .resizable().scaledToFit().frame(width: 20, height: 20)
                        Text(animal.food.title)
                            .font(.system(size: 9, weight: .heavy, design: .rounded))
                            .foregroundStyle(.white.opacity(0.9))
                    }
                }
                Spacer(minLength: 0)
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 21, weight: .black))
                    .foregroundStyle(isSelected ? Color(red: 0.45, green: 1, blue: 0.62) : .white.opacity(0.5))
            }
            .padding(.horizontal, 10)
            .frame(maxWidth: .infinity, minHeight: 66)
            .background(isSelected ? tint.opacity(0.72) : .black.opacity(0.33), in: RoundedRectangle(cornerRadius: 17))
            .overlay(RoundedRectangle(cornerRadius: 17).stroke(isSelected ? .white : tint.opacity(0.7), lineWidth: isSelected ? 3 : 1.5))
            .shadow(color: isSelected ? tint.opacity(0.5) : .clear, radius: 8)
        }
        .buttonStyle(BouncyButtonStyle())
        .accessibilityLabel("\(animal.title), favorite treat: \(animal.food.title), \(isSelected ? "selected" : "not selected")")
        .accessibilityHint("Select between one and four animals.")
    }

    private func gameplayHUD(bottomInset: CGFloat) -> some View {
        VStack(spacing: 0) {
            HStack(alignment: .top) {
                statPill("SCORE  \(game.score)", icon: "star.fill", tint: .yellow)
                Spacer()
                Button(action: game.cycleSpeed) {
                    Text("\(Int(game.speedMultiplier))x")
                        .font(.system(size: 13, weight: .black, design: .rounded))
                        .foregroundStyle(.white)
                        .frame(minWidth: 48, minHeight: 38)
                        .background(LinearGradient(colors: [Color(red: 0.57, green: 0.28, blue: 0.91), Color(red: 0.28, green: 0.42, blue: 0.94)], startPoint: .topLeading, endPoint: .bottomTrailing), in: Capsule())
                        .overlay(Capsule().stroke(.white.opacity(0.85), lineWidth: 2))
                        .shadow(color: .black.opacity(0.2), radius: 4, y: 3)
                }
                .buttonStyle(BouncyButtonStyle())
                .accessibilityLabel("Speed \(Int(game.speedMultiplier)) times. Tap to change speed.")
                HStack(spacing: 3) {
                    ForEach(0..<3, id: \.self) { index in
                        Image(systemName: index < game.lives ? "heart.fill" : "heart")
                            .foregroundStyle(index < game.lives ? Color(red: 1, green: 0.34, blue: 0.43) : Color.white.opacity(0.5))
                    }
                }.font(.system(size: 14, weight: .black))
                Button(action: game.pause) {
                    Image(systemName: "pause.fill").font(.headline).frame(width: 42, height: 42)
                        .background(.white.opacity(0.28), in: Circle())
                        .overlay(Circle().stroke(.white.opacity(0.75), lineWidth: 2))
                        .shadow(color: .black.opacity(0.18), radius: 4, y: 3)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 14).padding(.top, 10)

            HStack(spacing: 8) {
                statPill("FED  \(game.animalsFed)", icon: "pawprint.fill", tint: Color(red: 0.42, green: 0.92, blue: 0.59))
                statPill("TREATS  \(game.treatsThrown)", icon: "takeoutbag.and.cup.and.straw.fill", tint: Color(red: 1, green: 0.66, blue: 0.42))
            }
            .padding(.top, 5)

            HStack(spacing: 9) {
                Text("⭐ \(game.zooStars)  \(game.encouragement)")
                    .font(.system(size: 10, weight: .heavy, design: .rounded))
                    .foregroundStyle(Color(red: 1, green: 0.94, blue: 0.45))
                    .lineLimit(1)
                GeometryReader { proxy in
                    ZStack(alignment: .leading) {
                        Capsule().fill(.black.opacity(0.2))
                        Capsule()
                            .fill(LinearGradient(colors: [.pink, .orange, .yellow, .green, .cyan], startPoint: .leading, endPoint: .trailing))
                            .frame(width: proxy.size.width * CGFloat(game.stickerProgress) / 5)
                            .shadow(color: .yellow.opacity(game.stickerProgress > 2 ? 0.75 : 0), radius: 6)
                    }
                }
                .frame(height: 10)
            }
            .padding(.horizontal, 18).padding(.top, 8)
            .animation(.spring(response: 0.35), value: game.stickerProgress)

            HStack(spacing: 8) {
                Image(systemName: "rainbow")
                    .foregroundStyle(game.isFeverActive ? .yellow : .white)
                Text(game.isFeverActive ? "SUPER FEEDER FRENZY!" : "RAINBOW FEVER")
                    .font(.system(size: 9, weight: .black, design: .rounded))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                GeometryReader { proxy in
                    ZStack(alignment: .leading) {
                        Capsule().fill(.black.opacity(0.24))
                        Capsule()
                            .fill(LinearGradient(colors: [.pink, .orange, .yellow, .green, .cyan, .purple], startPoint: .leading, endPoint: .trailing))
                            .frame(width: proxy.size.width * CGFloat(game.isFeverActive ? 1 : game.feverProgress))
                            .shadow(color: .pink.opacity(game.isFeverActive ? 0.9 : 0.2), radius: 5)
                    }
                }
                .frame(height: 11)
            }
            .padding(.horizontal, 18)
            .padding(.top, 6)
            .animation(.spring(response: 0.4), value: game.feverProgress)
            .animation(.easeInOut, value: game.isFeverActive)

            Text(game.currentBiome.title.uppercased())
                .font(.system(size: 8, weight: .black, design: .rounded))
                .tracking(1.3)
                .foregroundStyle(.white.opacity(0.78))
                .padding(.top, 4)

            if let message = game.lastBannerMessage {
                Text(message).font(.caption.weight(.bold)).lineLimit(1)
                    .padding(.horizontal, 15).padding(.vertical, 9)
                    .background(.black.opacity(0.58), in: Capsule())
                    .overlay(Capsule().stroke(.white.opacity(0.65), lineWidth: 2))
                    .padding(.top, 12)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
            Spacer()
            HStack {
                laneButton("chevron.left", direction: -1)
                Spacer()
                laneButton("chevron.right", direction: 1)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 14)

            HStack(spacing: 5) {
                ForEach(FoodType.allCases, id: \.self) { food in
                    Button { game.throwFood(food) } label: {
                        VStack(spacing: 5) {
                            Image(uiImage: NodeFactory.foodIconImage(food))
                                .resizable().scaledToFit().frame(width: 38, height: 38)
                            Text(food.title.uppercased()).font(.system(size: 8, weight: .black, design: .rounded)).tracking(0.2).lineLimit(1).minimumScaleFactor(0.75)
                        }
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity).frame(height: 68)
                        .background(LinearGradient(colors: [foodColor(food).opacity(0.98), foodColor(food).opacity(0.72)], startPoint: .topLeading, endPoint: .bottomTrailing), in: RoundedRectangle(cornerRadius: 18))
                        .overlay(RoundedRectangle(cornerRadius: 18).stroke(.white.opacity(0.7), lineWidth: 2))
                        .shadow(color: .black.opacity(0.22), radius: 0, y: 4)
                    }
                    .buttonStyle(BouncyButtonStyle())
                    .accessibilityLabel("Throw \(food.title), key \(FoodType.allCases.firstIndex(of: food)! + 1)")
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, max(12, bottomInset + 4))
        }
        .foregroundStyle(.white)
        .animation(.spring(response: 0.35), value: game.lastBannerMessage)
    }

    private func laneButton(_ symbol: String, direction: Int) -> some View {
        Button { game.moveLane(direction) } label: {
            Image(systemName: symbol).font(.title2.weight(.black))
                .frame(width: 52, height: 52)
                .background(.black.opacity(0.38), in: Circle())
                .overlay(Circle().stroke(.white.opacity(0.4), lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(direction < 0 ? "Move left" : "Move right")
    }

    private func foodColor(_ food: FoodType) -> Color {
        switch food {
        case .meat: Color(red: 0.72, green: 0.20, blue: 0.20)
        case .banana: Color(red: 0.78, green: 0.57, blue: 0.10)
        case .apple: Color(red: 0.18, green: 0.53, blue: 0.28)
        case .leaves: Color(red: 0.08, green: 0.49, blue: 0.42)
        case .carrot: Color(red: 0.96, green: 0.39, blue: 0.10)
        }
    }

    private func overlayCard(title: String, subtitle: String, reason: String?, button: String, action: @escaping () -> Void) -> some View {
        ZStack {
            Color.black.opacity(0.42)
            VStack(spacing: 14) {
                Text(title).font(.system(size: 27, weight: .black, design: .rounded)).tracking(1)
                Text(subtitle).font(.subheadline).foregroundStyle(.white.opacity(0.8))
                if let reason {
                    Text(reason).font(.caption.weight(.semibold)).multilineTextAlignment(.center).foregroundStyle(Color(red: 1, green: 0.67, blue: 0.57))
                    Text(String(repeating: "⭐", count: min(3, max(1, game.score / 500 + 1))))
                        .font(.system(size: 29))
                        .shadow(color: .yellow.opacity(0.8), radius: 9)
                    Text("STARS EARNED").font(.system(size: 10, weight: .black, design: .rounded)).tracking(1.2).foregroundStyle(.white.opacity(0.75))
                    HStack(spacing: 24) {
                        stat("SCORE", "\(game.score)")
                        stat("BEST", "\(game.highScore)")
                        stat("FED", "\(game.animalsFed)")
                    }
                    .padding(.vertical, 10)
                    .padding(.horizontal, 18)
                    .background(.white.opacity(0.1), in: RoundedRectangle(cornerRadius: 18))
                }
                Button(action: action) {
                    Text(button).font(.system(size: 17, weight: .black, design: .rounded)).tracking(1)
                        .frame(maxWidth: .infinity).padding(.vertical, 15)
                        .foregroundStyle(Color(red: 0.16, green: 0.22, blue: 0.13))
                        .background(LinearGradient(colors: [Color(red: 1, green: 0.91, blue: 0.36), Color(red: 1, green: 0.67, blue: 0.13)], startPoint: .top, endPoint: .bottom), in: Capsule())
                        .overlay(Capsule().stroke(.white.opacity(0.8), lineWidth: 2))
                        .shadow(color: .black.opacity(0.26), radius: 0, y: 5)
                }
                .buttonStyle(BouncyButtonStyle())
                .padding(.top, 5)
                if game.gameState == .paused {
                    Button("CHOOSE ANIMALS") {
                        game.returnToSelection()
                    }
                    .font(.system(size: 12, weight: .black, design: .rounded))
                    .foregroundStyle(.white)
                    .padding(.top, 2)
                }
            }
            .padding(26).frame(maxWidth: 350)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 28))
            .overlay(RoundedRectangle(cornerRadius: 28).stroke(.white.opacity(0.55), lineWidth: 2))
            .shadow(color: .black.opacity(0.26), radius: 16, y: 10)
            .padding(24)
        }
    }

    private func postcardOverlay(reason: String) -> some View {
        ZStack {
            Color(red: 0.04, green: 0.17, blue: 0.2).opacity(0.72)
            VStack(spacing: 12) {
                Text("🦒  ZOO POSTCARD  🦁")
                    .font(.system(size: 22, weight: .black, design: .rounded))
                    .foregroundStyle(Color(red: 0.22, green: 0.3, blue: 0.44))
                    .multilineTextAlignment(.center)
                Text(reason)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Color(red: 0.31, green: 0.35, blue: 0.4))
                    .multilineTextAlignment(.center)
                HStack(spacing: 3) {
                    ForEach(Array(game.fedAnimalTypes.prefix(8).enumerated()), id: \.offset) { item in
                        Text(item.element.emoji).font(.system(size: 27))
                    }
                    if game.fedAnimalTypes.isEmpty {
                        Text("🦁 🐒 🦓")
                    }
                }
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(.white.opacity(0.64), in: RoundedRectangle(cornerRadius: 16))
                HStack(spacing: 22) {
                    postcardStat("FED", "\(game.animalsFed)")
                    postcardStat("RUN STARS", "+\(game.starsEarnedThisRun) ⭐")
                    postcardStat("TOTAL", "\(game.zooStars)")
                }
                VStack(spacing: 5) {
                    Text(nextHatProgress)
                        .font(.system(size: 10, weight: .heavy, design: .rounded))
                        .foregroundStyle(.indigo)
                    ProgressView(value: nextHatFraction)
                        .tint(.orange)
                }
                HStack(spacing: 10) {
                    Button(action: game.start) {
                        Text("PLAY AGAIN!")
                            .font(.system(size: 14, weight: .black, design: .rounded))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .foregroundStyle(.white)
                            .background(LinearGradient(colors: [.pink, .orange], startPoint: .topLeading, endPoint: .bottomTrailing), in: Capsule())
                    }
                    .buttonStyle(BouncyButtonStyle())
                    Button(action: game.returnToSelection) {
                        Text("CHANGE ANIMALS")
                            .font(.system(size: 11, weight: .black, design: .rounded))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .foregroundStyle(.indigo)
                            .background(.white, in: Capsule())
                    }
                    .buttonStyle(BouncyButtonStyle())
                }
            }
            .padding(22)
            .frame(maxWidth: 350)
            .background(LinearGradient(colors: [Color(red: 1, green: 0.96, blue: 0.75), Color(red: 0.78, green: 0.95, blue: 0.92)], startPoint: .topLeading, endPoint: .bottomTrailing), in: RoundedRectangle(cornerRadius: 28))
            .overlay(RoundedRectangle(cornerRadius: 28).stroke(.white, lineWidth: 5))
            .shadow(color: .black.opacity(0.35), radius: 18, y: 10)
            .padding(22)
        }
    }

    private var nextHatProgress: String {
        let nextHat = ZookeeperHat.allCases.first { !game.ownedHats.contains($0) }
        guard let nextHat else { return "All hats collected! Superstar!" }
        return "Next: \(nextHat.title) · \(game.zooStars)/\(nextHat.cost) ⭐"
    }

    private var nextHatFraction: Double {
        guard let nextHat = ZookeeperHat.allCases.first(where: { !game.ownedHats.contains($0) }) else { return 1 }
        return min(1, Double(game.zooStars) / Double(max(1, nextHat.cost)))
    }

    private var collectionSheet: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    HStack {
                        Image(systemName: "star.fill").foregroundStyle(.yellow)
                        Text("\(game.zooStars) Zoo Stars")
                            .font(.system(size: 22, weight: .black, design: .rounded))
                        Spacer()
                        Text(game.equippedHat.emoji).font(.largeTitle)
                    }
                    Text("Zookeeper hats")
                        .font(.headline.weight(.black))
                    ForEach(ZookeeperHat.allCases) { hat in
                        Button { game.selectHat(hat) } label: {
                            HStack(spacing: 12) {
                                Text(hat.emoji).font(.system(size: 32))
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(hat.title).font(.system(size: 15, weight: .black, design: .rounded))
                                    Text(game.ownedHats.contains(hat) ? (game.equippedHat == hat ? "Equipped" : "Tap to equip") : "\(hat.cost) Zoo Stars")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Image(systemName: game.equippedHat == hat ? "checkmark.circle.fill" : game.ownedHats.contains(hat) ? "circle" : "lock.fill")
                                    .foregroundStyle(game.equippedHat == hat ? .green : .orange)
                            }
                            .padding(13)
                            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18))
                        }
                        .buttonStyle(.plain)
                    }
                    Text("Zoo sticker book")
                        .font(.headline.weight(.black))
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                        ForEach(AnimalType.allCases, id: \.self) { animal in
                            VStack(spacing: 5) {
                                Text(animal.emoji)
                                    .font(.system(size: 35))
                                    .saturation(game.animalFeedCounts[animal, default: 0] > 0 ? 1 : 0)
                                Text(animal.title)
                                    .font(.system(size: 10, weight: .black, design: .rounded))
                                Text(String(repeating: "⭐", count: game.stickerStars(for: animal)))
                                    .font(.system(size: 9))
                                    .frame(height: 12)
                            }
                            .frame(maxWidth: .infinity, minHeight: 95)
                            .background(game.animalFeedCounts[animal, default: 0] > 0 ? Color.yellow.opacity(0.22) : Color.gray.opacity(0.1), in: RoundedRectangle(cornerRadius: 16))
                        }
                    }
                }
                .padding(20)
            }
            .background(LinearGradient(colors: [Color(red: 0.88, green: 0.96, blue: 1), Color(red: 1, green: 0.92, blue: 0.83)], startPoint: .top, endPoint: .bottom))
            .navigationTitle("Zoo Collection")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { showCollection = false }
                        .fontWeight(.bold)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func postcardStat(_ label: String, _ value: String) -> some View {
        VStack(spacing: 4) {
            Text(value).font(.system(size: 15, weight: .black, design: .rounded))
            Text(label).font(.system(size: 8, weight: .heavy, design: .rounded)).foregroundStyle(.secondary)
        }
    }

    private func stat(_ label: String, _ value: String) -> some View {
        VStack(spacing: 4) {
            Text(value).font(.system(size: 21, weight: .black, design: .rounded))
            Text(label).font(.system(size: 9, weight: .heavy, design: .rounded)).tracking(1).foregroundStyle(.white.opacity(0.72))
        }
    }

    private func statPill(_ title: String, icon: String, tint: Color) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon).foregroundStyle(tint)
            Text(title).foregroundStyle(.white)
        }
        .font(.system(size: 10, weight: .black, design: .rounded))
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(.black.opacity(0.4), in: Capsule())
        .overlay(Capsule().stroke(tint.opacity(0.9), lineWidth: 2))
        .shadow(color: .black.opacity(0.2), radius: 4, y: 3)
    }
}

private struct BouncyButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            .offset(y: configuration.isPressed ? 3 : 0)
            .animation(.spring(response: 0.22, dampingFraction: 0.55), value: configuration.isPressed)
    }
}

private struct SceneHost: UIViewRepresentable {
    let scene: GameScene

    func makeUIView(context: Context) -> SCNView {
        let view = SCNView()
        view.scene = scene
        view.delegate = scene
        view.isPlaying = true
        view.preferredFramesPerSecond = 60
        view.antialiasingMode = .multisampling4X
        view.rendersContinuously = true
        view.backgroundColor = UIColor(red: 0.22, green: 0.74, blue: 0.97, alpha: 1)
        view.isUserInteractionEnabled = true
        return view
    }

    func updateUIView(_ uiView: SCNView, context: Context) {
        if uiView.scene !== scene {
            uiView.scene = scene
            uiView.delegate = scene
        }
    }
}

private struct KeyboardCapture: UIViewRepresentable {
    let onKey: (String) -> Void

    func makeUIView(context: Context) -> KeyCaptureView {
        let view = KeyCaptureView()
        view.onKey = onKey
        DispatchQueue.main.async { view.becomeFirstResponder() }
        return view
    }

    func updateUIView(_ uiView: KeyCaptureView, context: Context) {
        uiView.onKey = onKey
    }

    final class KeyCaptureView: UIView {
        var onKey: ((String) -> Void)?
        override var canBecomeFirstResponder: Bool { true }

        override func pressesBegan(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
            guard let key = presses.first?.key else {
                super.pressesBegan(presses, with: event)
                return
            }
            switch key.keyCode {
            case .keyboardLeftArrow: onKey?("left")
            case .keyboardRightArrow: onKey?("right")
            default:
                let characters = key.charactersIgnoringModifiers
                if ["1", "2", "3", "4", "5"].contains(characters) {
                    onKey?(characters)
                } else {
                    super.pressesBegan(presses, with: event)
                }
            }
        }
    }
}
