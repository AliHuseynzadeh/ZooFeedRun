import SceneKit
import UIKit

final class GameScene: SCNScene, SCNSceneRendererDelegate {
    private struct Projectile {
        let node: SCNNode
        let type: FoodType
        let lane: Lane
        var age: Float
    }

    var onEvent: ((FeedEvent) -> Void)?

    private let cameraNode = SCNNode()
    private let player = NodeFactory.makePlayer()
    private var tracks: [SCNNode] = []
    private var clouds: [SCNNode] = []
    private var animals: [(node: SCNNode, type: AnimalType, lane: Lane, hit: Bool)] = []
    private var projectiles: [Projectile] = []
    private var targetLane: Lane = .center
    private var lastTime: TimeInterval = 0
    private var elapsed: TimeInterval = 0
    private var spawnTimer: TimeInterval = 1.2
    private var scoreTimer: TimeInterval = 0
    private var runSpeed: Float = 14
    private var combo = 0
    private var running = false
    private var trauma: Float = 0
    private var random = SystemRandomNumberGenerator()

    override init() {
        super.init()
        background.contents = NodeFactory.makeSkyGradient()
        fogColor = UIColor(red: 0.86, green: 0.92, blue: 0.78, alpha: 1)
        fogStartDistance = 38
        fogEndDistance = 90
        setupCamera()
        setupLighting()
        setupClouds()
        rootNode.addChildNode(player)
        for index in 0..<4 {
            let track = NodeFactory.makeTrackSegment()
            track.position.z = -Float(index) * 28
            tracks.append(track)
            rootNode.addChildNode(track)
        }
        player.position.z = 0
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
    }

    private func setupCamera() {
        let camera = SCNCamera()
        camera.fieldOfView = 58
        camera.zNear = 0.1
        camera.zFar = 130
        cameraNode.camera = camera
        cameraNode.position = SCNVector3(0, 5.2, 9.2)
        cameraNode.eulerAngles.x = -0.34
        rootNode.addChildNode(cameraNode)
    }

    private func setupLighting() {
        let ambient = SCNNode()
        ambient.light = SCNLight()
        ambient.light?.type = .ambient
        ambient.light?.color = UIColor(red: 0.73, green: 0.90, blue: 1, alpha: 1)
        ambient.light?.intensity = 470
        rootNode.addChildNode(ambient)
        let sun = SCNNode()
        sun.light = SCNLight()
        sun.light?.type = .directional
        sun.light?.color = UIColor(red: 1, green: 0.98, blue: 0.88, alpha: 1)
        sun.light?.intensity = 1050
        sun.light?.castsShadow = true
        sun.light?.shadowMode = .deferred
        sun.light?.shadowRadius = 7
        sun.light?.shadowColor = UIColor(white: 0.18, alpha: 0.24)
        sun.eulerAngles = SCNVector3(-0.75, 0.5, 0)
        rootNode.addChildNode(sun)

        let rim = SCNNode()
        rim.light = SCNLight()
        rim.light?.type = .directional
        rim.light?.color = UIColor(red: 0.48, green: 0.79, blue: 1, alpha: 1)
        rim.light?.intensity = 360
        rim.eulerAngles = SCNVector3(-0.35, -.pi / 2, 0)
        rootNode.addChildNode(rim)
    }

    private func setupClouds() {
        for index in 0..<5 {
            let cloud = NodeFactory.makeCloud()
            cloud.position = SCNVector3(Float(index % 2 == 0 ? -1 : 1) * (8 + Float(index)), 11 + Float(index % 3), -Float(index) * 22 - 12)
            rootNode.addChildNode(cloud)
            clouds.append(cloud)
        }
    }

    func startRun() {
        clearRun()
        running = true
        player.isHidden = false
    }

    func resumeRun() {
        running = true
    }

    func stopRun() {
        running = false
    }

    func moveLane(_ direction: Int) {
        targetLane = targetLane.moved(by: direction)
    }

    func throwFood(_ food: FoodType) {
        guard running else { return }
        let projectile = NodeFactory.makeFood(food)
        projectile.position = SCNVector3(targetLane.position, 1.2, 0.25)
        projectile.eulerAngles.x = -.pi / 2
        projectile.runAction(.repeatForever(.rotateBy(x: 0, y: 0, z: .pi * 2, duration: 0.35)))
        rootNode.addChildNode(projectile)
        projectiles.append(Projectile(node: projectile, type: food, lane: targetLane, age: 0))
    }

    func renderer(_ renderer: SCNSceneRenderer, updateAtTime time: TimeInterval) {
        let delta = min(0.05, max(0, lastTime == 0 ? 0 : time - lastTime))
        lastTime = time
        guard running, delta > 0 else { return }
        elapsed += delta
        runSpeed = min(30, 14 + Float(elapsed / 16) * 1.2)

        let response = 1 - exp(-Float(delta) * 11)
        player.position.x += (targetLane.position - player.position.x) * response
        let laneDelta = targetLane.position - player.position.x
        player.eulerAngles.z = -laneDelta * 0.055
        cameraNode.position.x += (player.position.x * 0.55 - cameraNode.position.x) * response
        cameraNode.camera?.fieldOfView = CGFloat(58 + min(5, (runSpeed - 14) * 0.25))
        cameraNode.eulerAngles.x = -0.34 - (runSpeed - 14) * 0.0015
        let shake = trauma * trauma
        cameraNode.position.x += Float.random(in: -1...1) * shake * 0.14
        cameraNode.position.y = 5.2 + Float.random(in: -1...1) * shake * 0.12
        trauma = max(0, trauma - Float(delta) * 1.8)

        for track in tracks {
            track.position.z += runSpeed * Float(delta)
            if track.position.z > 28 {
                track.position.z -= 112
            }
        }
        for cloud in clouds {
            cloud.position.x += Float(delta) * 0.38
            if cloud.position.x > 18 {
                cloud.position.x = -18
            }
        }
        spawnTimer -= delta
        if spawnTimer <= 0 {
            spawnAnimal()
            spawnTimer = max(0.72, 1.8 - elapsed / 90)
        }
        scoreTimer += delta
        if scoreTimer >= 0.25 {
            scoreTimer = 0
            let tier = min(5, 1 + Int(elapsed / 35))
            onEvent?(.progress(score: Int(elapsed * Double(runSpeed) * Double(tier)), multiplier: tier))
        }
        updateAnimals(delta: Float(delta))
        updateProjectiles(delta: Float(delta))
    }

