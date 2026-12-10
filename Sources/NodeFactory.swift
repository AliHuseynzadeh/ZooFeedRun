import SceneKit
import UIKit

enum NodeFactory {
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

    static func makeSkyGradient() -> UIImage {
        let size = CGSize(width: 8, height: 512)
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { context in
            let colors = [
                UIColor(red: 0.22, green: 0.74, blue: 0.97, alpha: 1).cgColor,
                UIColor(red: 0.48, green: 0.83, blue: 0.98, alpha: 1).cgColor,
                UIColor(red: 1, green: 0.94, blue: 0.64, alpha: 1).cgColor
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

    static func makePlayer() -> SCNNode {
        let root = SCNNode()
        root.name = "player"
        let gold = UIColor(red: 0.96, green: 0.63, blue: 0.20, alpha: 1)
        let mane = UIColor(red: 0.73, green: 0.29, blue: 0.12, alpha: 1)
        let cream = UIColor(red: 1, green: 0.83, blue: 0.57, alpha: 1)
        root.addChildNode(groundShadow(radius: 0.7))
        let body = sphere(0.48, gold, at: SCNVector3(0, 0.88, 0))
        body.scale = SCNVector3(1.05, 0.92, 0.92)
        root.addChildNode(body)
        let belly = sphere(0.29, cream, at: SCNVector3(0, 0.84, 0.39))
        belly.scale = SCNVector3(1, 0.88, 0.48)
        root.addChildNode(belly)
        root.addChildNode(sphere(0.57, mane, at: SCNVector3(0, 1.66, 0)))
        root.addChildNode(sphere(0.43, gold, at: SCNVector3(0, 1.66, 0.29)))
        for side in [-1.0, 1.0] {
            let ear = sphere(0.19, mane, at: SCNVector3(Float(side * 0.39), 2.08, 0.04))
            ear.scale = SCNVector3(1.1, 1.2, 0.65)
            root.addChildNode(ear)
            root.addChildNode(sphere(0.105, UIColor(red: 0.98, green: 0.48, blue: 0.43, alpha: 1), at: SCNVector3(Float(side * 0.39), 2.08, 0.13)))
        }
        root.addChildNode(sphere(0.3, cream, at: SCNVector3(0, 1.48, 0.53)))
        for side in [-1.0, 1.0] {
            root.addChildNode(sphere(0.105, .white, at: SCNVector3(Float(side * 0.17), 1.78, 0.64)))
            root.addChildNode(sphere(0.058, UIColor(red: 0.18, green: 0.13, blue: 0.1, alpha: 1), at: SCNVector3(Float(side * 0.17), 1.78, 0.695)))
            root.addChildNode(sphere(0.025, .white, at: SCNVector3(Float(side * 0.17 - 0.025), 1.81, 0.72)))
            root.addChildNode(sphere(0.105, UIColor(red: 0.98, green: 0.47, blue: 0.47, alpha: 1), at: SCNVector3(Float(side * 0.27), 1.51, 0.65)))
        }
        root.addChildNode(sphere(0.09, UIColor(red: 0.26, green: 0.12, blue: 0.09, alpha: 1), at: SCNVector3(0, 1.56, 0.78)))
        for side in [-1.0, 1.0] {
            let leg = capsule(0.15, 0.6, gold, at: SCNVector3(Float(side * 0.28), 0.38, 0))
            leg.name = "playerLeg"
            root.addChildNode(leg)
            root.addChildNode(sphere(0.16, cream, at: SCNVector3(Float(side * 0.28), 0.12, 0.12)))
            let arm = capsule(0.14, 0.58, gold, at: SCNVector3(Float(side * 0.48), 1.04, 0.02))
            arm.name = "playerArm"
            arm.eulerAngles.z = Float(side * 0.22)
            root.addChildNode(arm)
        }
        let tail = SCNNode(geometry: SCNCylinder(radius: 0.055, height: 0.68))
        tail.geometry?.materials = [material(gold)]
        tail.position = SCNVector3(0, 0.96, -0.58)
        tail.eulerAngles.x = .pi / 2.6
        tail.name = "playerTail"
        root.addChildNode(tail)
        root.addChildNode(sphere(0.13, mane, at: SCNVector3(0, 1.17, -0.83)))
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
        root.childNode(withName: "playerTail", recursively: true)?.runAction(.repeatForever(.sequence([
            .rotateBy(x: 0, y: 0.22, z: 0.22, duration: 0.32),
            .rotateBy(x: 0, y: -0.22, z: -0.22, duration: 0.32)
        ])), forKey: "wag")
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

        let badgeColor: UIColor
        switch type {
        case .lion: badgeColor = UIColor(red: 0.88, green: 0.22, blue: 0.24, alpha: 1)
        case .monkey: badgeColor = UIColor(red: 0.96, green: 0.78, blue: 0.14, alpha: 1)
        case .elephant: badgeColor = UIColor(red: 0.24, green: 0.76, blue: 0.34, alpha: 1)
        case .giraffe: badgeColor = UIColor(red: 0.10, green: 0.68, blue: 0.56, alpha: 1)
        }
        let badge = SCNNode()
        badge.name = "foodBadge"
        badge.position = SCNVector3(0, type == .giraffe ? 3.5 : 2.85, 0)
        let ring = SCNNode(geometry: SCNTorus(ringRadius: 0.31, pipeRadius: 0.075))
        ring.geometry?.materials = [material(badgeColor, roughness: 0.35, emission: badgeColor)]
        badge.addChildNode(ring)
        let emblem = text(type.food.symbol, color: .white, size: 0.46)
        emblem.position.z = 0.05
        badge.addChildNode(emblem)
        badge.runAction(.repeatForever(.sequence([
            .moveBy(x: 0, y: 0.12, z: 0, duration: 0.65),
            .moveBy(x: 0, y: -0.12, z: 0, duration: 0.65)
        ])))
        root.addChildNode(badge)
        root.runAction(.repeatForever(.sequence([
            .moveBy(x: 0, y: 0.07, z: 0, duration: 0.28),
            .moveBy(x: 0, y: -0.07, z: 0, duration: 0.28)
        ])))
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
        roadNode.position.y = -0.12
        root.addChildNode(roadNode)
        let grass = SCNBox(width: 90, height: 0.12, length: length, chamferRadius: 0)
        grass.firstMaterial = material(UIColor(red: 0.23, green: 0.43, blue: 0.18, alpha: 1))
        let grassNode = SCNNode(geometry: grass)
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
