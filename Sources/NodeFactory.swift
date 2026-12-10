import SceneKit
import UIKit

enum NodeFactory {
    private static func material(_ color: UIColor, roughness: CGFloat = 0.78, emission: UIColor = .black) -> SCNMaterial {
        let material = SCNMaterial()
        material.diffuse.contents = color
        material.roughness.contents = roughness
        material.metalness.contents = 0.02
        material.emission.contents = emission
        return material
    }

    private static func sphere(_ radius: CGFloat, _ color: UIColor, at position: SCNVector3 = SCNVector3Zero) -> SCNNode {
        let node = SCNNode(geometry: SCNSphere(radius: radius))
        node.geometry?.materials = [material(color)]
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

    static func makePlayer() -> SCNNode {
        let root = SCNNode()
        root.name = "player"
        root.addChildNode(capsule(0.39, 1.12, UIColor(red: 0.68, green: 0.57, blue: 0.34, alpha: 1), at: SCNVector3(0, 1.0, 0)))
        root.addChildNode(box(SCNVector3(0.68, 0.12, 0.54), UIColor(white: 0.22, alpha: 1), at: SCNVector3(0, 0.8, 0)))
        root.addChildNode(sphere(0.3, UIColor(red: 0.83, green: 0.66, blue: 0.48, alpha: 1), at: SCNVector3(0, 1.83, 0)))

        let helmet = SCNNode(geometry: SCNCylinder(radius: 0.38, height: 0.12))
        helmet.geometry?.materials = [material(UIColor(red: 0.86, green: 0.76, blue: 0.48, alpha: 1))]
        helmet.position = SCNVector3(0, 2.12, 0)
        root.addChildNode(helmet)
        let brim = SCNNode(geometry: SCNCylinder(radius: 0.55, height: 0.045))
        brim.geometry?.materials = helmet.geometry!.materials
        brim.position = SCNVector3(0, 2.055, 0)
        root.addChildNode(brim)

        for side in [-1.0, 1.0] {
            let leg = capsule(0.13, 0.68, UIColor(red: 0.57, green: 0.48, blue: 0.3, alpha: 1), at: SCNVector3(Float(side * 0.19), 0.38, 0))
            let boot = box(SCNVector3(0.3, 0.17, 0.42), UIColor(white: 0.19, alpha: 1), at: SCNVector3(Float(side * 0.19), 0.09, 0.04))
            leg.name = "playerLeg"
            root.addChildNode(leg)
            root.addChildNode(boot)
            let arm = capsule(0.11, 0.66, UIColor(red: 0.68, green: 0.57, blue: 0.34, alpha: 1), at: SCNVector3(Float(side * 0.44), 1.05, 0))
            arm.eulerAngles.z = Float(side * 0.22)
            root.addChildNode(arm)
        }
        let run = SCNAction.repeatForever(.sequence([
            .group([.rotateTo(x: 0.42, y: 0, z: 0, duration: 0.22), .moveBy(x: 0, y: 0.08, z: 0, duration: 0.22)]),
            .group([.rotateTo(x: -0.42, y: 0, z: 0, duration: 0.22), .moveBy(x: 0, y: -0.08, z: 0, duration: 0.22)])
        ]))
        root.childNode(withName: "playerLeg", recursively: true)?.runAction(run, forKey: "run")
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
                segment.geometry?.materials = [material(gray)]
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
                horn.geometry?.materials = [material(gold)]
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
        }
    }

    private static func addLegs(to node: SCNNode, color: UIColor, count: Int, height: Float) {
        let positions: [SCNVector3] = [
            SCNVector3(-0.39, height / 2, 0.35), SCNVector3(0.39, height / 2, 0.35),
            SCNVector3(-0.39, height / 2, -0.35), SCNVector3(0.39, height / 2, -0.35)
        ]
        for index in 0..<count {
            node.addChildNode(capsule(0.14, CGFloat(height), color, at: positions[index]))
        }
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
            root.addChildNode(sphere(0.19, UIColor(red: 0.72, green: 0.12, blue: 0.15, alpha: 1)))
            for side in [-1.0, 1.0] {
                let bone = SCNSphere(radius: 0.1)
                bone.geometry?.materials = [material(.white)]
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
            root.addChildNode(sphere(0.23, UIColor(red: 0.83, green: 0.15, blue: 0.12, alpha: 1)))
            let leaf = SCNNode(geometry: SCNSphere(radius: 0.09))
            leaf.geometry?.materials = [material(.green)]
            leaf.scale = SCNVector3(1.5, 0.55, 0.6)
            leaf.position = SCNVector3(0.12, 0.24, 0)
            root.addChildNode(leaf)
        case .leaves:
            for index in 0..<3 {
                let leaf = SCNNode(geometry: SCNSphere(radius: 0.18))
                leaf.geometry?.materials = [material(UIColor(red: 0.15, green: 0.62, blue: 0.23, alpha: 1))]
                leaf.scale = SCNVector3(1.4, 0.45, 0.7)
                leaf.position = SCNVector3(Float(index - 1) * 0.16, Float(abs(index - 1)) * 0.1, 0)
                leaf.eulerAngles.z = Float(index - 1) * 0.35
                root.addChildNode(leaf)
            }
        }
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

        for x in [-1.2, 1.2] {
            let divider = SCNBox(width: 0.035, height: 0.012, length: length, chamferRadius: 0)
            divider.firstMaterial = material(UIColor(red: 0.84, green: 0.68, blue: 0.46, alpha: 1))
            let node = SCNNode(geometry: divider)
            node.position = SCNVector3(Float(x), -0.02, 0)
            root.addChildNode(node)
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
            let rail = SCNBox(width: 0.12, height: 0.12, length: length, chamferRadius: 0.02)
            rail.firstMaterial = material(UIColor(red: 0.43, green: 0.29, blue: 0.17, alpha: 1))
            let railNode = SCNNode(geometry: rail)
            railNode.position = SCNVector3(Float(side * 5.0), 0.72, 0)
            root.addChildNode(railNode)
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
