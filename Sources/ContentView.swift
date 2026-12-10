import SceneKit
import SwiftUI
import UIKit

struct ContentView: View {
    @ObservedObject var game: GameViewModel
    @State private var logoBounced = false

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
                Text("🦁  ZOO  🦒")
                    .font(.system(size: 38, weight: .black, design: .rounded))
                    .shadow(color: .black.opacity(0.22), radius: 5, y: 4)
                Text("FEED RUN")
                    .font(.system(size: 34, weight: .heavy, design: .rounded))
                    .tracking(3)
                    .foregroundStyle(LinearGradient(colors: [.white, Color(red: 1, green: 0.83, blue: 0.25)], startPoint: .top, endPoint: .bottom))
                    .shadow(color: .orange.opacity(0.55), radius: 12, y: 4)
                Text("Feed the wild. Keep on running!")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.white.opacity(0.9))
            }
            .padding(.bottom, 8)
            .scaleEffect(logoBounced ? 1.035 : 1)
            .animation(.easeInOut(duration: 0.85).repeatForever(autoreverses: true), value: logoBounced)
            HStack(spacing: 7) {
                legend("🦁", "🥩", "LION")
                legend("🐒", "🍌", "MONKEY")
                legend("🐘", "🍎", "ELEPHANT")
                legend("🦒", "🌿", "GIRAFFE")
            }
            .padding(12)
            .background(.black.opacity(0.24), in: RoundedRectangle(cornerRadius: 20))
            .overlay(RoundedRectangle(cornerRadius: 20).stroke(.white.opacity(0.35), lineWidth: 2))
            statPill("BEST  \(game.highScore)", icon: "trophy.fill", tint: .yellow)
            Button(action: game.start) {
                HStack(spacing: 9) {
                    Text("PLAY!")
                    Image(systemName: "arrow.right")
                }
                .font(.system(size: 23, weight: .black, design: .rounded))
                .tracking(1)
                .foregroundStyle(Color(red: 0.28, green: 0.2, blue: 0.08))
                .frame(maxWidth: 280).padding(.vertical, 17)
                .background(LinearGradient(colors: [Color(red: 1, green: 0.91, blue: 0.34), Color(red: 1, green: 0.66, blue: 0.13)], startPoint: .top, endPoint: .bottom), in: Capsule())
                .overlay(Capsule().stroke(.white.opacity(0.8), lineWidth: 3))
                .shadow(color: .black.opacity(0.3), radius: 0, y: 6)
            }
            .buttonStyle(BouncyButtonStyle())
            Spacer()
            Text("SWIPE OR TAP ARROWS TO MOVE · FEED WITH THE BUTTONS")
                .font(.system(size: 9, weight: .heavy, design: .rounded)).tracking(0.7).foregroundStyle(.white.opacity(0.84))
                .padding(.bottom, 12)
        }
        .padding(.horizontal, 20)
        .onAppear { logoBounced = true }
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
                statPill("SCORE  \(game.score)", icon: "star.fill", tint: .yellow)
                Spacer()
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
                Text("COMBO  ×\(game.combo)  ·  MULTI ×\(game.scoreMultiplier)")
                    .font(.system(size: 10, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                GeometryReader { proxy in
                    ZStack(alignment: .leading) {
                        Capsule().fill(.black.opacity(0.2))
                        Capsule()
                            .fill(LinearGradient(colors: [.pink, .orange, .yellow, .green, .cyan], startPoint: .leading, endPoint: .trailing))
                            .frame(width: proxy.size.width * CGFloat(game.combo) / 5)
                            .shadow(color: .yellow.opacity(game.combo > 2 ? 0.75 : 0), radius: 6)
                    }
                }
                .frame(height: 10)
            }
            .padding(.horizontal, 18).padding(.top, 8)
            .animation(.spring(response: 0.35), value: game.combo)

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

            HStack(spacing: 10) {
                ForEach(FoodType.allCases, id: \.self) { food in
                    Button { game.throwFood(food) } label: {
                        VStack(spacing: 5) {
                            Text(foodEmoji(food)).font(.system(size: 25))
                            Text(food.title.uppercased()).font(.system(size: 9, weight: .black)).tracking(0.5)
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
            }
            .padding(26).frame(maxWidth: 350)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 28))
            .overlay(RoundedRectangle(cornerRadius: 28).stroke(.white.opacity(0.55), lineWidth: 2))
            .shadow(color: .black.opacity(0.26), radius: 16, y: 10)
            .padding(24)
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
                if ["1", "2", "3", "4"].contains(characters) {
                    onKey?(characters)
                } else {
                    super.pressesBegan(presses, with: event)
                }
            }
        }
    }
}
