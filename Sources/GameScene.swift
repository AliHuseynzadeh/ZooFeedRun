import SceneKit
import UIKit

final class GameScene: SCNScene, SCNSceneRendererDelegate {
    private struct Projectile {
        let node: SCNNode
        let type: FoodType
        var age: Float
    }

    var onEvent: ((FeedEvent) -> Void)?

    private let cameraNode = SCNNode()
    private let ambientLightNode = SCNNode()
    private let sunLightNode = SCNNode()
    private let player = NodeFactory.makePlayer()
    private var tracks: [SCNNode] = []
    private var clouds: [SCNNode] = []
    private var feverStrips: [SCNNode] = []
    private var feverAura: SCNNode?
    private var selectedAnimals: [AnimalType] = AnimalType.allCases
    private var nextAnimalIndex = 0
    private var animals: [(node: SCNNode, type: AnimalType, lane: Lane, hit: Bool)] = []
    private var projectiles: [Projectile] = []
    private var targetLane: Lane = .center
    private var lastTime: TimeInterval = 0
    private var elapsed: TimeInterval = 0
    private var spawnTimer: TimeInterval = 1.2
    private var scoreTimer: TimeInterval = 0
    private var runSpeed: Float = 8.5
    private var speedMultiplier: Float = 1
    private var combo = 0
    private var running = false
    private var trauma: Float = 0
    private var fedAnimalCount = 0
    private var currentSeason: Season = .spring
    private var cyclesSeasons = false
    private var feverRemaining: TimeInterval?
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
            for lane in Lane.allCases {
                let strip = SCNNode(geometry: SCNPlane(width: 1.65, height: 28))
                strip.geometry?.firstMaterial = SCNMaterial()
                strip.geometry?.firstMaterial?.lightingModel = .constant
                strip.geometry?.firstMaterial?.diffuse.contents = UIColor.clear
                strip.geometry?.firstMaterial?.isDoubleSided = true
                strip.eulerAngles.x = -.pi / 2
                strip.position = SCNVector3(lane.position, 0.012, 0)
                strip.isHidden = true
                track.addChildNode(strip)
                feverStrips.append(strip)
            }
            rootNode.addChildNode(track)
        }
        player.position.z = 0
        applySeason(.spring, animated: false)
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
        ambientLightNode.light = SCNLight()
        ambientLightNode.light?.type = .ambient
        ambientLightNode.light?.color = UIColor(red: 0.73, green: 0.90, blue: 1, alpha: 1)
        ambientLightNode.light?.intensity = 470
        rootNode.addChildNode(ambientLightNode)
        sunLightNode.light = SCNLight()
        sunLightNode.light?.type = .directional
        sunLightNode.light?.color = UIColor(red: 1, green: 0.98, blue: 0.88, alpha: 1)
        sunLightNode.light?.intensity = 1050
        sunLightNode.light?.castsShadow = true
        sunLightNode.light?.shadowMode = .deferred
        sunLightNode.light?.shadowRadius = 7
        sunLightNode.light?.shadowColor = UIColor(white: 0.18, alpha: 0.24)
        sunLightNode.eulerAngles = SCNVector3(-0.75, 0.5, 0)
        rootNode.addChildNode(sunLightNode)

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

    func startRun(animals: [AnimalType], speedMultiplier: Double, hat: ZookeeperHat, season: Season, cyclesSeasons: Bool) {
        clearRun()
        rootNode.isPaused = false
        selectedAnimals = animals
        self.speedMultiplier = Float(speedMultiplier)
        currentSeason = season
        self.cyclesSeasons = cyclesSeasons
        applySeason(season, animated: false)
        setHat(hat)
        running = true
        player.isHidden = false
        updateActionSpeed(for: player)
    }

    func setHat(_ hat: ZookeeperHat) {
        guard let headNode = player.childNode(withName: "headNode", recursively: false) else { return }
        headNode.childNodes.filter { $0.name == "equippedHat" }.forEach { $0.removeFromParentNode() }
        let showSafariHat = hat == .safari
        headNode.enumerateChildNodes { node, _ in
            if node.name == "defaultHat" {
                node.isHidden = !showSafariHat
            }
        }
        if !showSafariHat {
            headNode.addChildNode(NodeFactory.makeHat(hat))
        }
    }

    func startRainbowFever() {
        guard !((feverRemaining ?? 0) > 0) else { return }
        feverRemaining = 8
        feverAura?.removeFromParentNode()
        let aura = NodeFactory.makeFeverAura()
        player.addChildNode(aura)
        feverAura = aura
        feverStrips.forEach { $0.isHidden = false }
    }

    func resumeRun() {
        rootNode.isPaused = false
        running = true
        updateActionSpeed(for: player)
    }

    func stopRun() {
        running = false
        rootNode.isPaused = true
    }

    func moveLane(_ direction: Int) {
        targetLane = targetLane.moved(by: direction)
    }

    func setSpeedMultiplier(_ multiplier: Double) {
        speedMultiplier = Float(multiplier)
        updateActionSpeed(for: player)
        for animal in animals {
            updateActionSpeed(for: animal.node)
        }
        for projectile in projectiles {
            updateActionSpeed(for: projectile.node)
        }
    }

    private func updateActionSpeed(for root: SCNNode) {
        let keys = ["run", "trot", "bounce", "bob", "spin"]
        func update(_ node: SCNNode) {
            for key in keys {
                node.action(forKey: key)?.speed = CGFloat(speedMultiplier)
            }
        }
        update(root)
        root.enumerateChildNodes { node, _ in update(node) }
    }

    func throwFood(_ food: FoodType) {
        guard running else { return }
        let projectile = NodeFactory.makeFood(food)
        projectile.position = SCNVector3(targetLane.position, 1.2, 0.25)
        projectile.eulerAngles.x = -.pi / 2
        projectile.runAction(.repeatForever(.rotateBy(x: 0, y: 0, z: .pi * 2, duration: 0.35)), forKey: "spin")
        rootNode.addChildNode(projectile)
        updateActionSpeed(for: projectile)
        projectiles.append(Projectile(node: projectile, type: food, age: 0))
    }

    func renderer(_ renderer: SCNSceneRenderer, updateAtTime time: TimeInterval) {
        let delta = min(0.05, max(0, lastTime == 0 ? 0 : time - lastTime))
        lastTime = time
        guard running, delta > 0 else { return }
        let frameDelta = Float(delta) * speedMultiplier
        if let remaining = feverRemaining {
            let nextRemaining = remaining - delta
            if nextRemaining <= 0 {
                feverRemaining = nil
                feverAura?.removeFromParentNode()
                feverAura = nil
                feverStrips.forEach { $0.isHidden = true }
                onEvent?(.feverEnded)
            } else {
                feverRemaining = nextRemaining
                let hue = CGFloat((8 - nextRemaining) / 8).truncatingRemainder(dividingBy: 1)
                for (index, strip) in feverStrips.enumerated() {
                    let color = UIColor(hue: (hue + CGFloat(index) * 0.13).truncatingRemainder(dividingBy: 1), saturation: 0.9, brightness: 1, alpha: 0.42)
                    strip.geometry?.firstMaterial?.diffuse.contents = color
                    strip.geometry?.firstMaterial?.emission.contents = color
                }
            }
        }
        elapsed += delta
        runSpeed = min(18, 8.5 + Float(elapsed / 16) * 0.75)

        let response = 1 - exp(-frameDelta * 11)
        player.position.x += (targetLane.position - player.position.x) * response
        let laneDelta = targetLane.position - player.position.x
        player.eulerAngles.z = -laneDelta * 0.055
        cameraNode.position.x += (player.position.x * 0.55 - cameraNode.position.x) * response
        cameraNode.camera?.fieldOfView = CGFloat(58 + min(5, (runSpeed - 8.5) * 0.25))
        cameraNode.eulerAngles.x = -0.34 - (runSpeed - 8.5) * 0.0015
        let shake = trauma * trauma
        cameraNode.position.x += Float.random(in: -1...1) * shake * 0.14
        cameraNode.position.y = 5.2 + Float.random(in: -1...1) * shake * 0.12
        trauma = max(0, trauma - frameDelta * 1.8)

        for track in tracks {
            track.position.z += runSpeed * frameDelta
            if track.position.z > 28 {
                track.position.z -= 112
            }
        }
        for cloud in clouds {
            cloud.position.x += frameDelta * 0.38
            if cloud.position.x > 18 {
                cloud.position.x = -18
            }
        }
        spawnTimer -= TimeInterval(frameDelta)
        if spawnTimer <= 0 {
            spawnAnimal()
            spawnTimer = max(0.72, 1.8 - elapsed / 90)
        }
        scoreTimer += TimeInterval(frameDelta)
        if scoreTimer >= 0.25 {
            scoreTimer = 0
            let tier = min(5, 1 + Int(elapsed / 35))
            onEvent?(.progress(score: Int(elapsed * Double(runSpeed) * Double(speedMultiplier) * Double(tier)), multiplier: tier))
        }
        updateAnimals(delta: frameDelta)
        updateProjectiles(delta: frameDelta)
    }

    private func spawnAnimal() {
        let lane = Lane.allCases.randomElement(using: &random) ?? .center
        guard !selectedAnimals.isEmpty else { return }
        let type = selectedAnimals[nextAnimalIndex % selectedAnimals.count]
        nextAnimalIndex += 1
        let node = NodeFactory.makeAnimal(type)
        updateActionSpeed(for: node)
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
                if abs(animal.node.position.x - projectile.node.position.x) < 2.55,
                   abs(animal.node.position.z - projectile.node.position.z) < 2.6,
                   abs(projectile.node.position.y - 1.2) < 1.6 {
                    collision = animalIndex
                    break
                }
            }
            if collision == nil,
               feverRemaining != nil,
               projectile.age > 1.2,
               abs(projectile.node.position.z - player.position.z) < 45 {
                let attraction = min(1, delta * 5)
                projectile.node.position.x += (player.position.x - projectile.node.position.x) * attraction
                projectile.node.position.z += (player.position.z + 0.2 - projectile.node.position.z) * attraction
                if abs(projectile.node.position.z - player.position.z) < 0.65 {
                    projectile.node.removeFromParentNode()
                    projectiles.remove(at: index)
                    continue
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
                    animals.remove(at: animalIndex)
                    fedAnimalCount += 1
                    if cyclesSeasons && fedAnimalCount.isMultiple(of: 10) {
                        let nextSeason = Season.allCases[(currentSeason.rawValue + 1) % Season.allCases.count]
                        applySeason(nextSeason, animated: true)
                    }
                    if feverRemaining != nil {
                        player.runAction(.sequence([
                            .rotateBy(x: .pi * 2, y: 0, z: 0, duration: 0.72),
                            .rotateTo(x: 0, y: 0, z: 0, duration: 0.12)
                        ]), forKey: "feverSomersault")
                    }
                } else {
                    onEvent?(.encouragement("Try a different treat for the \(animal.type.title.lowercased())!"))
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
        let celebration = SCNNode()
        celebration.position = animal.position
        let stars = SCNParticleSystem()
        stars.birthRate = 90
        stars.particleLifeSpan = 0.8
        stars.particleSize = 0.12
        stars.particleColor = UIColor(red: 1, green: 0.77, blue: 0.16, alpha: 1)
        stars.emitterShape = SCNSphere(radius: 0.25)
        stars.spreadingAngle = 180
        stars.particleVelocity = 3
        celebration.addParticleSystem(stars)
        let hearts = SCNParticleSystem()
        hearts.birthRate = 24
        hearts.particleLifeSpan = 0.9
        hearts.particleSize = 0.2
        hearts.particleColor = UIColor(red: 1, green: 0.38, blue: 0.58, alpha: 1)
        hearts.particleImage = UIImage(systemName: "heart.fill")
        hearts.emitterShape = SCNSphere(radius: 0.18)
        hearts.spreadingAngle = 160
        hearts.particleVelocity = 1.8
        celebration.addParticleSystem(hearts)
        rootNode.addChildNode(celebration)
        let popup = NodeFactory.makePopup("YUM!")
        popup.position = SCNVector3(animal.position.x, animal.position.y + 3.2, animal.position.z)
        rootNode.addChildNode(popup)
        popup.runAction(.sequence([
            .group([.moveBy(x: 0, y: 0.75, z: 0, duration: 0.7), .fadeOut(duration: 0.7)]),
            .removeFromParentNode()
        ]))
        celebration.runAction(.sequence([.wait(duration: 1.2), .removeFromParentNode()]))
        animal.runAction(.sequence([
            .group([.moveBy(x: 0, y: 0.75, z: 0, duration: 0.22), .rotateBy(x: 0, y: .pi * 2, z: 0, duration: 0.44), .scale(to: 1.18, duration: 0.22)]),
            .moveBy(x: 0, y: -0.75, z: 0, duration: 0.22),
            .scale(to: 1, duration: 0.12),
            .removeFromParentNode()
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
        runSpeed = 8.5
        nextAnimalIndex = 0
        combo = 0
        trauma = 0
        fedAnimalCount = 0
        feverRemaining = nil
        feverAura?.removeFromParentNode()
        feverAura = nil
        feverStrips.forEach { $0.isHidden = true }
    }

    private func applySeason(_ season: Season, animated: Bool) {
        currentSeason = season
        let road: UIColor
        let grass: UIColor
        let ambient: UIColor
        let sunlight: UIColor
        let fog: UIColor
        let pathStone: UIColor
        switch season {
        case .spring:
            road = UIColor(red: 0.76, green: 0.61, blue: 0.43, alpha: 1)
            grass = UIColor(red: 0.48, green: 0.72, blue: 0.34, alpha: 1)
            ambient = UIColor(red: 0.82, green: 0.94, blue: 0.90, alpha: 1)
            sunlight = UIColor(red: 0.95, green: 0.98, blue: 0.85, alpha: 1)
            fog = UIColor(red: 0.74, green: 0.88, blue: 0.84, alpha: 1)
            pathStone = UIColor(red: 0.78, green: 0.69, blue: 0.52, alpha: 1)
        case .summer:
            road = UIColor(red: 0.72, green: 0.52, blue: 0.28, alpha: 1)
            grass = UIColor(red: 0.05, green: 0.39, blue: 0.18, alpha: 1)
            ambient = UIColor(red: 0.82, green: 0.94, blue: 0.72, alpha: 1)
            sunlight = UIColor(red: 1, green: 0.95, blue: 0.55, alpha: 1)
            fog = UIColor(red: 0.94, green: 0.88, blue: 0.62, alpha: 1)
            pathStone = UIColor(red: 0.71, green: 0.57, blue: 0.35, alpha: 1)
        case .autumn:
            road = UIColor(red: 0.53, green: 0.34, blue: 0.20, alpha: 1)
            grass = UIColor(red: 0.63, green: 0.37, blue: 0.17, alpha: 1)
            ambient = UIColor(red: 0.98, green: 0.73, blue: 0.49, alpha: 1)
            sunlight = UIColor(red: 1, green: 0.74, blue: 0.46, alpha: 1)
            fog = UIColor(red: 0.86, green: 0.58, blue: 0.36, alpha: 1)
            pathStone = UIColor(red: 0.56, green: 0.38, blue: 0.25, alpha: 1)
        case .winter:
            road = UIColor(red: 0.65, green: 0.78, blue: 0.88, alpha: 1)
            grass = UIColor(red: 0.87, green: 0.94, blue: 0.97, alpha: 1)
            ambient = UIColor(red: 0.78, green: 0.88, blue: 1, alpha: 1)
            sunlight = UIColor(red: 0.82, green: 0.91, blue: 1, alpha: 1)
            fog = UIColor(red: 0.82, green: 0.91, blue: 0.98, alpha: 1)
            pathStone = UIColor(red: 0.72, green: 0.84, blue: 0.94, alpha: 1)
        }
        SCNTransaction.begin()
        SCNTransaction.animationDuration = animated ? 1.4 : 0
        fogColor = fog
        ambientLightNode.light?.color = ambient
        sunLightNode.light?.color = sunlight
        sunLightNode.light?.intensity = season == .winter ? 820 : 1050
        background.contents = NodeFactory.makeSkyGradient(for: season)
        for track in tracks {
            track.childNode(withName: "roadSurface", recursively: false)?.geometry?.firstMaterial?.diffuse.contents = road
            track.childNode(withName: "grassSurface", recursively: false)?.geometry?.firstMaterial?.diffuse.contents = grass
            track.childNodes.filter { $0.name == "pathStone" }.forEach {
                $0.geometry?.firstMaterial?.diffuse.contents = pathStone
            }
            track.childNodes.filter { $0.name == "seasonProps" }.forEach { $0.removeFromParentNode() }
            let props = NodeFactory.makeSeasonProps(season)
            track.addChildNode(props)
        }
        SCNTransaction.commit()
        if animated {
            onEvent?(.seasonChanged(season))
            let confetti = SCNNode()
            let particles = SCNParticleSystem()
            particles.birthRate = 180
            particles.particleLifeSpan = 1.3
            particles.particleSize = 0.15
            particles.particleColor = UIColor(red: 1, green: 0.79, blue: 0.16, alpha: 1)
            particles.particleColorVariation = SCNVector4(0.7, 0.5, 0.9, 0)
            particles.emitterShape = SCNSphere(radius: 0.3)
            particles.spreadingAngle = 180
            particles.particleVelocity = 4
            confetti.position = SCNVector3(0, 5, -5)
            confetti.addParticleSystem(particles)
            rootNode.addChildNode(confetti)
            confetti.runAction(.sequence([.wait(duration: 1.6), .removeFromParentNode()]))
        }
    }
}
