import SceneKit
import UIKit

enum NodeFactory {
    private static let foodIconCache = Dictionary(uniqueKeysWithValues: FoodType.allCases.map { ($0, renderFoodIcon($0)) })
    private static let foodBubbleCache = Dictionary(uniqueKeysWithValues: FoodType.allCases.map { ($0, renderFoodBubbleImage($0)) })
    private static let zebraStripeTexture = makeZebraStripeTexture()
    private static let cowSpotTexture = makeCowSpotTexture()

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

    static func makeSkyGradient(for season: Season = .spring) -> UIImage {
        let size = CGSize(width: 8, height: 512)
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { context in
            let palette: [UIColor]
            switch season {
            case .spring:
                palette = [
                    UIColor(red: 0.22, green: 0.74, blue: 0.97, alpha: 1),
                    UIColor(red: 0.48, green: 0.83, blue: 0.98, alpha: 1),
                    UIColor(red: 0.83, green: 0.94, blue: 0.84, alpha: 1)
                ]
            case .summer:
                palette = [
                    UIColor(red: 0.17, green: 0.58, blue: 0.91, alpha: 1),
                    UIColor(red: 0.35, green: 0.76, blue: 0.96, alpha: 1),
                    UIColor(red: 1, green: 0.91, blue: 0.59, alpha: 1)
                ]
            case .autumn:
                palette = [
                    UIColor(red: 0.94, green: 0.48, blue: 0.27, alpha: 1),
                    UIColor(red: 0.98, green: 0.68, blue: 0.38, alpha: 1),
                    UIColor(red: 1, green: 0.86, blue: 0.65, alpha: 1)
                ]
            case .winter:
                palette = [
                    UIColor(red: 0.55, green: 0.76, blue: 0.94, alpha: 1),
                    UIColor(red: 0.78, green: 0.89, blue: 0.98, alpha: 1),
                    UIColor(red: 0.93, green: 0.97, blue: 1, alpha: 1)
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
        let headNode = SCNNode()
        headNode.name = "headNode"
        headNode.position = SCNVector3(0, 1.91, 0)
        headNode.addChildNode(sphere(0.35, skin))
        headNode.addChildNode(makeSafariHat())
        root.addChildNode(headNode)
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

    private static func makeSafariHat() -> SCNNode {
        let root = SCNNode()
        root.name = "defaultHat"
        root.position.y = 0.28
        root.eulerAngles.x = -0.11
        let leather = UIColor(red: 0.43, green: 0.57, blue: 0.30, alpha: 1)
        let brim = sphere(0.56, leather)
        brim.scale = SCNVector3(1, 0.13, 0.82)
        root.addChildNode(brim)
        let edge = SCNNode(geometry: SCNTorus(ringRadius: 0.51, pipeRadius: 0.035))
        edge.geometry?.materials = [material(UIColor(red: 0.32, green: 0.44, blue: 0.23, alpha: 1))]
        edge.eulerAngles.x = .pi / 2
        edge.position.y = 0.015
        root.addChildNode(edge)
        let crown = sphere(0.35, UIColor(red: 0.51, green: 0.65, blue: 0.36, alpha: 1), at: SCNVector3(0, 0.2, -0.015))
        crown.scale = SCNVector3(1.05, 0.72, 0.82)
        root.addChildNode(crown)
        let band = SCNNode(geometry: SCNCylinder(radius: 0.31, height: 0.065))
        band.geometry?.materials = [material(UIColor(red: 0.25, green: 0.14, blue: 0.08, alpha: 1))]
        band.position.y = 0.105
        root.addChildNode(band)
        let buckle = box(SCNVector3(0.13, 0.09, 0.035), UIColor(red: 0.85, green: 0.59, blue: 0.18, alpha: 1), at: SCNVector3(0.18, 0.105, 0.29))
        root.addChildNode(buckle)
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
            let base = SCNCylinder(radius: 0.33, height: 0.1)
            base.firstMaterial = material(gold, roughness: 0.28, emission: UIColor(red: 0.35, green: 0.2, blue: 0.02, alpha: 1))
            let baseNode = SCNNode(geometry: base)
            baseNode.position.y = 0.02
            root.addChildNode(baseNode)
            for index in 0..<5 {
                let point = SCNCone(topRadius: 0.012, bottomRadius: 0.082, height: 0.28)
                point.firstMaterial = material(gold, roughness: 0.28)
                let node = SCNNode(geometry: point)
                node.position = SCNVector3(Float(index - 2) * 0.13, 0.17, 0)
                root.addChildNode(node)
            }
            for (index, jewelColor) in [UIColor.systemRed, .systemBlue, .systemGreen].enumerated() {
                root.addChildNode(sphere(0.047, jewelColor, at: SCNVector3(Float(index - 1) * 0.2, 0.02, 0.355), roughness: 0.2))
            }
        case .chef:
            let white = UIColor(red: 1, green: 0.98, blue: 0.9, alpha: 1)
            let brim = SCNCylinder(radius: 0.33, height: 0.09)
            brim.firstMaterial = material(white)
            let bandNode = SCNNode(geometry: brim)
            bandNode.position.y = 0.01
            root.addChildNode(bandNode)
            for index in 0..<12 {
                let angle = Float(index) * .pi / 6
                let pleat = sphere(0.055, UIColor(red: 0.86, green: 0.87, blue: 0.83, alpha: 1))
                pleat.position = SCNVector3(cos(angle) * 0.31, 0.04, sin(angle) * 0.31)
                pleat.scale = SCNVector3(0.45, 1.2, 0.45)
                root.addChildNode(pleat)
            }
            for index in 0..<5 {
                let puff = sphere(0.18, white)
                puff.position = SCNVector3(Float(index - 2) * 0.12, 0.18, 0)
                root.addChildNode(puff)
            }
        case .space:
            let helmet = SCNSphere(radius: 0.41)
            helmet.firstMaterial = material(
                UIColor(red: 0.62, green: 0.9, blue: 1, alpha: 0.55),
                roughness: 0.18,
                emission: UIColor(red: 0.13, green: 0.48, blue: 0.72, alpha: 0.24)
            )
            let dome = SCNNode(geometry: helmet)
            dome.scale = SCNVector3(1, 0.94, 0.9)
            dome.position.y = 0.13
            root.addChildNode(dome)
            let rim = SCNTorus(ringRadius: 0.36, pipeRadius: 0.045)
            rim.firstMaterial = material(UIColor(red: 0.93, green: 0.96, blue: 1, alpha: 1), roughness: 0.25)
            let rimNode = SCNNode(geometry: rim)
            rimNode.eulerAngles.x = .pi / 2
            rimNode.position.y = -0.12
            root.addChildNode(rimNode)
            root.addChildNode(sphere(0.065, .systemCyan, at: SCNVector3(0.3, 0.08, -0.2)))
        }
        root.position.y = 0.28
        root.eulerAngles.x = -0.11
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

    static func makeSeasonProps(_ season: Season) -> SCNNode {
        let root = SCNNode()
        root.name = "seasonProps"
        for side in [-1.0, 1.0] {
            for index in 0..<3 {
                let z = Float(index) * -8 - 7
                let x = Float(side) * 7.3
                switch season {
                case .spring:
                    let tree = makeSpringTree()
                    tree.position = SCNVector3(x, 0, z)
                    root.addChildNode(tree)
                    for flowerIndex in 0..<3 {
                        let flower = makeFlower(index: index + flowerIndex)
                        flower.position = SCNVector3(x - Float(side) * (1.1 + Float(flowerIndex) * 0.5), 0, z - Float(flowerIndex) * 0.7)
                        root.addChildNode(flower)
                    }
                case .summer:
                    let palm = makePalm()
                    palm.position = SCNVector3(x, 0, z)
                    root.addChildNode(palm)
                    let sunflower = makeSunflower()
                    sunflower.position = SCNVector3(x - Float(side) * 1.25, 0, z - 1.1)
                    root.addChildNode(sunflower)
                    if index == 1 {
                        let butterfly = makeButterfly()
                        butterfly.position = SCNVector3(x - Float(side) * 1.2, 1.8, z)
                        butterfly.runAction(.repeatForever(.sequence([
                            .moveBy(x: 0.35, y: 0.2, z: 0, duration: 0.5),
                            .moveBy(x: -0.35, y: -0.2, z: 0, duration: 0.5)
                        ])))
                        root.addChildNode(butterfly)
                    }
                case .autumn:
                    let tree = makeAutumnTree(index: index)
                    tree.position = SCNVector3(x, 0, z)
                    root.addChildNode(tree)
                    for pumpkinIndex in 0..<2 {
                        let pumpkin = makePumpkin()
                        pumpkin.position = SCNVector3(x - Float(side) * (1.1 + Float(pumpkinIndex) * 0.45), 0, z - Float(pumpkinIndex) * 0.7)
                        root.addChildNode(pumpkin)
                    }
                case .winter:
                    let pine = makeFrostedPine()
                    pine.position = SCNVector3(x, 0, z)
                    root.addChildNode(pine)
                    for snowballIndex in 0..<3 {
                        let snowball = sphere(0.22 - CGFloat(snowballIndex) * 0.025, UIColor(white: 0.96, alpha: 1), at: SCNVector3(x - Float(side) * (1.0 + Float(snowballIndex) * 0.35), 0.2, z - Float(snowballIndex) * 0.5))
                        root.addChildNode(snowball)
                    }
                }
            }
        }
        let particles = SCNParticleSystem()
        particles.birthRate = season == .winter ? 22 : 12
        particles.particleLifeSpan = 4
        particles.particleLifeSpanVariation = 1
        particles.particleSize = season == .winter ? 0.075 : 0.11
        particles.particleSizeVariation = 0.06
        particles.particleColor = season.particleColor
        particles.particleColorVariation = SCNVector4(0.12, 0.12, 0.12, 0)
        particles.particleImage = makeParticleImage(for: season)
        particles.particleVelocity = 0.55
        particles.particleVelocityVariation = 0.45
        particles.particleAngularVelocity = 1.5
        particles.particleAngularVelocityVariation = 2
        particles.acceleration = SCNVector3(0, -0.55, 0)
        particles.isAffectedByGravity = true
        particles.emitterShape = SCNBox(width: 18, height: 0.1, length: 28, chamferRadius: 0)
        particles.spreadingAngle = 14
        let emitter = SCNNode()
        emitter.position.y = 6.5
        emitter.addParticleSystem(particles)
        root.addChildNode(emitter)
        root.opacity = 0
        root.runAction(.fadeIn(duration: 1.1))
        return root
    }

    private static func makeSpringTree() -> SCNNode {
        let root = SCNNode()
        let trunk = SCNCylinder(radius: 0.17, height: 2.35)
        trunk.firstMaterial = material(UIColor(red: 0.43, green: 0.27, blue: 0.16, alpha: 1))
        let trunkNode = SCNNode(geometry: trunk)
        trunkNode.position.y = 1.1
        root.addChildNode(trunkNode)
        let blossomColors: [UIColor] = [
            UIColor(red: 1, green: 0.63, blue: 0.74, alpha: 1),
            UIColor(red: 1, green: 0.82, blue: 0.42, alpha: 1),
            UIColor(red: 1, green: 0.78, blue: 0.84, alpha: 1)
        ]
        for index in 0..<9 {
            let crown = sphere(index.isMultiple(of: 3) ? 0.76 : 0.64, blossomColors[index % blossomColors.count], at: SCNVector3(Float(index % 3 - 1) * 0.62, 2.2 + Float(index / 3) * 0.45, Float((index % 2)) * 0.45))
            crown.scale = SCNVector3(1.15, 0.78, 0.92)
            root.addChildNode(crown)
        }
        return root
    }

    private static func makePalm() -> SCNNode {
        let root = SCNNode()
        let trunk = SCNCylinder(radius: 0.2, height: 3.2)
        trunk.firstMaterial = material(UIColor(red: 0.44, green: 0.29, blue: 0.13, alpha: 1))
        let trunkNode = SCNNode(geometry: trunk)
        trunkNode.position.y = 1.55
        root.addChildNode(trunkNode)
        for index in 0..<7 {
            let leaf = SCNCone(topRadius: 0.02, bottomRadius: 0.18, height: 2.1)
            leaf.firstMaterial = material(UIColor(red: 0.08, green: index.isMultiple(of: 2) ? 0.5 : 0.62, blue: 0.26, alpha: 1))
            let leafNode = SCNNode(geometry: leaf)
            let angle = Double(index) * .pi / 3.5
            leafNode.position = SCNVector3(Float(cos(angle)) * 0.62, 3.05, Float(sin(angle)) * 0.62)
            leafNode.eulerAngles.z = Float(cos(angle)) * 0.8
            root.addChildNode(leafNode)
        }
        return root
    }

    private static func makeSunflower() -> SCNNode {
        let root = SCNNode()
        let stem = SCNCylinder(radius: 0.06, height: 1.55)
        stem.firstMaterial = material(UIColor(red: 0.16, green: 0.48, blue: 0.19, alpha: 1))
        let stemNode = SCNNode(geometry: stem)
        stemNode.position.y = 0.75
        root.addChildNode(stemNode)
        for index in 0..<10 {
            let angle = Float(index) * .pi / 5
            let petal = sphere(0.14, UIColor(red: 1, green: 0.78, blue: 0.08, alpha: 1), at: SCNVector3(cos(angle) * 0.22, 1.62 + sin(angle) * 0.22, 0))
            petal.scale = SCNVector3(0.65, 1.3, 0.45)
            petal.eulerAngles.z = -angle
            root.addChildNode(petal)
        }
        root.addChildNode(sphere(0.19, UIColor(red: 0.36, green: 0.2, blue: 0.08, alpha: 1), at: SCNVector3(0, 1.62, 0.08)))
        return root
    }

    private static func makeButterfly() -> SCNNode {
        let root = SCNNode()
        root.addChildNode(capsule(0.025, 0.3, UIColor(red: 0.18, green: 0.16, blue: 0.22, alpha: 1), at: SCNVector3(0, 0, 0)))
        for side in [-1.0, 1.0] {
            let wing = sphere(0.16, side < 0 ? .systemPink : .systemCyan, at: SCNVector3(Float(side * 0.13), 0.04, 0))
            wing.scale = SCNVector3(0.9, 0.75, 0.25)
            root.addChildNode(wing)
            let wingUp = SCNAction.rotateTo(x: 0, y: 0, z: CGFloat(side) * 0.45, duration: 0.18)
            let wingDown = SCNAction.rotateTo(x: 0, y: 0, z: CGFloat(side) * -0.45, duration: 0.18)
            wing.runAction(SCNAction.repeatForever(.sequence([wingUp, wingDown])))
        }
        return root
    }

    private static func makeAutumnTree(index: Int) -> SCNNode {
        let root = SCNNode()
        let trunk = SCNCylinder(radius: 0.16, height: 2.2)
        trunk.firstMaterial = material(UIColor(red: 0.35, green: 0.22, blue: 0.13, alpha: 1))
        let trunkNode = SCNNode(geometry: trunk)
        trunkNode.position.y = 1.05
        root.addChildNode(trunkNode)
        let colors = [
            UIColor(red: 0.83, green: 0.25, blue: 0.12, alpha: 1),
            UIColor(red: 0.95, green: 0.49, blue: 0.12, alpha: 1),
            UIColor(red: 0.72, green: 0.36, blue: 0.12, alpha: 1)
        ]
        for puff in 0..<7 {
            let crown = sphere(puff.isMultiple(of: 2) ? 0.78 : 0.62, colors[(puff + index) % colors.count], at: SCNVector3(Float(puff % 3 - 1) * 0.65, 2.05 + Float(puff / 3) * 0.47, Float(puff % 2) * 0.38))
            crown.scale = SCNVector3(1.1, 0.8, 0.95)
            root.addChildNode(crown)
        }
        return root
    }

    private static func makePumpkin() -> SCNNode {
        let root = SCNNode()
        let body = sphere(0.36, UIColor(red: 1, green: 0.38, blue: 0.08, alpha: 1))
        body.scale = SCNVector3(1, 0.78, 0.9)
        root.addChildNode(body)
        let stem = SCNCylinder(radius: 0.055, height: 0.18)
        stem.firstMaterial = material(UIColor(red: 0.25, green: 0.39, blue: 0.14, alpha: 1))
        let stemNode = SCNNode(geometry: stem)
        stemNode.position.y = 0.31
        root.addChildNode(stemNode)
        return root
    }

    private static func makeFrostedPine() -> SCNNode {
        let root = SCNNode()
        let trunk = SCNCylinder(radius: 0.13, height: 2.3)
        trunk.firstMaterial = material(UIColor(red: 0.34, green: 0.27, blue: 0.22, alpha: 1))
        let trunkNode = SCNNode(geometry: trunk)
        trunkNode.position.y = 1.1
        root.addChildNode(trunkNode)
        for index in 0..<4 {
            let height = CGFloat(2.1 - Double(index) * 0.38)
            let layer = SCNCone(topRadius: 0.02, bottomRadius: 0.83 - CGFloat(index) * 0.13, height: height)
            layer.firstMaterial = material(UIColor(red: 0.16, green: 0.39, blue: 0.34, alpha: 1))
            let node = SCNNode(geometry: layer)
            node.position.y = 1.55 + Float(index) * 0.47
            root.addChildNode(node)
            let snow = SCNSphere(radius: CGFloat(0.58 - Double(index) * 0.09))
            snow.firstMaterial = material(UIColor(red: 0.94, green: 0.98, blue: 1, alpha: 1))
            let cap = SCNNode(geometry: snow)
            cap.scale = SCNVector3(1.05, 0.24, 1.05)
            cap.position.y = node.position.y + Float(height) * 0.28
            root.addChildNode(cap)
        }
        return root
    }

    private static func makeParticleImage(for season: Season) -> UIImage {
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 24, height: 24))
        return renderer.image { context in
            let rect = CGRect(x: -8, y: -8, width: 16, height: 16)
            season.particleColor.setFill()
            context.cgContext.translateBy(x: 12, y: 12)
            if season == .winter {
                context.cgContext.fillEllipse(in: rect)
            } else {
                let petal = UIBezierPath(ovalIn: rect)
                petal.apply(CGAffineTransform(rotationAngle: .pi / 4))
                petal.fill()
            }
        }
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
            makeZebra(into: root)
        case .panda:
            makePanda(into: root)
        case .cow:
            makeCow(into: root)
        case .sheep:
            makeSheep(into: root)
        case .cat:
            makeCat(into: root)
        case .dog:
            makeDog(into: root)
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

    private static func makeZebra(into root: SCNNode) {
        let cream = UIColor(red: 0.98, green: 0.96, blue: 0.89, alpha: 1)
        let charcoal = UIColor(red: 0.10, green: 0.12, blue: 0.14, alpha: 1)
        let torso = sphere(0.7, cream, at: SCNVector3(0, 0.93, -0.02))
        torso.scale = SCNVector3(1, 0.78, 1.28)
        torso.geometry?.firstMaterial?.diffuse.contents = zebraStripeTexture
        root.addChildNode(torso)

        let neck = capsule(0.29, 1.08, cream, at: SCNVector3(0, 1.56, 0.36))
        neck.eulerAngles.x = 0.34
        neck.geometry?.firstMaterial?.diffuse.contents = zebraStripeTexture
        root.addChildNode(neck)
        let head = sphere(0.34, cream, at: SCNVector3(0, 2.03, 0.56))
        head.scale = SCNVector3(0.82, 0.9, 1.25)
        root.addChildNode(head)
        let muzzle = capsule(0.19, 0.48, UIColor(red: 0.34, green: 0.36, blue: 0.37, alpha: 1), at: SCNVector3(0, 1.91, 0.89))
        muzzle.eulerAngles.x = .pi / 2
        muzzle.scale = SCNVector3(1, 0.92, 0.72)
        root.addChildNode(muzzle)
        root.addChildNode(sphere(0.075, charcoal, at: SCNVector3(-0.09, 1.96, 1.025)))
        root.addChildNode(sphere(0.075, charcoal, at: SCNVector3(0.09, 1.96, 1.025)))
        addEyes(to: root, y: 2.09, z: 0.82)

        for side in [-1.0, 1.0] {
            let ear = SCNNode(geometry: SCNCone(topRadius: 0.015, bottomRadius: 0.11, height: 0.42))
            ear.geometry?.materials = [material(charcoal)]
            ear.position = SCNVector3(Float(side * 0.23), 2.38, 0.38)
            ear.eulerAngles.z = Float(side) * -0.22
            root.addChildNode(ear)
            root.addChildNode(sphere(0.06, charcoal, at: SCNVector3(Float(side * 0.23), 2.51, 0.38)))
        }

        for index in 0..<7 {
            let maneColor = index.isMultiple(of: 2) ? charcoal : cream
            let spike = SCNNode(geometry: SCNCone(topRadius: 0.015, bottomRadius: 0.105, height: 0.24))
            spike.geometry?.materials = [material(maneColor)]
            spike.position = SCNVector3(0, 1.46 + Float(index) * 0.105, 0.63 - Float(index) * 0.045)
            spike.eulerAngles.x = -.pi / 7
            root.addChildNode(spike)
        }

        for z in [-0.76, -0.48, -0.19, 0.12, 0.42, 0.69] {
            let stripe = SCNNode(geometry: SCNTorus(ringRadius: 0.52, pipeRadius: 0.052))
            stripe.geometry?.materials = [material(charcoal)]
            stripe.scale = SCNVector3(1, 0.78, 1)
            stripe.position = SCNVector3(0, 0.94, Float(z))
            root.addChildNode(stripe)
        }
        for y in [1.32, 1.55, 1.78, 1.98] {
            let stripe = SCNNode(geometry: SCNTorus(ringRadius: 0.255, pipeRadius: 0.045))
            stripe.geometry?.materials = [material(charcoal)]
            stripe.position = SCNVector3(0, Float(y), 0.38)
            stripe.eulerAngles.x = .pi / 2
            root.addChildNode(stripe)
        }
        for side in [-1.0, 1.0] {
            for z in [-0.48, 0.43] {
                let leg = capsule(0.105, 0.72, cream, at: SCNVector3(Float(side * 0.42), 0.43, Float(z)))
                leg.name = "animalLeg"
                leg.geometry?.firstMaterial?.diffuse.contents = zebraStripeTexture
                root.addChildNode(leg)
                for y in [0.35, 0.53, 0.69] {
                    let ring = SCNNode(geometry: SCNTorus(ringRadius: 0.105, pipeRadius: 0.027))
                    ring.geometry?.materials = [material(charcoal)]
                    ring.position = SCNVector3(Float(side * 0.42), Float(y), Float(z))
                    ring.eulerAngles.x = .pi / 2
                    root.addChildNode(ring)
                }
                root.addChildNode(box(SCNVector3(0.22, 0.15, 0.27), charcoal, at: SCNVector3(Float(side * 0.42), 0.1, Float(z + 0.015))))
            }
        }
        let tail = capsule(0.055, 0.67, charcoal, at: SCNVector3(0, 0.91, -0.83))
        tail.eulerAngles.x = 0.6
        tail.runAction(.repeatForever(.sequence([.rotateBy(x: 0, y: 0, z: 0.32, duration: 0.55), .rotateBy(x: 0, y: 0, z: -0.64, duration: 0.55), .rotateBy(x: 0, y: 0, z: 0.32, duration: 0.55)])))
        root.addChildNode(tail)
        root.addChildNode(sphere(0.13, charcoal, at: SCNVector3(0, 1.19, -0.91)))
    }

    private static func makePanda(into root: SCNNode) {
        let black = UIColor(red: 0.08, green: 0.10, blue: 0.12, alpha: 1)
        let cream = UIColor(red: 1, green: 0.975, blue: 0.91, alpha: 1)
        let belly = sphere(0.76, cream, at: SCNVector3(0, 0.99, -0.02))
        belly.scale = SCNVector3(1, 0.93, 1.06)
        root.addChildNode(belly)
        let saddle = sphere(0.64, black, at: SCNVector3(0, 1.36, -0.02))
        saddle.scale = SCNVector3(1.13, 0.48, 0.9)
        root.addChildNode(saddle)
        let head = sphere(0.53, cream, at: SCNVector3(0, 1.88, 0.18))
        head.scale = SCNVector3(1.04, 0.98, 0.92)
        root.addChildNode(head)

        for side in [-1.0, 1.0] {
            let ear = sphere(0.22, black, at: SCNVector3(Float(side * 0.41), 2.27, 0.12), roughness: 0.28)
            ear.scale = SCNVector3(1, 0.98, 0.72)
            root.addChildNode(ear)
            let patch = sphere(0.18, black, at: SCNVector3(Float(side * 0.19), 1.95, 0.62), roughness: 0.34)
            patch.scale = SCNVector3(0.76, 1.43, 0.42)
            patch.eulerAngles.z = Float(side) * -0.24
            root.addChildNode(patch)
            let eye = sphere(0.078, .black, at: SCNVector3(Float(side * 0.17), 1.96, 0.705), roughness: 0.12)
            root.addChildNode(eye)
            root.addChildNode(sphere(0.025, .white, at: SCNVector3(Float(side * 0.17 - 0.022), 1.99, 0.771), roughness: 0.1))
            let arm = capsule(0.23, 0.68, black, at: SCNVector3(Float(side * 0.66), 1.08, 0.13))
            arm.eulerAngles.z = Float(side) * -0.22
            root.addChildNode(arm)
            let paw = sphere(0.27, black, at: SCNVector3(Float(side * 0.7), 0.69, 0.28))
            paw.scale = SCNVector3(1.05, 0.75, 1.18)
            root.addChildNode(paw)
            for z in [-0.38, 0.38] {
                let leg = capsule(0.25, 0.55, black, at: SCNVector3(Float(side * 0.43), 0.39, Float(z)))
                leg.name = "animalLeg"
                root.addChildNode(leg)
                root.addChildNode(sphere(0.29, black, at: SCNVector3(Float(side * 0.43), 0.13, Float(z + 0.15))))
            }
        }
        root.addChildNode(sphere(0.28, cream, at: SCNVector3(0, 1.63, 0.62)))
        root.addChildNode(sphere(0.085, black, at: SCNVector3(0, 1.73, 0.86), roughness: 0.22))
        for side in [-1.0, 1.0] {
            let smile = capsule(0.018, 0.16, black, at: SCNVector3(Float(side * 0.075), 1.54, 0.84))
            smile.eulerAngles.z = Float(side) * -0.58
            root.addChildNode(smile)
        }
        root.addChildNode(sphere(0.13, cream, at: SCNVector3(0, 0.89, -0.78)))
    }

    private static func makeCow(into root: SCNNode) {
        let cream = UIColor(red: 0.97, green: 0.94, blue: 0.86, alpha: 1)
        let black = UIColor(red: 0.12, green: 0.13, blue: 0.14, alpha: 1)
        let body = sphere(0.7, cream, at: SCNVector3(0, 1.0, 0))
        body.scale = SCNVector3(1.13, 0.81, 1.28)
        body.geometry?.firstMaterial?.diffuse.contents = cowSpotTexture
        root.addChildNode(body)
        for (x, y, z, sx, sy, sz) in [
            (-0.62, 1.28, 0.02, 0.32, 0.29, 0.18),
            (0.63, 0.87, 0.14, 0.28, 0.23, 0.16),
            (-0.52, 0.92, -0.63, 0.25, 0.2, 0.13),
            (0.5, 1.3, -0.56, 0.31, 0.25, 0.14)
        ] {
            let spot = sphere(1, black, at: SCNVector3(Float(x), Float(y), Float(z)))
            spot.scale = SCNVector3(Float(sx), Float(sy), Float(sz))
            root.addChildNode(spot)
        }
        root.addChildNode(capsule(0.24, 0.74, cream, at: SCNVector3(0, 1.55, 0.38)))
        root.addChildNode(sphere(0.38, cream, at: SCNVector3(0, 1.93, 0.49)))
        for side in [-1.0, 1.0] {
            let ear = sphere(0.2, UIColor(red: 0.89, green: 0.78, blue: 0.72, alpha: 1), at: SCNVector3(Float(side * 0.53), 1.93, 0.36))
            ear.scale = SCNVector3(1.35, 0.5, 0.7)
            ear.eulerAngles.z = Float(side) * -0.28
            root.addChildNode(ear)
            let hornBase = capsule(0.075, 0.23, UIColor(red: 0.87, green: 0.82, blue: 0.69, alpha: 1), at: SCNVector3(Float(side * 0.25), 2.2, 0.34))
            hornBase.eulerAngles.z = Float(side) * -0.16
            root.addChildNode(hornBase)
            let hornTip = capsule(0.045, 0.2, UIColor(red: 0.87, green: 0.82, blue: 0.69, alpha: 1), at: SCNVector3(Float(side * 0.31), 2.36, 0.34))
            hornTip.eulerAngles.z = Float(side) * 0.55
            root.addChildNode(hornTip)
        }
        addEyes(to: root, y: 2.0, z: 0.81)
        let muzzle = sphere(0.29, UIColor(red: 0.96, green: 0.63, blue: 0.65, alpha: 1), at: SCNVector3(0, 1.77, 0.83))
        muzzle.scale = SCNVector3(1.28, 0.68, 0.52)
        root.addChildNode(muzzle)
        for side in [-1.0, 1.0] {
            root.addChildNode(sphere(0.035, UIColor(red: 0.44, green: 0.22, blue: 0.23, alpha: 1), at: SCNVector3(Float(side * 0.13), 1.79, 0.98)))
        }
        for side in [-1.0, 1.0] {
            for z in [-0.49, 0.49] {
                let leg = capsule(0.12, 0.68, cream, at: SCNVector3(Float(side * 0.43), 0.42, Float(z)))
                leg.name = "animalLeg"
                root.addChildNode(leg)
                root.addChildNode(box(SCNVector3(0.24, 0.15, 0.27), black, at: SCNVector3(Float(side * 0.43), 0.1, Float(z + 0.015))))
            }
        }
        let udder = sphere(0.2, UIColor(red: 0.88, green: 0.48, blue: 0.56, alpha: 1), at: SCNVector3(0, 0.48, -0.12))
        udder.scale = SCNVector3(1, 0.7, 0.9)
        root.addChildNode(udder)
        for side in [-1.0, 1.0] {
            for z in [-0.2, 0.0] {
                root.addChildNode(capsule(0.035, 0.17, UIColor(red: 0.86, green: 0.43, blue: 0.51, alpha: 1), at: SCNVector3(Float(side * 0.09), 0.38, Float(z))))
            }
        }
        let tail = capsule(0.045, 0.58, cream, at: SCNVector3(0, 0.99, -0.9))
        tail.eulerAngles.x = 0.55
        root.addChildNode(tail)
        root.addChildNode(sphere(0.13, black, at: SCNVector3(0, 1.23, -1.0)))
    }

    private static func makeSheep(into root: SCNNode) {
        let wool = UIColor(red: 0.97, green: 0.94, blue: 0.85, alpha: 1)
        let charcoal = UIColor(red: 0.18, green: 0.19, blue: 0.20, alpha: 1)
        let body = sphere(0.62, wool, at: SCNVector3(0, 1.05, -0.02))
        body.scale = SCNVector3(1.12, 0.9, 1.25)
        root.addChildNode(body)
        for y in [0.76, 1.08, 1.38] {
            for index in 0..<7 {
                let angle = Double(index) * .pi / 3.5
                let puff = sphere(0.25, wool, at: SCNVector3(Float(cos(angle) * 0.48), Float(y), Float(sin(angle) * 0.67)))
                puff.scale = SCNVector3(1, 0.93, 0.9)
                root.addChildNode(puff)
            }
        }
        for side in [-1.0, 1.0] {
            root.addChildNode(sphere(0.29, wool, at: SCNVector3(Float(side * 0.28), 1.65, 0.36)))
        }
        for (x, y, z) in [(-0.2, 1.99, 0.31), (0, 2.06, 0.39), (0.2, 1.99, 0.31)] {
            root.addChildNode(sphere(0.2, wool, at: SCNVector3(Float(x), Float(y), Float(z))))
        }
        let face = sphere(0.31, charcoal, at: SCNVector3(0, 1.69, 0.51))
        face.scale = SCNVector3(0.88, 1.18, 0.9)
        root.addChildNode(face)
        for side in [-1.0, 1.0] {
            let ear = sphere(0.22, charcoal, at: SCNVector3(Float(side * 0.48), 1.73, 0.39))
            ear.scale = SCNVector3(1.25, 0.48, 0.54)
            ear.eulerAngles.z = Float(side) * -0.18
            root.addChildNode(ear)
        }
        addEyes(to: root, y: 1.78, z: 0.77)
        root.addChildNode(sphere(0.085, UIColor(red: 0.94, green: 0.52, blue: 0.57, alpha: 1), at: SCNVector3(0, 1.56, 0.78)))
        for side in [-1.0, 1.0] {
            for z in [-0.43, 0.43] {
                let leg = capsule(0.075, 0.72, charcoal, at: SCNVector3(Float(side * 0.38), 0.4, Float(z)))
                leg.name = "animalLeg"
                root.addChildNode(leg)
                root.addChildNode(box(SCNVector3(0.17, 0.11, 0.2), charcoal, at: SCNVector3(Float(side * 0.38), 0.075, Float(z + 0.015))))
            }
        }
    }

    private static func makeCat(into root: SCNNode) {
        let orange = UIColor(red: 0.86, green: 0.39, blue: 0.15, alpha: 1)
        let cream = UIColor(red: 0.97, green: 0.87, blue: 0.68, alpha: 1)
        let body = sphere(0.48, orange, at: SCNVector3(0, 0.93, -0.03))
        body.scale = SCNVector3(0.86, 0.88, 1.35)
        root.addChildNode(body)
        let chest = sphere(0.34, cream, at: SCNVector3(0, 1.06, 0.36))
        chest.scale = SCNVector3(0.82, 1.12, 0.52)
        root.addChildNode(chest)
        let head = sphere(0.4, orange, at: SCNVector3(0, 1.72, 0.43))
        root.addChildNode(head)
        for side in [-1.0, 1.0] {
            let ear = SCNNode(geometry: SCNCone(topRadius: 0.012, bottomRadius: 0.19, height: 0.46))
            ear.geometry?.materials = [material(orange)]
            ear.position = SCNVector3(Float(side * 0.27), 2.08, 0.39)
            ear.eulerAngles.z = Float(side) * -0.18
            root.addChildNode(ear)
            let inner = SCNNode(geometry: SCNCone(topRadius: 0.008, bottomRadius: 0.105, height: 0.31))
            inner.geometry?.materials = [material(UIColor(red: 0.96, green: 0.55, blue: 0.58, alpha: 1))]
            inner.position = SCNVector3(Float(side * 0.27), 2.08, 0.47)
            inner.eulerAngles.z = Float(side) * -0.18
            root.addChildNode(inner)
            root.addChildNode(sphere(0.065, UIColor(red: 0.44, green: 0.62, blue: 0.2, alpha: 1), at: SCNVector3(Float(side * 0.15), 1.77, 0.79)))
            root.addChildNode(sphere(0.025, .black, at: SCNVector3(Float(side * 0.15), 1.77, 0.85)))
            for whisker in 0..<3 {
                let line = capsule(0.012, 0.42, UIColor(white: 0.97, alpha: 1), at: SCNVector3(Float(side) * 0.25, 1.61 - Float(whisker) * 0.055, 0.75))
                line.eulerAngles.z = Float(side) * (0.13 + Float(whisker) * 0.17)
                line.eulerAngles.x = .pi / 2
                root.addChildNode(line)
            }
            for stripe in 0..<2 {
                let mark = capsule(0.025, 0.26, UIColor(red: 0.35, green: 0.17, blue: 0.09, alpha: 1), at: SCNVector3(Float(side) * (0.22 + Float(stripe) * 0.06), 1.91, 0.67))
                mark.eulerAngles.z = Float(side) * 0.45
                root.addChildNode(mark)
            }
        }
        for side in [-1.0, 1.0] {
            for z in [-0.38, 0.38] {
                let leg = capsule(0.1, 0.68, orange, at: SCNVector3(Float(side * 0.3), 0.43, Float(z)))
                leg.name = "animalLeg"
                root.addChildNode(leg)
                root.addChildNode(sphere(0.14, cream, at: SCNVector3(Float(side * 0.3), 0.12, Float(z + 0.02))))
            }
        }
        root.addChildNode(sphere(0.19, cream, at: SCNVector3(0, 1.56, 0.76)))
        let nose = SCNNode(geometry: SCNCone(topRadius: 0.005, bottomRadius: 0.07, height: 0.1))
        nose.geometry?.materials = [material(UIColor(red: 0.91, green: 0.42, blue: 0.5, alpha: 1))]
        nose.position = SCNVector3(0, 1.63, 0.91)
        nose.eulerAngles.x = .pi / 2
        root.addChildNode(nose)
        let tail = SCNNode()
        tail.position = SCNVector3(0.14, 0.98, -0.62)
        let tailPoints = [
            SCNVector3(0, 0, 0),
            SCNVector3(0.03, 0.32, -0.2),
            SCNVector3(-0.01, 0.64, -0.32),
            SCNVector3(-0.12, 0.92, -0.34),
            SCNVector3(-0.24, 1.1, -0.23)
        ]
        for index in 0..<(tailPoints.count - 1) {
            let start = tailPoints[index]
            let end = tailPoints[index + 1]
            let deltaY = end.y - start.y
            let deltaZ = end.z - start.z
            let segment = capsule(0.075 - CGFloat(index) * 0.008, CGFloat(hypot(deltaY, deltaZ) + 0.08), index.isMultiple(of: 2) ? orange : cream, at: SCNVector3((start.x + end.x) / 2, (start.y + end.y) / 2, (start.z + end.z) / 2))
            segment.eulerAngles.x = atan2(deltaZ, deltaY)
            tail.addChildNode(segment)
        }
        tail.runAction(.repeatForever(.sequence([.rotateBy(x: 0, y: 0, z: 0.28, duration: 0.48), .rotateBy(x: 0, y: 0, z: -0.56, duration: 0.48), .rotateBy(x: 0, y: 0, z: 0.28, duration: 0.48)])))
        root.addChildNode(tail)
    }

    private static func makeDog(into root: SCNNode) {
        let tan = UIColor(red: 0.78, green: 0.51, blue: 0.25, alpha: 1)
        let cream = UIColor(red: 0.98, green: 0.86, blue: 0.66, alpha: 1)
        let body = sphere(0.6, tan, at: SCNVector3(0, 0.96, -0.02))
        body.scale = SCNVector3(1, 0.82, 1.28)
        root.addChildNode(body)
        let chest = sphere(0.4, cream, at: SCNVector3(0, 1.06, 0.43))
        chest.scale = SCNVector3(0.88, 1.02, 0.58)
        root.addChildNode(chest)
        root.addChildNode(sphere(0.43, tan, at: SCNVector3(0, 1.68, 0.44)))
        let muzzle = sphere(0.26, cream, at: SCNVector3(0, 1.48, 0.78))
        muzzle.scale = SCNVector3(1.15, 0.68, 0.78)
        root.addChildNode(muzzle)
        for side in [-1.0, 1.0] {
            let ear = capsule(0.14, 0.52, UIColor(red: 0.48, green: 0.29, blue: 0.16, alpha: 1), at: SCNVector3(Float(side * 0.39), 1.59, 0.27))
            ear.eulerAngles.z = Float(side) * 0.42
            root.addChildNode(ear)
            root.addChildNode(sphere(0.06, .black, at: SCNVector3(Float(side * 0.16), 1.76, 0.81), roughness: 0.18))
        }
        for side in [-1.0, 1.0] {
            for z in [-0.46, 0.46] {
                let leg = capsule(0.14, 0.68, tan, at: SCNVector3(Float(side * 0.4), 0.42, Float(z)))
                leg.name = "animalLeg"
                root.addChildNode(leg)
                let paw = sphere(0.19, cream, at: SCNVector3(Float(side * 0.4), 0.13, Float(z + 0.03)))
                paw.scale = SCNVector3(1.12, 0.72, 1.25)
                root.addChildNode(paw)
            }
        }
        root.addChildNode(sphere(0.085, .black, at: SCNVector3(0, 1.58, 0.99), roughness: 0.13))
        let tongue = sphere(0.1, UIColor(red: 0.95, green: 0.3, blue: 0.43, alpha: 1), at: SCNVector3(0, 1.34, 0.83))
        tongue.scale = SCNVector3(0.65, 1.25, 0.52)
        root.addChildNode(tongue)
        let collar = SCNNode(geometry: SCNTorus(ringRadius: 0.31, pipeRadius: 0.055))
        collar.geometry?.materials = [material(UIColor(red: 0.75, green: 0.12, blue: 0.16, alpha: 1))]
        collar.position = SCNVector3(0, 1.28, 0.12)
        collar.eulerAngles.x = .pi / 2
        root.addChildNode(collar)
        let tag = SCNNode(geometry: SCNCone(topRadius: 0.02, bottomRadius: 0.075, height: 0.13))
        tag.geometry?.materials = [material(UIColor(red: 0.94, green: 0.68, blue: 0.18, alpha: 1), roughness: 0.25)]
        tag.position = SCNVector3(0, 1.17, 0.43)
        tag.eulerAngles.x = .pi
        root.addChildNode(tag)
        let tail = capsule(0.07, 0.54, tan, at: SCNVector3(0, 1.12, -0.86))
        tail.eulerAngles.x = 0.8
        tail.runAction(.repeatForever(.sequence([.rotateBy(x: 0, y: 0, z: 0.42, duration: 0.25), .rotateBy(x: 0, y: 0, z: -0.84, duration: 0.25), .rotateBy(x: 0, y: 0, z: 0.42, duration: 0.25)])))
        root.addChildNode(tail)
    }

    private static func makeZebraStripeTexture() -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 512, height: 512), format: format)
        return renderer.image { context in
            context.cgContext.setFillColor(UIColor(red: 0.98, green: 0.96, blue: 0.89, alpha: 1).cgColor)
            context.cgContext.fill(CGRect(x: 0, y: 0, width: 512, height: 512))
            let stripe = UIColor(red: 0.08, green: 0.10, blue: 0.12, alpha: 1)
            for index in 0..<12 {
                let x = CGFloat(index) * 48 - 10
                let path = UIBezierPath()
                path.move(to: CGPoint(x: x, y: 0))
                path.addCurve(to: CGPoint(x: x + 24, y: 512), controlPoint1: CGPoint(x: x + 40, y: 155), controlPoint2: CGPoint(x: x - 24, y: 355))
                path.lineWidth = index.isMultiple(of: 3) ? 27 : 21
                path.lineCapStyle = .butt
                stripe.setStroke()
                path.stroke()
            }
        }
    }

