import SceneKit
import SwiftUI
import UIKit

struct ContentView: View {
    @ObservedObject var game: GameViewModel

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
                    overlayCard(title: "RUN OVER", subtitle: "The animals had other plans.", reason: reason, button: "RUN AGAIN", action: game.start)
                } else if game.gameState == .playing {
                    gameplayHUD(bottomInset: geometry.safeAreaInsets.bottom)
                }

                Rectangle()
                    .fill(Color.red.opacity(game.damageFlashOpacity))
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
                    .animation(.easeOut(duration: 0.4), value: game.damageFlashOpacity)

                KeyboardCapture { key in game.handleKey(key) }
                    .frame(width: 1, height: 1)
                    .opacity(0.01)
                    .allowsHitTesting(false)
            }
            .background(Color(red: 0.16, green: 0.26, blue: 0.2))
        }
        .statusBarHidden()
    }

    private var menuOverlay: some View {
        VStack(spacing: 18) {
            Spacer()
            VStack(spacing: 8) {
                Text("ZOO").font(.system(size: 50, weight: .black, design: .rounded)).foregroundStyle(.white)
                Text("FEED RUN").font(.system(size: 30, weight: .heavy, design: .rounded)).tracking(5).foregroundStyle(Color.yellow)
                Text("Feed the wild. Keep on running.").font(.subheadline.weight(.medium)).foregroundStyle(.white.opacity(0.8))
            }
            .padding(.bottom, 8)
            HStack(spacing: 7) {
                legend("🦁", "🥩", "LION")
                legend("🐒", "🍌", "MONKEY")
                legend("🐘", "🍎", "ELEPHANT")
                legend("🦒", "🌿", "GIRAFFE")
            }
            .padding(12)
            .background(.black.opacity(0.24), in: RoundedRectangle(cornerRadius: 18))
            Text("BEST  \(game.highScore)")
                .font(.caption.weight(.bold)).tracking(1)
                .padding(.horizontal, 18).padding(.vertical, 9)
                .background(.white.opacity(0.15), in: Capsule())
            Button(action: game.start) {
                Text("START SAFARI")
                    .font(.headline.weight(.black)).tracking(1)
                    .foregroundStyle(Color(red: 0.16, green: 0.22, blue: 0.13))
                    .frame(maxWidth: 260).padding(.vertical, 17)
                    .background(Color(red: 0.98, green: 0.77, blue: 0.2), in: Capsule())
            }
            Spacer()
            Text("SWIPE OR TAP ARROWS TO MOVE · FEED WITH THE BUTTONS")
                .font(.system(size: 9, weight: .bold)).tracking(0.7).foregroundStyle(.white.opacity(0.75))
                .padding(.bottom, 22)
        }
        .padding(.horizontal, 20)
    }

    private func legend(_ animal: String, _ food: String, _ name: String) -> some View {
        VStack(spacing: 4) {
            Text(animal + " " + food).font(.system(size: 20))
            Text(name).font(.system(size: 8, weight: .black)).foregroundStyle(.white.opacity(0.8))
        }
        .frame(maxWidth: .infinity)
    }

    private func gameplayHUD(bottomInset: CGFloat) -> some View {
        VStack(spacing: 0) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 5) {
                    Text("SCORE").font(.system(size: 10, weight: .heavy)).tracking(1.4).foregroundStyle(.white.opacity(0.75))
                    Text("\(game.score)").font(.system(size: 30, weight: .black, design: .rounded))
                    Text("COMBO  ×\(game.combo)  ·  MULTI ×\(game.scoreMultiplier)")
                        .font(.system(size: 10, weight: .bold)).foregroundStyle(Color.yellow)
                }
                Spacer()
                HStack(spacing: 3) {
                    ForEach(0..<3, id: \.self) { index in
                        Image(systemName: index < game.lives ? "heart.fill" : "heart")
                            .foregroundStyle(index < game.lives ? Color.red : Color.white.opacity(0.5))
                    }
                }.font(.title3)
                Button(action: game.pause) {
                    Image(systemName: "pause.fill").font(.headline).frame(width: 42, height: 42)
                        .background(.black.opacity(0.35), in: Circle())
                }.padding(.leading, 7)
            }
            .padding(.horizontal, 22).padding(.top, 12)

            if let message = game.lastBannerMessage {
                Text(message).font(.caption.weight(.bold)).lineLimit(1)
                    .padding(.horizontal, 15).padding(.vertical, 9)
                    .background(.black.opacity(0.55), in: Capsule())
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

            HStack(spacing: 10) {
                ForEach(FoodType.allCases, id: \.self) { food in
                    Button { game.throwFood(food) } label: {
                        VStack(spacing: 5) {
                            Text(foodEmoji(food)).font(.system(size: 25))
                            Text(food.title.uppercased()).font(.system(size: 9, weight: .black)).tracking(0.5)
                        }
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity).frame(height: 68)
                        .background(foodColor(food).opacity(0.9), in: RoundedRectangle(cornerRadius: 17))
                    }
                    .buttonStyle(.plain)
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

    private func foodEmoji(_ food: FoodType) -> String {
        switch food {
        case .meat: "🥩"
        case .banana: "🍌"
        case .apple: "🍎"
        case .leaves: "🌿"
        }
    }

    private func foodColor(_ food: FoodType) -> Color {
        switch food {
        case .meat: Color(red: 0.72, green: 0.20, blue: 0.20)
        case .banana: Color(red: 0.78, green: 0.57, blue: 0.10)
        case .apple: Color(red: 0.18, green: 0.53, blue: 0.28)
        case .leaves: Color(red: 0.08, green: 0.49, blue: 0.42)
        }
    }

    private func overlayCard(title: String, subtitle: String, reason: String?, button: String, action: @escaping () -> Void) -> some View {
        ZStack {
            Color.black.opacity(0.42).ignoresSafeArea()
            VStack(spacing: 14) {
                Text(title).font(.system(size: 27, weight: .black, design: .rounded)).tracking(1)
                Text(subtitle).font(.subheadline).foregroundStyle(.white.opacity(0.8))
                if let reason {
                    Text(reason).font(.caption.weight(.semibold)).multilineTextAlignment(.center).foregroundStyle(Color(red: 1, green: 0.67, blue: 0.57))
                    HStack(spacing: 24) {
                        stat("SCORE", "\(game.score)")
                        stat("BEST", "\(game.highScore)")
                        stat("FED", "\(game.animalsFed)")
                    }.padding(.vertical, 8)
                }
                Button(action: action) {
                    Text(button).font(.headline.weight(.black)).tracking(1)
                        .frame(maxWidth: .infinity).padding(.vertical, 15)
                        .foregroundStyle(Color(red: 0.16, green: 0.22, blue: 0.13))
                        .background(Color.yellow, in: Capsule())
                }
                .padding(.top, 4)
            }
            .padding(26).frame(maxWidth: 350)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 28))
            .overlay(RoundedRectangle(cornerRadius: 28).stroke(.white.opacity(0.2), lineWidth: 1))
            .padding(24)
        }
    }

    private func stat(_ label: String, _ value: String) -> some View {
        VStack(spacing: 4) {
            Text(value).font(.title2.weight(.black))
            Text(label).font(.system(size: 9, weight: .heavy)).tracking(1).foregroundStyle(.white.opacity(0.65))
        }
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
        view.backgroundColor = UIColor(red: 0.65, green: 0.79, blue: 0.87, alpha: 1)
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
                if ["1", "2", "3", "4"].contains(characters) {
                    onKey?(characters)
                } else {
                    super.pressesBegan(presses, with: event)
                }
            }
        }
    }
}
