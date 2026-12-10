import SceneKit
import UIKit

enum NodeFactory {
    private static let foodIconCache = Dictionary(uniqueKeysWithValues: FoodType.allCases.map { ($0, renderFoodIcon($0)) })
    private static let foodBubbleCache = Dictionary(uniqueKeysWithValues: FoodType.allCases.map { ($0, renderFoodBubbleImage($0)) })

    static func prewarmFoodImages() {
        _ = foodIconCache
        _ = foodBubbleCache
    }

    private static func material(_ color: UIColor, roughness: CGFloat = 0.78, emission: UIColor = .black) -> SCNMaterial {
        let material = SCNMaterial()
        material.lightingModel = .physicallyBased
        material.diffuse.contents = color
        material.roughness.contents = roughness
        material.metalness.contents = 0.02
        material.specular.contents = UIColor.white.withAlphaComponent(0.35)
        material.emission.contents = emission
        return material
    }

    private static func sphere(_ radius: CGFloat, _ color: UIColor, at position: SCNVector3 = SCNVector3Zero, roughness: CGFloat = 0.78) -> SCNNode {
        let node = SCNNode(geometry: SCNSphere(radius: radius))
        node.geometry?.materials = [material(color, roughness: roughness)]
        node.position = position
        return node
    }

    private static func box(_ size: SCNVector3, _ color: UIColor, at position: SCNVector3) -> SCNNode {
        let node = SCNNode(geometry: SCNBox(width: CGFloat(size.x), height: CGFloat(size.y), length: CGFloat(size.z), chamferRadius: 0.08))
        node.geometry?.materials = [material(color)]
        node.position = position
        return node
    }

    private static func capsule(_ radius: CGFloat, _ height: CGFloat, _ color: UIColor, at position: SCNVector3) -> SCNNode {
        let node = SCNNode(geometry: SCNCapsule(capRadius: radius, height: height))
        node.geometry?.materials = [material(color)]
        node.position = position
        return node
    }

    private static func text(_ string: String, color: UIColor, size: CGFloat) -> SCNNode {
        let geometry = SCNText(string: string, extrusionDepth: 0.04)
        geometry.font = UIFont.boldSystemFont(ofSize: size)
        geometry.flatness = 0.1
        geometry.firstMaterial = material(color, roughness: 0.35)
        let node = SCNNode(geometry: geometry)
        let (minimum, maximum) = geometry.boundingBox
        node.pivot = SCNMatrix4MakeTranslation((maximum.x + minimum.x) / 2, (maximum.y + minimum.y) / 2, 0)
        return node
    }