    private func spawnAnimal() {
        let lane = Lane.allCases.randomElement(using: &random) ?? .center
        let type = AnimalType.allCases.randomElement(using: &random) ?? .lion
        let node = NodeFactory.makeAnimal(type)
        node.position = SCNVector3(lane.position, 0, -58)
        rootNode.addChildNode(node)
        animals.append((node, type, lane, false))
    }

    private func updateAnimals(delta: Float) {
        for index in animals.indices.reversed() {
            animals[index].node.position.z += runSpeed * delta
            let distance = animals[index].node.position.z
            if !animals[index].hit &&
                abs(animals[index].node.position.x - player.position.x) < 1.05 &&
                distance > -0.55 && distance < 1.8 {
                animals[index].hit = true
                let reason = "\(animals[index].type.title) attack: it reached you without being fed."
                attack(animals[index].node)
                onEvent?(.damage(reason: reason))
            }
            if distance > 12 {
                animals[index].node.removeFromParentNode()
                animals.remove(at: index)
            }
        }
    }

    private func updateProjectiles(delta: Float) {
        for index in projectiles.indices.reversed() {
            projectiles[index].age += delta
            let projectile = projectiles[index]
            projectile.node.position.z -= (runSpeed + 18) * delta
            let flightProgress = min(1, projectile.age / 1.2)
            projectile.node.position.y = 1.2 + 3.2 * flightProgress * (1 - flightProgress)
            var collision: Int?
            for animalIndex in animals.indices where !animals[animalIndex].hit {
                let animal = animals[animalIndex]
                if animal.lane == projectile.lane,
                   abs(animal.node.position.z - projectile.node.position.z) < 1.6,
                   abs(projectile.node.position.y - 1.2) < 1.6 {
                    collision = animalIndex
                    break
                }
            }
            if let animalIndex = collision {
                let animal = animals[animalIndex]
                projectile.node.removeFromParentNode()
                projectiles.remove(at: index)
                if projectile.type == animal.type.food {
                    combo = min(5, combo + 1)
                    onEvent?(.correctFeed(animal: animal.type))
                    celebrate(animal.node)
                    animals[animalIndex].hit = true
                    animals[animalIndex].node.runAction(.sequence([
                        .group([.scale(to: 0.01, duration: 0.32), .rotateBy(x: 0, y: .pi * 2, z: 0, duration: 0.32)]),
                        .removeFromParentNode()
                    ]))
                    animals.remove(at: animalIndex)
                } else {
                    combo = 0
                    animals[animalIndex].hit = true
                    attack(animal.node)
                    onEvent?(.damage(reason: "Wrong food! The \(animal.type.title.lowercased()) attacked."))
                }
            } else if projectile.node.position.z < -65 {
                projectile.node.removeFromParentNode()
                projectiles.remove(at: index)
            }
        }
    }

    private func attack(_ animal: SCNNode) {
        trauma = 1
        let original = animal.scale
        let red = SCNAction.run { node in
            node.enumerateChildNodes { child, _ in
                child.geometry?.materials.forEach { $0.emission.contents = UIColor.red }
            }
        }
        animal.runAction(.sequence([
            red,
            .group([.scale(to: 1.35, duration: 0.18), .moveBy(x: 0, y: 0, z: 1.2, duration: 0.18)]),
            .scale(to: CGFloat(original.x), duration: 0.22)
        ]))
    }

    private func celebrate(_ animal: SCNNode) {
        let stars = SCNParticleSystem()
        stars.birthRate = 90
        stars.particleLifeSpan = 0.8
        stars.particleSize = 0.12
        stars.particleColor = UIColor(red: 1, green: 0.77, blue: 0.16, alpha: 1)
        stars.emitterShape = SCNSphere(radius: 0.25)
        stars.spreadingAngle = 180
        stars.particleVelocity = 3
        animal.addParticleSystem(stars)
        let popup = NodeFactory.makePopup("+1")
        popup.position = SCNVector3(0, 3.1, 0.35)
        animal.addChildNode(popup)
        popup.runAction(.sequence([
            .group([.moveBy(x: 0, y: 0.75, z: 0, duration: 0.7), .fadeOut(duration: 0.7)]),
            .removeFromParentNode()
        ]))
        animal.runAction(.sequence([
            .group([.moveBy(x: 0, y: 0.8, z: 0, duration: 0.22), .rotateBy(x: 0, y: .pi * 2, z: 0, duration: 0.44)]),
            .moveBy(x: 0, y: -0.8, z: 0, duration: 0.22)
        ]))
    }

    private func clearRun() {
        animals.forEach { $0.node.removeFromParentNode() }
        projectiles.forEach { $0.node.removeFromParentNode() }
        animals.removeAll()
        projectiles.removeAll()
        targetLane = .center
        player.position = SCNVector3(0, 0, 0)
        elapsed = 0
        spawnTimer = 1.2
        scoreTimer = 0
        runSpeed = 14
        combo = 0
        trauma = 0
    }
}