    private static func makeCowSpotTexture() -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 512, height: 512), format: format)
        return renderer.image { context in
            context.cgContext.setFillColor(UIColor(red: 0.97, green: 0.94, blue: 0.86, alpha: 1).cgColor)
            context.cgContext.fill(CGRect(x: 0, y: 0, width: 512, height: 512))
            let spots: [(CGFloat, CGFloat, CGFloat, CGFloat)] = [
                (70, 95, 94, 82), (220, 60, 110, 76), (390, 105, 120, 98),
                (120, 260, 118, 110), (300, 235, 84, 125), (465, 290, 90, 106),
                (42, 430, 100, 84), (218, 430, 120, 108), (395, 438, 105, 80)
            ]
            for (index, spot) in spots.enumerated() {
                let x = spot.0
                let y = spot.1
                let width = spot.2
                let height = spot.3
                let path = UIBezierPath()
                path.move(to: CGPoint(x: x + width * 0.5, y: y))
                path.addCurve(to: CGPoint(x: x, y: y + height * 0.5), controlPoint1: CGPoint(x: x + width * 0.18, y: y - height * 0.08), controlPoint2: CGPoint(x: x - width * 0.12, y: y + height * 0.32))
                path.addCurve(to: CGPoint(x: x + width * 0.5, y: y + height), controlPoint1: CGPoint(x: x - width * 0.1, y: y + height * 0.72), controlPoint2: CGPoint(x: x + width * 0.34, y: y + height * 1.1))
                path.addCurve(to: CGPoint(x: x + width, y: y + height * 0.5), controlPoint1: CGPoint(x: x + width * 0.76, y: y + height * 1.08), controlPoint2: CGPoint(x: x + width * 1.12, y: y + height * 0.64))
                path.addCurve(to: CGPoint(x: x + width * 0.5, y: y), controlPoint1: CGPoint(x: x + width * 1.08, y: y + height * 0.22), controlPoint2: CGPoint(x: x + width * 0.7, y: y - height * 0.12))
                path.close()
                let color = index.isMultiple(of: 4)
                    ? UIColor(red: 0.32, green: 0.22, blue: 0.17, alpha: 1)
                    : UIColor(red: 0.12, green: 0.13, blue: 0.14, alpha: 1)
                color.setFill()
                path.fill()
            }
        }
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
                node.name = "pathStone"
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

private extension Season {
    var particleColor: UIColor {
        switch self {
        case .spring: UIColor(red: 1, green: 0.62, blue: 0.75, alpha: 0.9)
        case .summer: UIColor(red: 1, green: 0.84, blue: 0.14, alpha: 0.92)
        case .autumn: UIColor(red: 0.89, green: 0.32, blue: 0.08, alpha: 0.92)
        case .winter: UIColor(red: 0.91, green: 0.97, blue: 1, alpha: 0.94)
        }
    }
}