    static func makeSkyGradient(for biome: Biome = .sunnySavanna) -> UIImage {
        let size = CGSize(width: 8, height: 512)
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { context in
            let palette: [UIColor]
            switch biome {
            case .sunnySavanna:
                palette = [
                    UIColor(red: 0.22, green: 0.74, blue: 0.97, alpha: 1),
                    UIColor(red: 0.48, green: 0.83, blue: 0.98, alpha: 1),
                    UIColor(red: 1, green: 0.94, blue: 0.64, alpha: 1)
                ]
            case .tropicalJungle:
                palette = [
                    UIColor(red: 0.05, green: 0.39, blue: 0.48, alpha: 1),
                    UIColor(red: 0.18, green: 0.67, blue: 0.56, alpha: 1),
                    UIColor(red: 0.74, green: 0.91, blue: 0.64, alpha: 1)
                ]
            case .candyMeadow:
                palette = [
                    UIColor(red: 0.55, green: 0.63, blue: 0.95, alpha: 1),
                    UIColor(red: 0.96, green: 0.69, blue: 0.79, alpha: 1),
                    UIColor(red: 1, green: 0.92, blue: 0.79, alpha: 1)
                ]
            }
            let colors = [
                palette[0].cgColor,
                palette[1].cgColor,
                palette[2].cgColor
            ] as CFArray
            let locations: [CGFloat] = [0, 0.68, 1]
            guard let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: locations) else { return }
            context.cgContext.drawLinearGradient(
                gradient,
                start: CGPoint(x: 0, y: 0),
                end: CGPoint(x: 0, y: size.height),
                options: []
            )
        }
    }

    static func makeCloud() -> SCNNode {
        let cloud = SCNNode()
        let puffPositions: [(Float, Float, Float)] = [
            (-0.9, 0, 0), (-0.35, 0.24, 0), (0.25, 0.15, 0), (0.8, 0, 0), (0, -0.08, 0.08)
        ]
        for (index, position) in puffPositions.enumerated() {
            let puff = sphere(index == 1 || index == 2 ? 0.9 : 0.72, UIColor(red: 1, green: 0.99, blue: 0.94, alpha: 1))
            puff.position = SCNVector3(position.0, position.1, position.2)
            puff.scale = SCNVector3(1.25, 0.72, 0.65)
            cloud.addChildNode(puff)
        }
        cloud.scale = SCNVector3(1.35, 0.75, 0.8)
        return cloud
    }

    static func makePopup(_ title: String) -> SCNNode {
        text(title, color: UIColor(red: 1, green: 0.91, blue: 0.29, alpha: 1), size: 0.55)
    }

    static func foodIconImage(_ food: FoodType) -> UIImage {
        foodIconCache[food] ?? renderFoodIcon(food)
    }

    private static func renderFoodIcon(_ food: FoodType) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 128, height: 128), format: format)
        return renderer.image { _ in
            drawFood(food, in: CGRect(x: 12, y: 12, width: 104, height: 104))
        }
    }

    static func foodBubbleImage(_ food: FoodType) -> UIImage {
        foodBubbleCache[food] ?? renderFoodBubbleImage(food)
    }

    private static func renderFoodBubbleImage(_ food: FoodType) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 256, height: 256), format: format)
        return renderer.image { context in
            let bubble = UIBezierPath()
            bubble.move(to: CGPoint(x: 30, y: 12))
            bubble.addLine(to: CGPoint(x: 226, y: 12))
            bubble.addQuadCurve(to: CGPoint(x: 244, y: 30), controlPoint: CGPoint(x: 244, y: 12))
            bubble.addLine(to: CGPoint(x: 244, y: 197))
            bubble.addQuadCurve(to: CGPoint(x: 226, y: 215), controlPoint: CGPoint(x: 244, y: 215))
            bubble.addLine(to: CGPoint(x: 146, y: 215))
            bubble.addLine(to: CGPoint(x: 127, y: 246))
            bubble.addLine(to: CGPoint(x: 108, y: 215))
            bubble.addLine(to: CGPoint(x: 30, y: 215))
            bubble.addQuadCurve(to: CGPoint(x: 12, y: 197), controlPoint: CGPoint(x: 12, y: 215))
            bubble.addLine(to: CGPoint(x: 12, y: 30))
            bubble.addQuadCurve(to: CGPoint(x: 30, y: 12), controlPoint: CGPoint(x: 12, y: 12))
            bubble.close()
            UIColor.white.setFill()
            bubble.fill()
            UIColor(red: 0.08, green: 0.13, blue: 0.18, alpha: 1).setStroke()
            bubble.lineWidth = 9
            bubble.stroke()
            drawFood(food, in: CGRect(x: 35, y: 34, width: 185, height: 170), context: context.cgContext)
        }
    }

    private static func drawFood(_ food: FoodType, in rect: CGRect, context: CGContext? = nil) {
        let context = context ?? UIGraphicsGetCurrentContext()
        guard let context else { return }
        context.saveGState()
        context.translateBy(x: rect.minX, y: rect.minY)
        context.scaleBy(x: rect.width / 128, y: rect.height / 128)
        let outline = UIColor(red: 0.16, green: 0.13, blue: 0.15, alpha: 1)

        switch food {
        case .banana:
            let banana = UIBezierPath()
            banana.move(to: CGPoint(x: 22, y: 28))
            banana.addCurve(to: CGPoint(x: 105, y: 80), controlPoint1: CGPoint(x: 39, y: 105), controlPoint2: CGPoint(x: 83, y: 112))
            banana.addCurve(to: CGPoint(x: 107, y: 50), controlPoint1: CGPoint(x: 112, y: 67), controlPoint2: CGPoint(x: 112, y: 57))
            banana.addCurve(to: CGPoint(x: 37, y: 32), controlPoint1: CGPoint(x: 88, y: 85), controlPoint2: CGPoint(x: 55, y: 44))
            banana.close()
            UIColor(red: 1, green: 0.79, blue: 0.08, alpha: 1).setFill()
            banana.fill()
            outline.setStroke()
            banana.lineWidth = 6
            banana.stroke()
            UIColor(red: 0.55, green: 0.27, blue: 0.12, alpha: 1).setFill()
            UIBezierPath(roundedRect: CGRect(x: 16, y: 22, width: 17, height: 15), cornerRadius: 5).fill()
            UIBezierPath(roundedRect: CGRect(x: 99, y: 43, width: 17, height: 15), cornerRadius: 5).fill()
            UIColor(red: 1, green: 0.94, blue: 0.43, alpha: 1).setStroke()
            let shine = UIBezierPath()
            shine.move(to: CGPoint(x: 37, y: 45))
            shine.addCurve(to: CGPoint(x: 79, y: 77), controlPoint1: CGPoint(x: 48, y: 78), controlPoint2: CGPoint(x: 63, y: 88))
            shine.lineWidth = 5
            shine.lineCapStyle = .round
            shine.stroke()
        case .meat:
            let bone = UIBezierPath()
            bone.move(to: CGPoint(x: 79, y: 66))
            bone.addLine(to: CGPoint(x: 102, y: 42))
            bone.lineWidth = 15
            bone.lineCapStyle = .round
            UIColor.white.setStroke()
            bone.stroke()
            UIColor(red: 0.72, green: 0.76, blue: 0.83, alpha: 1).setStroke()
            bone.lineWidth = 4
            bone.stroke()
            UIColor.white.setFill()
            for point in [CGPoint(x: 103, y: 37), CGPoint(x: 108, y: 48)] {
                UIBezierPath(ovalIn: CGRect(x: point.x - 10, y: point.y - 10, width: 20, height: 20)).fill()
            }
            let steak = UIBezierPath(ovalIn: CGRect(x: 17, y: 34, width: 79, height: 66))
            UIColor(red: 0.92, green: 0.25, blue: 0.34, alpha: 1).setFill()
            steak.fill()
            outline.setStroke()
            steak.lineWidth = 6
            steak.stroke()
            UIColor(red: 1, green: 0.63, blue: 0.63, alpha: 1).setStroke()
            let marbling = UIBezierPath()
            marbling.move(to: CGPoint(x: 31, y: 59))
            marbling.addCurve(to: CGPoint(x: 66, y: 48), controlPoint1: CGPoint(x: 42, y: 48), controlPoint2: CGPoint(x: 54, y: 43))
            marbling.move(to: CGPoint(x: 39, y: 81))
            marbling.addCurve(to: CGPoint(x: 74, y: 73), controlPoint1: CGPoint(x: 51, y: 69), controlPoint2: CGPoint(x: 66, y: 67))
            marbling.lineWidth = 5
            marbling.stroke()
        case .leaves:
            UIColor(red: 0.21, green: 0.62, blue: 0.23, alpha: 1).setFill()
            UIBezierPath(roundedRect: CGRect(x: 53, y: 71, width: 22, height: 42), cornerRadius: 8).fill()
            let leaves: [(CGPoint, CGFloat, CGFloat, UIColor)] = [
                (CGPoint(x: 36, y: 55), 30, 42, UIColor(red: 0.22, green: 0.78, blue: 0.31, alpha: 1)),
                (CGPoint(x: 64, y: 40), 34, 46, UIColor(red: 0.14, green: 0.67, blue: 0.25, alpha: 1)),
                (CGPoint(x: 90, y: 57), 28, 38, UIColor(red: 0.28, green: 0.84, blue: 0.34, alpha: 1))
            ]
            for (center, width, height, color) in leaves {
                let leaf = UIBezierPath(ovalIn: CGRect(x: center.x - width / 2, y: center.y - height / 2, width: width, height: height))
                color.setFill()
                leaf.fill()
                UIColor(red: 0.08, green: 0.42, blue: 0.18, alpha: 1).setStroke()
                leaf.lineWidth = 3
                leaf.stroke()
            }
            UIColor.white.withAlphaComponent(0.7).setStroke()
            let veins = UIBezierPath()
            veins.move(to: CGPoint(x: 36, y: 72)); veins.addLine(to: CGPoint(x: 39, y: 39))
            veins.move(to: CGPoint(x: 64, y: 62)); veins.addLine(to: CGPoint(x: 64, y: 24))
            veins.move(to: CGPoint(x: 89, y: 76)); veins.addLine(to: CGPoint(x: 90, y: 42))
            veins.lineWidth = 3
            veins.stroke()
        case .apple:
            let apple = UIBezierPath()
            apple.move(to: CGPoint(x: 64, y: 39))
            apple.addCurve(to: CGPoint(x: 22, y: 63), controlPoint1: CGPoint(x: 43, y: 30), controlPoint2: CGPoint(x: 17, y: 37))
            apple.addCurve(to: CGPoint(x: 59, y: 108), controlPoint1: CGPoint(x: 21, y: 104), controlPoint2: CGPoint(x: 47, y: 113))
            apple.addCurve(to: CGPoint(x: 104, y: 60), controlPoint1: CGPoint(x: 89, y: 111), controlPoint2: CGPoint(x: 115, y: 82))
            apple.addCurve(to: CGPoint(x: 64, y: 39), controlPoint1: CGPoint(x: 112, y: 33), controlPoint2: CGPoint(x: 84, y: 30))
            apple.close()
            UIColor(red: 0.91, green: 0.11, blue: 0.17, alpha: 1).setFill()
            apple.fill()
            outline.setStroke()
            apple.lineWidth = 6
            apple.stroke()
            UIColor(red: 0.36, green: 0.21, blue: 0.10, alpha: 1).setStroke()
            let stem = UIBezierPath()
            stem.move(to: CGPoint(x: 64, y: 43)); stem.addLine(to: CGPoint(x: 68, y: 24))
            stem.lineWidth = 7
            stem.lineCapStyle = .round
            stem.stroke()
            UIColor(red: 0.21, green: 0.70, blue: 0.27, alpha: 1).setFill()
            let leaf = UIBezierPath(ovalIn: CGRect(x: 65, y: 14, width: 31, height: 16))
            leaf.fill()
            UIColor.white.withAlphaComponent(0.55).setFill()
            UIBezierPath(ovalIn: CGRect(x: 35, y: 49, width: 14, height: 19)).fill()
        case .carrot:
            let carrot = UIBezierPath()
            carrot.move(to: CGPoint(x: 29, y: 36))
            carrot.addLine(to: CGPoint(x: 103, y: 44))
            carrot.addLine(to: CGPoint(x: 60, y: 112))
            carrot.close()
            UIColor(red: 1, green: 0.39, blue: 0.08, alpha: 1).setFill()
            carrot.fill()
            outline.setStroke()
            carrot.lineWidth = 6
            carrot.stroke()
            UIColor(red: 0.18, green: 0.69, blue: 0.26, alpha: 1).setStroke()
            for offset in [-1, 0, 1] {
                let amount = CGFloat(offset)
                let leaf = UIBezierPath()
                leaf.move(to: CGPoint(x: 63 + amount * 8, y: 42))
                leaf.addCurve(to: CGPoint(x: 45 + amount * 18, y: 13), controlPoint1: CGPoint(x: 43 + amount * 10, y: 28), controlPoint2: CGPoint(x: 51 + amount * 20, y: 18))
                leaf.lineWidth = 8
                leaf.lineCapStyle = .round
                leaf.stroke()
            }
            UIColor(red: 1, green: 0.67, blue: 0.27, alpha: 1).setStroke()
            let ridges = UIBezierPath()
            ridges.move(to: CGPoint(x: 48, y: 56)); ridges.addLine(to: CGPoint(x: 61, y: 61))
            ridges.move(to: CGPoint(x: 40, y: 71)); ridges.addLine(to: CGPoint(x: 51, y: 76))
            ridges.lineWidth = 4
            ridges.stroke()
        }
        context.restoreGState()
    }

    static func makePlayer() -> SCNNode {
        let root = SCNNode()
        root.name = "player"
        root.addChildNode(groundShadow(radius: 0.7))
        let shirt = UIColor(red: 0.13, green: 0.66, blue: 0.78, alpha: 1)
        let vest = UIColor(red: 0.98, green: 0.43, blue: 0.13, alpha: 1)
        let khaki = UIColor(red: 0.76, green: 0.61, blue: 0.34, alpha: 1)
        let skin = UIColor(red: 0.91, green: 0.65, blue: 0.43, alpha: 1)
        root.addChildNode(capsule(0.43, 1.05, shirt, at: SCNVector3(0, 1.05, 0)))
        let vestPanel = box(SCNVector3(0.63, 0.92, 0.16), vest, at: SCNVector3(0, 1.08, -0.40))
        vestPanel.name = "vest"
        root.addChildNode(vestPanel)
        root.addChildNode(sphere(0.35, skin, at: SCNVector3(0, 1.91, 0)))
        root.addChildNode(capsule(0.11, 0.25, skin, at: SCNVector3(0, 1.55, 0)))

        let backpack = box(SCNVector3(0.68, 0.78, 0.36), UIColor(red: 0.17, green: 0.46, blue: 0.30, alpha: 1), at: SCNVector3(0, 1.10, 0.48))
        backpack.name = "treatBackpack"
        root.addChildNode(backpack)
        root.addChildNode(box(SCNVector3(0.40, 0.26, 0.08), UIColor(red: 0.96, green: 0.75, blue: 0.19, alpha: 1), at: SCNVector3(0, 0.88, 0.69)))
        for side in [-1.0, 1.0] {
            let strap = box(SCNVector3(0.12, 0.78, 0.07), khaki, at: SCNVector3(Float(side * 0.29), 1.14, 0.39))
            root.addChildNode(strap)
        }
        let neckerchief = SCNNode(geometry: SCNCone(topRadius: 0, bottomRadius: 0.2, height: 0.28))
        neckerchief.geometry?.materials = [material(UIColor(red: 0.91, green: 0.18, blue: 0.18, alpha: 1))]
        neckerchief.position = SCNVector3(0, 1.62, -0.08)
        neckerchief.eulerAngles.x = .pi
        root.addChildNode(neckerchief)

        let brim = SCNNode(geometry: SCNCylinder(radius: 0.48, height: 0.09))
        brim.name = "defaultHat"
        brim.geometry?.materials = [material(UIColor(red: 0.29, green: 0.47, blue: 0.23, alpha: 1))]
        brim.position = SCNVector3(0, 2.19, 0)
        root.addChildNode(brim)
        let crown = SCNNode(geometry: SCNCylinder(radius: 0.31, height: 0.34))
        crown.name = "defaultHat"
        crown.geometry?.materials = [material(UIColor(red: 0.47, green: 0.64, blue: 0.32, alpha: 1))]
        crown.position = SCNVector3(0, 2.38, 0)
        root.addChildNode(crown)
        let hatBand = SCNNode(geometry: SCNCylinder(radius: 0.315, height: 0.055))
        hatBand.name = "defaultHat"
        hatBand.geometry?.materials = [material(UIColor(red: 0.91, green: 0.51, blue: 0.15, alpha: 1))]
        hatBand.position = SCNVector3(0, 2.29, 0)
        root.addChildNode(hatBand)

        for side in [-1.0, 1.0] {
            root.addChildNode(sphere(0.11, skin, at: SCNVector3(Float(side * 0.34), 1.9, 0.02)))
            let arm = capsule(0.14, 0.63, shirt, at: SCNVector3(Float(side * 0.52), 1.15, 0.04))
            arm.name = "playerArm"
            root.addChildNode(arm)
            let hand = sphere(0.13, skin, at: SCNVector3(Float(side * 0.52), 0.81, 0.04))
            root.addChildNode(hand)
            let leg = capsule(0.18, 0.68, khaki, at: SCNVector3(Float(side * 0.24), 0.40, 0))
            leg.name = "playerLeg"
            root.addChildNode(leg)
            root.addChildNode(box(SCNVector3(0.34, 0.18, 0.43), UIColor(red: 0.32, green: 0.22, blue: 0.16, alpha: 1), at: SCNVector3(Float(side * 0.24), 0.10, -0.02)))
        }
        let run = SCNAction.repeatForever(.sequence([
            .group([.rotateTo(x: 0.42, y: 0, z: 0, duration: 0.22), .moveBy(x: 0, y: 0.065, z: 0, duration: 0.22)]),
            .group([.rotateTo(x: -0.42, y: 0, z: 0, duration: 0.22), .moveBy(x: 0, y: -0.065, z: 0, duration: 0.22)])
        ]))
        for leg in root.childNodes.filter({ $0.name == "playerLeg" }) {
            leg.runAction(run, forKey: "run")
        }
        for arm in root.childNodes.filter({ $0.name == "playerArm" }) {
            arm.runAction(run.reversed(), forKey: "run")
        }
        return root
    }

    static func makeHat(_ hat: ZookeeperHat) -> SCNNode {
        let root = SCNNode()
        root.name = "equippedHat"
        switch hat {
        case .safari:
            break
        case .crown:
            let gold = UIColor(red: 1, green: 0.72, blue: 0.08, alpha: 1)
            let base = SCNCylinder(radius: 0.38, height: 0.12)
            base.firstMaterial = material(gold, roughness: 0.28, emission: UIColor(red: 0.35, green: 0.2, blue: 0.02, alpha: 1))
            root.addChildNode(SCNNode(geometry: base))
            for index in 0..<5 {
                let point = SCNCone(topRadius: 0.015, bottomRadius: 0.105, height: 0.38)
                point.firstMaterial = material(gold, roughness: 0.28)
                let node = SCNNode(geometry: point)
                node.position = SCNVector3(Float(index - 2) * 0.14, 0.2, 0)
                root.addChildNode(node)
            }
            root.addChildNode(sphere(0.07, .systemPink, at: SCNVector3(0, 0.02, -0.37)))
        case .chef:
            let white = UIColor(red: 1, green: 0.98, blue: 0.9, alpha: 1)
            let brim = SCNCylinder(radius: 0.37, height: 0.1)
            brim.firstMaterial = material(white)
            root.addChildNode(SCNNode(geometry: brim))
            for index in 0..<4 {
                let puff = sphere(0.19, white)
                puff.position = SCNVector3(Float(index - 2) * 0.13, 0.2, 0)
                root.addChildNode(puff)
            }
        case .space:
            let helmet = SCNSphere(radius: 0.49)
            helmet.firstMaterial = material(
                UIColor(red: 0.62, green: 0.9, blue: 1, alpha: 0.55),
                roughness: 0.18,
                emission: UIColor(red: 0.13, green: 0.48, blue: 0.72, alpha: 0.24)
            )
            let dome = SCNNode(geometry: helmet)
            dome.scale = SCNVector3(1, 0.85, 0.9)
            root.addChildNode(dome)
            let rim = SCNTorus(ringRadius: 0.43, pipeRadius: 0.055)
            rim.firstMaterial = material(UIColor(red: 0.93, green: 0.96, blue: 1, alpha: 1), roughness: 0.25)
            let rimNode = SCNNode(geometry: rim)
            rimNode.eulerAngles.x = .pi / 2
            rimNode.position.y = -0.08
            root.addChildNode(rimNode)
            root.addChildNode(sphere(0.09, .systemCyan, at: SCNVector3(0.32, 0.02, -0.28)))
        }
        root.position.y = 2.4
        return root
    }

    static func makeFeverAura() -> SCNNode {
        let root = SCNNode()
        let ring = SCNTorus(ringRadius: 0.82, pipeRadius: 0.055)
        ring.firstMaterial = material(
            UIColor(red: 1, green: 0.78, blue: 0.12, alpha: 1),
            roughness: 0.2,
            emission: UIColor(red: 1, green: 0.52, blue: 0.05, alpha: 1)
        )
        let ringNode = SCNNode(geometry: ring)
        ringNode.eulerAngles.x = .pi / 2
        ringNode.position.y = 1.05
        root.addChildNode(ringNode)
        root.runAction(.repeatForever(.rotateBy(x: 0, y: .pi * 2, z: 0, duration: 1.6)))
        return root
    }

    static func makeBiomeProps(_ biome: Biome) -> SCNNode {
        let root = SCNNode()
        root.name = "biomeProps"
        for side in [-1.0, 1.0] {
            for index in 0..<3 {
                let z = Float(index) * -8 - 7
                let x = Float(side) * 7.3
                switch biome {
                case .sunnySavanna:
                    let tree = makeTree()
                    tree.position = SCNVector3(x, 0, z)
                    tree.scale = SCNVector3(1.15, 1.2, 1.15)
                    root.addChildNode(tree)
                    root.addChildNode(makeFlower(index: index + 2))
                case .tropicalJungle:
                    let palm = SCNNode()
                    let trunk = SCNCylinder(radius: 0.2, height: 3.2)
                    trunk.firstMaterial = material(UIColor(red: 0.44, green: 0.29, blue: 0.13, alpha: 1))
                    let trunkNode = SCNNode(geometry: trunk)
                    trunkNode.position.y = 1.55
                    trunkNode.eulerAngles.z = Float(side) * -0.12
                    palm.addChildNode(trunkNode)
                    for leafIndex in 0..<6 {
                        let leaf = SCNCone(topRadius: 0.02, bottomRadius: 0.18, height: 2.1)
                        leaf.firstMaterial = material(UIColor(red: 0.1, green: 0.56 + CGFloat(leafIndex % 2) * 0.12, blue: 0.31, alpha: 1))
                        let leafNode = SCNNode(geometry: leaf)
                        leafNode.position = SCNVector3(Float(cos(Double(leafIndex) * .pi / 3)) * 0.62, 3.05, Float(sin(Double(leafIndex) * .pi / 3)) * 0.62)
                        leafNode.eulerAngles.z = Float(cos(Double(leafIndex) * .pi / 3)) * 0.8
                        palm.addChildNode(leafNode)
                    }
                    palm.position = SCNVector3(x, 0, z)
                    palm.scale = SCNVector3(1, 1.2, 1)
                    root.addChildNode(palm)
                    if index == 1 {
                        let butterfly = sphere(0.13, .systemCyan, at: SCNVector3(x - Float(side) * 1.2, 1.8, z))
                        butterfly.runAction(.repeatForever(.sequence([.moveBy(x: 0.35, y: 0.2, z: 0, duration: 0.5), .moveBy(x: -0.35, y: -0.2, z: 0, duration: 0.5)])))
                        root.addChildNode(butterfly)
                    }
                case .candyMeadow:
                    let stick = SCNCylinder(radius: 0.09, height: 1.65)
                    stick.firstMaterial = material(UIColor(red: 0.98, green: 0.9, blue: 0.78, alpha: 1))
                    let stickNode = SCNNode(geometry: stick)
                    stickNode.position = SCNVector3(x, 0.8, z)
                    root.addChildNode(stickNode)
                    let candy = SCNSphere(radius: 0.62)
                    candy.firstMaterial = material(
                        [UIColor.systemPink, UIColor.systemPurple, UIColor.systemYellow][index % 3],
                        roughness: 0.24,
                        emission: UIColor(red: 0.24, green: 0.12, blue: 0.18, alpha: 1)
                    )
                    let candyNode = SCNNode(geometry: candy)
                    candyNode.position = SCNVector3(x, 1.85, z)
                    root.addChildNode(candyNode)
                    let mushroom = makeMushroom(color: UIColor(red: 1, green: 0.31 + CGFloat(index % 2) * 0.22, blue: 0.49, alpha: 1))
                    mushroom.position = SCNVector3(x - Float(side) * 1.15, 0, z - 1.8)
                    root.addChildNode(mushroom)
                }
            }
        }
        root.opacity = 0
        root.runAction(.fadeIn(duration: 1.1))
        return root
    }

    static func makeAnimal(_ type: AnimalType) -> SCNNode {
        let root = SCNNode()
        root.name = "animal_\(type.rawValue)"
        let gold = UIColor(red: 0.79, green: 0.55, blue: 0.25, alpha: 1)
        let darkBrown = UIColor(red: 0.31, green: 0.18, blue: 0.12, alpha: 1)
        let tan = UIColor(red: 0.72, green: 0.52, blue: 0.34, alpha: 1)
        let gray = UIColor(red: 0.42, green: 0.48, blue: 0.49, alpha: 1)

        switch type {
        case .lion:
            root.addChildNode(sphere(0.66, gold, at: SCNVector3(0, 0.95, 0)))
            root.addChildNode(sphere(0.55, darkBrown, at: SCNVector3(0, 1.62, 0)))
            root.addChildNode(sphere(0.34, gold, at: SCNVector3(0, 1.65, 0.38)))
            root.addChildNode(sphere(0.15, tan, at: SCNVector3(0, 1.46, 0.61)))
            addEyes(to: root, y: 1.78, z: 0.64)
            addTail(to: root, color: gold)
            addLegs(to: root, color: gold, count: 4, height: 0.7)
            for index in 0..<8 {
                let angle = Float(index) * .pi / 4
                let tuft = sphere(0.19, darkBrown, at: SCNVector3(sin(angle) * 0.53, 1.65 + cos(angle) * 0.48, 0))
                root.addChildNode(tuft)
            }
        case .monkey:
            root.addChildNode(sphere(0.53, tan, at: SCNVector3(0, 0.87, 0)))
            root.addChildNode(sphere(0.42, darkBrown, at: SCNVector3(0, 1.52, 0)))
            root.addChildNode(sphere(0.29, tan, at: SCNVector3(0, 1.43, 0.3)))
            for side in [-1.0, 1.0] {
                root.addChildNode(sphere(0.2, UIColor(red: 0.86, green: 0.56, blue: 0.44, alpha: 1), at: SCNVector3(Float(side * 0.43), 1.53, 0)))
            }
            addEyes(to: root, y: 1.64, z: 0.37)
            addLegs(to: root, color: darkBrown, count: 4, height: 0.65)
            let tail = SCNNode(geometry: SCNTorus(ringRadius: 0.34, pipeRadius: 0.075))
            tail.geometry?.materials = [material(darkBrown)]
            tail.position = SCNVector3(0, 0.65, -0.55)
            tail.eulerAngles.x = .pi / 2
            root.addChildNode(tail)
        case .elephant:
            root.addChildNode(sphere(0.78, gray, at: SCNVector3(0, 0.98, 0)))
            root.addChildNode(sphere(0.58, gray, at: SCNVector3(0, 1.72, 0.15)))
            for side in [-1.0, 1.0] {
                let ear = sphere(0.43, gray, at: SCNVector3(Float(side * 0.62), 1.72, 0.02))
                ear.scale = SCNVector3(0.55, 1.05, 0.28)
                root.addChildNode(ear)
                let tusk = SCNNode(geometry: SCNCone(topRadius: 0.02, bottomRadius: 0.11, height: 0.38))
                tusk.geometry?.materials = [material(UIColor(white: 0.93, alpha: 1))]
                tusk.position = SCNVector3(Float(side * 0.25), 1.28, 0.52)
                tusk.eulerAngles.x = .pi / 2
                root.addChildNode(tusk)
            }
            for index in 0..<4 {
                let segment = SCNCylinder(radius: index == 3 ? 0.1 : 0.14, height: 0.28)
                segment.firstMaterial = material(gray)
                let node = SCNNode(geometry: segment)
                node.position = SCNVector3(0, 1.39 - Float(index) * 0.22, 0.63 + Float(index) * 0.025)
                node.eulerAngles.x = .pi / 2 + Float(index) * 0.16
                root.addChildNode(node)
            }
            addEyes(to: root, y: 1.82, z: 0.56)
            addLegs(to: root, color: gray, count: 4, height: 0.68)
        case .giraffe:
            root.addChildNode(sphere(0.57, UIColor(red: 0.79, green: 0.54, blue: 0.21, alpha: 1), at: SCNVector3(0, 0.85, 0)))
            root.addChildNode(capsule(0.23, 1.12, gold, at: SCNVector3(0, 1.75, 0.08)))
            root.addChildNode(sphere(0.34, gold, at: SCNVector3(0, 2.42, 0.12)))
            root.addChildNode(sphere(0.29, gold, at: SCNVector3(0, 2.34, 0.37)))
            addEyes(to: root, y: 2.49, z: 0.38)
            for side in [-1.0, 1.0] {
                let horn = SCNCylinder(radius: 0.055, height: 0.34)
                horn.firstMaterial = material(gold)
                let node = SCNNode(geometry: horn)
                node.position = SCNVector3(Float(side * 0.18), 2.83, 0.12)
                root.addChildNode(node)
                root.addChildNode(sphere(0.1, darkBrown, at: SCNVector3(Float(side * 0.18), 3.02, 0.12)))
            }
            addLegs(to: root, color: gold, count: 4, height: 1.05)
            for point in [SCNVector3(-0.3, 0.9, 0.48), SCNVector3(0.28, 1.0, 0.45), SCNVector3(-0.3, 1.55, 0), SCNVector3(0.3, 1.85, 0.1), SCNVector3(-0.24, 2.1, 0.12)] {
                root.addChildNode(sphere(0.11, darkBrown, at: point))
            }
        case .zebra:
            let cream = UIColor(red: 0.98, green: 0.96, blue: 0.87, alpha: 1)
            let black = UIColor(red: 0.12, green: 0.14, blue: 0.17, alpha: 1)
            root.addChildNode(sphere(0.62, cream, at: SCNVector3(0, 0.92, 0)))
            root.addChildNode(sphere(0.49, cream, at: SCNVector3(0, 1.62, 0.08)))
            root.addChildNode(sphere(0.34, cream, at: SCNVector3(0, 1.47, 0.42)))
            for side in [-1.0, 1.0] {
                let ear = capsule(0.09, 0.48, black, at: SCNVector3(Float(side * 0.32), 2.06, 0.02))
                ear.eulerAngles.z = Float(side) * -0.22
                root.addChildNode(ear)
                let patch = sphere(0.15, black, at: SCNVector3(Float(side * 0.17), 1.68, 0.48))
                patch.scale = SCNVector3(0.72, 1.1, 0.3)
                root.addChildNode(patch)
                for stripe in 0..<4 {
                    let line = box(SCNVector3(0.10, 0.10, 0.72), black, at: SCNVector3(Float(side) * (0.18 + Float(stripe) * 0.11), 0.85 + Float(stripe % 2) * 0.2, 0.04))
                    line.eulerAngles.z = Float(side) * (0.2 + Float(stripe) * 0.09)
                    root.addChildNode(line)
                }
            }
            root.addChildNode(sphere(0.075, black, at: SCNVector3(0, 1.48, 0.72)))
            addEyes(to: root, y: 1.75, z: 0.48)
            addTail(to: root, color: black)
            addLegs(to: root, color: black, count: 4, height: 0.68)
        case .panda:
            let black = UIColor(red: 0.10, green: 0.13, blue: 0.15, alpha: 1)
            let cream = UIColor(red: 1, green: 0.97, blue: 0.88, alpha: 1)
            root.addChildNode(sphere(0.67, black, at: SCNVector3(0, 0.94, 0)))
            root.addChildNode(sphere(0.49, cream, at: SCNVector3(0, 1.62, 0.08)))
            root.addChildNode(sphere(0.30, cream, at: SCNVector3(0, 1.42, 0.42)))
            for side in [-1.0, 1.0] {
                root.addChildNode(sphere(0.18, black, at: SCNVector3(Float(side * 0.35), 2.04, 0.02)))
                let eyePatch = sphere(0.13, black, at: SCNVector3(Float(side * 0.16), 1.70, 0.46))
                eyePatch.scale = SCNVector3(0.72, 1.18, 0.35)
                root.addChildNode(eyePatch)
            }
            addEyes(to: root, y: 1.72, z: 0.54)
            root.addChildNode(sphere(0.08, black, at: SCNVector3(0, 1.47, 0.68)))
            addLegs(to: root, color: black, count: 4, height: 0.7)
        }

        root.addChildNode(groundShadow(radius: type == .elephant ? 0.78 : 0.58))
        for leg in root.childNodes.filter({ $0.name == "animalLeg" }) {
            leg.runAction(.repeatForever(.sequence([
                .rotateTo(x: 0.32, y: 0, z: 0, duration: 0.25),
                .rotateTo(x: -0.32, y: 0, z: 0, duration: 0.25)
            ])), forKey: "trot")
        }
        root.runAction(.repeatForever(.sequence([
            .moveBy(x: 0, y: 0.05, z: 0, duration: 0.32),
            .moveBy(x: 0, y: -0.05, z: 0, duration: 0.32)
        ])), forKey: "bounce")

        let badge = SCNNode()
        badge.name = "foodSpeechBubble"
        badge.position = SCNVector3(0, type == .giraffe ? 3.75 : 3.05, 0)
        let plane = SCNPlane(width: 1.62, height: 1.62)
        let bubbleMaterial = SCNMaterial()
        bubbleMaterial.diffuse.contents = foodBubbleImage(type.food)
        bubbleMaterial.lightingModel = .constant
        bubbleMaterial.isDoubleSided = true
        plane.materials = [bubbleMaterial]
        badge.geometry = plane
        let billboard = SCNBillboardConstraint()
        billboard.freeAxes = .all
        badge.constraints = [billboard]
        badge.runAction(.repeatForever(.sequence([
            .moveBy(x: 0, y: 0.12, z: 0, duration: 0.65),
            .moveBy(x: 0, y: -0.12, z: 0, duration: 0.65)
        ])), forKey: "bob")
        root.addChildNode(badge)
        root.runAction(.repeatForever(.sequence([
            .moveBy(x: 0, y: 0.07, z: 0, duration: 0.28),
            .moveBy(x: 0, y: -0.07, z: 0, duration: 0.28)
        ])), forKey: "bounce")
        return root
    }

    private static func addEyes(to node: SCNNode, y: Float, z: Float) {
        for side in [-1.0, 1.0] {
            node.addChildNode(sphere(0.065, .white, at: SCNVector3(Float(side * 0.16), y, z)))
            node.addChildNode(sphere(0.032, .black, at: SCNVector3(Float(side * 0.16), y, z + 0.055)))
            node.addChildNode(sphere(0.012, .white, at: SCNVector3(Float(side * 0.16 - 0.012), y + 0.018, z + 0.083)))
        }
    }

    private static func addLegs(to node: SCNNode, color: UIColor, count: Int, height: Float) {
        let positions: [SCNVector3] = [
            SCNVector3(-0.39, height / 2, 0.35), SCNVector3(0.39, height / 2, 0.35),
            SCNVector3(-0.39, height / 2, -0.35), SCNVector3(0.39, height / 2, -0.35)
        ]
        for index in 0..<count {
            let leg = capsule(0.14, CGFloat(height), color, at: positions[index])
            leg.name = "animalLeg"
            node.addChildNode(leg)
        }
    }

    private static func groundShadow(radius: CGFloat) -> SCNNode {
        let material = SCNMaterial()
        material.diffuse.contents = UIColor.black.withAlphaComponent(0.2)
        material.transparency = 0.26
        let geometry = SCNCylinder(radius: radius, height: 0.012)
        geometry.materials = [material]
        let shadow = SCNNode(geometry: geometry)
        shadow.position.y = 0.012
        shadow.scale = SCNVector3(1, 1, 0.72)
        return shadow
    }

    private static func addTail(to node: SCNNode, color: UIColor) {
        let tail = SCNNode(geometry: SCNCylinder(radius: 0.055, height: 0.72))
        tail.geometry?.materials = [material(color)]
        tail.position = SCNVector3(0, 1.0, -0.66)
        tail.eulerAngles.x = .pi / 2.7
        node.addChildNode(tail)
        node.addChildNode(sphere(0.13, UIColor(white: 0.12, alpha: 1), at: SCNVector3(0, 1.25, -0.9)))
    }

    static func makeFood(_ type: FoodType) -> SCNNode {
        let root = SCNNode()
        root.name = "food_\(type.rawValue)"
        switch type {
        case .meat:
            root.addChildNode(sphere(0.19, UIColor(red: 0.72, green: 0.12, blue: 0.15, alpha: 1), roughness: 0.3))
            for side in [-1.0, 1.0] {
                let bone = SCNSphere(radius: 0.1)
                bone.firstMaterial = material(.white)
                let node = SCNNode(geometry: bone)
                node.scale = SCNVector3(0.58, 0.58, 0.58)
                node.position = SCNVector3(Float(side * 0.23), 0.12, 0)
                root.addChildNode(node)
            }
        case .banana:
            let banana = SCNTorus(ringRadius: 0.2, pipeRadius: 0.09)
            banana.ringRadius = 0.22
            banana.pipeRadius = 0.085
            banana.firstMaterial = material(UIColor(red: 0.98, green: 0.78, blue: 0.12, alpha: 1))
            let node = SCNNode(geometry: banana)
            node.scale = SCNVector3(1.0, 0.68, 0.5)
            root.addChildNode(node)
            for side in [-1.0, 1.0] {
                root.addChildNode(sphere(0.055, UIColor(red: 0.38, green: 0.22, blue: 0.12, alpha: 1), at: SCNVector3(Float(side) * 0.26, 0, 0)))
            }
        case .apple:
            root.addChildNode(sphere(0.23, UIColor(red: 0.83, green: 0.15, blue: 0.12, alpha: 1), roughness: 0.22))
            root.addChildNode(sphere(0.045, UIColor(white: 1, alpha: 0.8), at: SCNVector3(-0.09, 0.11, 0.18), roughness: 0.12))
            let leaf = SCNNode(geometry: SCNSphere(radius: 0.09))
            leaf.geometry?.materials = [material(.green)]
            leaf.scale = SCNVector3(1.5, 0.55, 0.6)
            leaf.position = SCNVector3(0.12, 0.24, 0)
            root.addChildNode(leaf)
        case .leaves:
            for index in 0..<3 {
                let leaf = sphere(0.18, UIColor(red: 0.15, green: 0.62, blue: 0.23, alpha: 1), roughness: 0.38)
                leaf.scale = SCNVector3(1.4, 0.45, 0.7)
                leaf.position = SCNVector3(Float(index - 1) * 0.16, Float(abs(index - 1)) * 0.1, 0)
                leaf.eulerAngles.z = Float(index - 1) * 0.35
                root.addChildNode(leaf)
            }
        case .carrot:
            let carrot = SCNNode(geometry: SCNCone(topRadius: 0.22, bottomRadius: 0.025, height: 0.56))
            carrot.geometry?.materials = [material(UIColor(red: 1, green: 0.38, blue: 0.07, alpha: 1), roughness: 0.42)]
            carrot.position.y = -0.02
            carrot.eulerAngles.z = .pi / 2
            root.addChildNode(carrot)
            for side in [-1.0, 1.0] {
                let leaf = sphere(0.11, UIColor(red: 0.12, green: 0.67, blue: 0.23, alpha: 1), at: SCNVector3(Float(side) * 0.14, 0.22, 0))
                leaf.scale = SCNVector3(1.4, 0.5, 0.7)
                root.addChildNode(leaf)
            }
        }
        let halo = SCNNode(geometry: SCNTorus(ringRadius: 0.34, pipeRadius: 0.035))
        halo.geometry?.materials = [material(UIColor(red: 1, green: 0.9, blue: 0.35, alpha: 1), roughness: 0.25, emission: UIColor(red: 1, green: 0.7, blue: 0.12, alpha: 1))]
        halo.eulerAngles.x = .pi / 2
        halo.position.y = -0.22
        root.addChildNode(halo)
        halo.runAction(.repeatForever(.sequence([
            .scale(to: 1.12, duration: 0.45),
            .scale(to: 0.92, duration: 0.45)
        ])))
        return root
    }

    static func makeTrackSegment(length: CGFloat = 28) -> SCNNode {
        let root = SCNNode()
        root.name = "trackSegment"
        let road = SCNBox(width: 8.5, height: 0.18, length: length, chamferRadius: 0)
        road.firstMaterial = material(UIColor(red: 0.68, green: 0.51, blue: 0.32, alpha: 1))
        let roadNode = SCNNode(geometry: road)
        roadNode.name = "roadSurface"
        roadNode.position.y = -0.12
        root.addChildNode(roadNode)
        let grass = SCNBox(width: 90, height: 0.12, length: length, chamferRadius: 0)
        grass.firstMaterial = material(UIColor(red: 0.08, green: 0.40, blue: 0.16, alpha: 1))
        let grassNode = SCNNode(geometry: grass)
        grassNode.name = "grassSurface"
        grassNode.position.y = -0.23
        root.addChildNode(grassNode)

        let stones = [
            UIColor(red: 0.76, green: 0.61, blue: 0.43, alpha: 1),
            UIColor(red: 0.58, green: 0.40, blue: 0.27, alpha: 1),
            UIColor(red: 0.83, green: 0.67, blue: 0.46, alpha: 1)
        ]
        for row in 0..<7 {
            for lane in -1...1 {
                let stone = SCNSphere(radius: 0.5)
                stone.firstMaterial = material(stones[(row + lane + 3) % stones.count], roughness: 0.92)
                let node = SCNNode(geometry: stone)
                node.scale = SCNVector3(0.42, 0.045, 0.28)
                node.position = SCNVector3(Float(lane) * 2.4 + Float((row % 2) - 1) * 0.25, -0.012, -Float(row) * Float(length) / 7 + Float(length) / 2)
                root.addChildNode(node)
            }
        }

        for x in [-1.2, 1.2] {
            let divider = SCNBox(width: 0.035, height: 0.012, length: length, chamferRadius: 0)
            divider.firstMaterial = material(UIColor(red: 0.84, green: 0.68, blue: 0.46, alpha: 1))
            let node = SCNNode(geometry: divider)
            node.position = SCNVector3(Float(x), -0.02, 0)
            root.addChildNode(node)
        }
        for row in 0..<4 {
            let tile = SCNNode(geometry: SCNBox(width: 0.72, height: 0.035, length: 1.05, chamferRadius: 0.1))
            tile.geometry?.materials = [material(UIColor(red: 0.97, green: 0.79, blue: 0.22, alpha: 1), roughness: 0.48, emission: UIColor(red: 0.3, green: 0.18, blue: 0.02, alpha: 1))]
            tile.position = SCNVector3(0, 0.015, Float(row) * -6 - 2)
            root.addChildNode(tile)
            for side in [-1.0, 1.0] {
                let chevron = SCNNode(geometry: SCNBox(width: 0.42, height: 0.04, length: 0.11, chamferRadius: 0.04))
                chevron.geometry?.materials = [material(UIColor(red: 1, green: 0.95, blue: 0.61, alpha: 1))]
                chevron.position = SCNVector3(Float(side * 0.13), 0.045, Float(row) * -6 - 2)
                chevron.eulerAngles.y = Float(side) * -.pi / 4
                root.addChildNode(chevron)
            }
        }

        for side in [-1.0, 1.0] {
            for index in 0..<5 {
                let z = -Float(length) / 2 + Float(index) * Float(length) / 4
                let post = SCNNode(geometry: SCNBox(width: 0.18, height: 1.1, length: 0.18, chamferRadius: 0.025))
                post.geometry?.materials = [material(UIColor(red: 0.39, green: 0.24, blue: 0.13, alpha: 1))]
                post.position = SCNVector3(Float(side * 5.0), 0.47, z)
                root.addChildNode(post)
                let tree = makeTree()
                tree.position = SCNVector3(Float(side * (6.2 + Double(index % 2))), 0, z + 5)
                root.addChildNode(tree)
            }
            for index in 0..<9 {
                let z = -Float(length) / 2 + Float(index) * Float(length) / 8
                let flower = makeFlower(index: index)
                flower.position = SCNVector3(Float(side * (4.25 + Double(index % 3) * 0.35)), 0, z)
                root.addChildNode(flower)
            }
            for index in 0..<2 {
                let mushroom = makeMushroom(color: index == 0
                    ? UIColor(red: 0.91, green: 0.24, blue: 0.24, alpha: 1)
                    : UIColor(red: 0.88, green: 0.34, blue: 0.71, alpha: 1))
                mushroom.position = SCNVector3(Float(side * (7.4 + Double(index))), 0, Float(index * 9 - 8))
                root.addChildNode(mushroom)
            }
            let hill = SCNSphere(radius: 3.8)
            hill.firstMaterial = material(side < 0
                ? UIColor(red: 0.64, green: 0.82, blue: 0.62, alpha: 1)
                : UIColor(red: 0.92, green: 0.75, blue: 0.62, alpha: 1))
            let hillNode = SCNNode(geometry: hill)
            hillNode.scale = SCNVector3(1.8, 0.58, 1.5)
            hillNode.position = SCNVector3(Float(side * 17), 1.1, -Float(length) / 2)
            root.addChildNode(hillNode)
            let rail = SCNBox(width: 0.12, height: 0.12, length: length, chamferRadius: 0.02)
            rail.firstMaterial = material(UIColor(red: 0.43, green: 0.29, blue: 0.17, alpha: 1))
            let railNode = SCNNode(geometry: rail)
            railNode.position = SCNVector3(Float(side * 5.0), 0.72, 0)
            root.addChildNode(railNode)
        }
        return root
    }

    private static func makeFlower(index: Int) -> SCNNode {
        let root = SCNNode()
        let stem = SCNCylinder(radius: 0.025, height: 0.32)
        stem.firstMaterial = material(UIColor(red: 0.16, green: 0.48, blue: 0.19, alpha: 1))
        let stemNode = SCNNode(geometry: stem)
        stemNode.position.y = 0.16
        root.addChildNode(stemNode)
        let colors = [
            UIColor(red: 0.97, green: 0.20, blue: 0.25, alpha: 1),
            UIColor(red: 1, green: 0.45, blue: 0.66, alpha: 1),
            UIColor(red: 1, green: 0.54, blue: 0.15, alpha: 1),
            UIColor(red: 0.57, green: 0.31, blue: 0.91, alpha: 1)
        ]
        let bloom = SCNSphere(radius: 0.105)
        bloom.firstMaterial = material(colors[index % colors.count], roughness: 0.42)
        let bloomNode = SCNNode(geometry: bloom)
        bloomNode.position.y = 0.36
        root.addChildNode(bloomNode)
        return root
    }

    private static func makeMushroom(color: UIColor) -> SCNNode {
        let root = SCNNode()
        let stem = SCNCylinder(radius: 0.16, height: 0.65)
        stem.firstMaterial = material(UIColor(red: 0.98, green: 0.89, blue: 0.67, alpha: 1))
        let stemNode = SCNNode(geometry: stem)
        stemNode.position.y = 0.32
        root.addChildNode(stemNode)
        let cap = SCNSphere(radius: 0.48)
        cap.firstMaterial = material(color, roughness: 0.35)
        let capNode = SCNNode(geometry: cap)
        capNode.scale = SCNVector3(1.2, 0.58, 1.05)
        capNode.position.y = 0.72
        root.addChildNode(capNode)
        for spot in [SCNVector3(-0.2, 0.84, 0.25), SCNVector3(0.16, 0.86, 0.3), SCNVector3(0, 0.93, -0.12)] {
            root.addChildNode(sphere(0.075, UIColor(white: 1, alpha: 0.92), at: spot))
        }
        return root
    }

    private static func makeTree() -> SCNNode {
        let root = SCNNode()
        let trunk = SCNCylinder(radius: 0.15, height: 2.1)
        trunk.firstMaterial = material(UIColor(red: 0.37, green: 0.24, blue: 0.13, alpha: 1))
        let trunkNode = SCNNode(geometry: trunk)
        trunkNode.position.y = 1
        root.addChildNode(trunkNode)
        for (height, radius) in [(2.15, 1.35), (2.55, 1.05), (2.85, 0.72)] {
            let crown = SCNSphere(radius: CGFloat(radius))
            crown.firstMaterial = material(UIColor(red: 0.28, green: 0.48, blue: 0.19, alpha: 1))
            let node = SCNNode(geometry: crown)
            node.scale = SCNVector3(1.35, 0.42, 0.85)
            node.position = SCNVector3(0, Float(height), 0)
            root.addChildNode(node)
        }
        return root
    }
}
