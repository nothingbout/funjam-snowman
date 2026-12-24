import Foundation
import Engine

class AsteroidsGameScene {
    private let _arenaBounds: ArenaBounds
    private var _gameStarted: Bool = false
    private var _timeSinceGameStarted: Double = 0.0
    private var _shipDestroyed: Bool = false
    private var _timeSinceShipDestroyed: Double = 0.0
    private var _rocketShip: RocketShip = RocketShip()
    private var _projectiles: [Projectile] = []
    private var _asteroids: [Asteroid] = []
    private var _particles: [Particle] = []
    private var _timeToAsteroidSpawn: Double = 0.0
    private var _spawnedAsteroidCount: Int = 0
    private var _grabber: Grabber? = nil
    private var _platform: Rect = .zero
    private var _popupTexts: [RenderObject] = []

    private var _plusResourceAsteroidsCount: Int = 0
    private var _timeSincePlusResources: Double = 0.0
    
    private var _rocketShipStarted: Bool = false
    private var _rocketShipDestroyed: Bool = false
    private var _gameCompleted: Bool = false
    private var _snowmanType: SnowmanType = .none
    private var _paused: Bool = false

    var onRocketShipStarted: Event<() -> Void> = Event()
    var onRocketShipDestroyed: Event<() -> Void> = Event()
    var onGameCompleted: Event<() -> Void> = Event()
    var onGameOver: Event<() -> Void> = Event()

    init() {
        _arenaBounds = ArenaBounds(topMargin: 20.0, otherMargins: 20.0)
    }
    
    func update(_ context: UpdateContext) {
        _arenaBounds.update(context)

        if !_gameStarted {
            _gameStarted = true

            let arenaBounds = _arenaBounds.bounds

            for _ in 0...20 {
                _ = spawnAsteroid(gridRows: 1, difficulty: randomAsteroidDifficulty(), type: .background, outsideOfBounds: false)
            }

            let platformWidth = 300.0
            let platformHeight = 400.0
            // _platform = (
            //     Vector2(bounds.center.x - platformWidth * 0.5, bounds.max.y - platformHeight),
            //     Vector2(bounds.center.x + platformWidth * 0.5, bounds.max.y - platformHeight)
            // )

            _platform = Rect(
                center: Vector2(arenaBounds.center.x, arenaBounds.max.y - platformHeight * 0.5),
                size: Vector2(platformWidth, platformHeight)
            )

            _rocketShip.initPosition(Vector2(_platform.center.x, _platform.min.y - 15), rotation: .zero)

            for _ in 0..<150 {
                let asteroid = spawnAsteroid(gridRows: Int.random(in: 3...12), difficulty: randomAsteroidDifficulty(), type: .normal, outsideOfBounds: false)

                var invalid = false
                let bounds = asteroid.bounds
                if bounds.min.x < arenaBounds.xMin || bounds.max.x > arenaBounds.xMax || 
                    bounds.min.y < arenaBounds.yMin + 300 || bounds.max.y > arenaBounds.yMax {
                    invalid = true
                }

                if !(bounds.xMax < _platform.xMin - 80 || bounds.xMin > _platform.xMax + 80) {
                    invalid = true
                }

                for asteroid2 in _asteroids {
                    if asteroid2.type == .background {
                        continue
                    }
                    if asteroid2 === asteroid {
                        continue
                    }
                    if (asteroid.position - asteroid2.position).magnitude() < asteroid.radius + asteroid2.radius {
                        invalid = true
                    }
                }

                if invalid {
                    _asteroids.removeLast()
                }
            }
            randomizeTimeToAsteroidSpawn()
        }

        _timeSinceGameStarted += context.frameTime.deltaSeconds

        if context.inputState.keyboardKeyPressedState(.escape).isPressed {
            onGameOver.invoke { $0() }
            return
        }

        // if context.inputState.keyboardKeyPressedState(.enter).wasPressedThisFrame {
        //     _paused = !_paused
        // }
        if _paused {
            return
        }

        for popupText in _popupTexts {
            popupText.transform.translation.y -= 35.0 * context.frameTime.deltaSeconds
            popupText.color.a = Math.clamp01(popupText.color.a - 1.0 * context.frameTime.deltaSeconds)
        }
        _popupTexts.removeAll { $0.color.a <= 0.0 }

        if _gameCompleted {
            return
        }

        if !_rocketShipStarted && _rocketShip.hasStarted {
            _rocketShipStarted = true
            onRocketShipStarted.invoke { $0() }
        }

        if !_rocketShipDestroyed && _rocketShip.isDestroyed {
            _rocketShipDestroyed = true
            onRocketShipDestroyed.invoke { $0() }
        }

        if _shipDestroyed {
            _timeSinceShipDestroyed += context.frameTime.deltaSeconds
            if _timeSinceShipDestroyed >= 1.0 {
                onGameOver.invoke { $0() }
                return
            }
        }
        else {
            _rocketShip.update(context, arenaBounds: _arenaBounds.bounds)
            if _rocketShip.handleBoundsCollision(_arenaBounds.bounds) && !_rocketShip.isDestroyed {
                context.soundPlayer.playSound("hit4", volume: 0.5)
            }
            if _rocketShip.handlePlatformCollision(_platform) && !_rocketShip.isDestroyed {
                context.soundPlayer.playSound("hit4", volume: 0.5)
            }

            for asteroid in _asteroids {
                asteroid.updateAttraction(context, targetPosition: _rocketShip.position, targetVelocity: _rocketShip.velocity, targetRadius: _rocketShip.shipSize * 0.5, 
                    attractionDistance: 200.0, positionAttractionForce: 200.0, velocityAttractionForce: 0.0)

                if _rocketShip.handleAsteroidCollision(asteroid) && !_rocketShip.isDestroyed {
                    if asteroid.type == .resource {
                        // var plusResourcesCount = 1
                        // if asteroid.difficulty > 0.3 {
                        //     plusResourcesCount *= 10
                        // }
                        // if asteroid.difficulty > 0.8 {
                        //     plusResourcesCount *= 10
                        // }
                        // PlayerData.shared.ore += plusResourcesCount
                        context.soundPlayer.playSound("bas_powerup", volume: 1.0, pitch: 1.0 + Double(_plusResourceAsteroidsCount) / 20.0, pitchVariance: 0.0)

                        // _plusResourceAsteroidsCount += 1
                        // _timeSincePlusResources = 0.0
                        _rocketShip.addFuel(100.0)

                        let popupPosition = _rocketShip.position + Vector2(0.0, -40.0)
                        _popupTexts.append(RenderObject(
                            transform: Transform2D(translation: popupPosition, rotation: .zero, scale: Vector2(1.0, 1.0)),
                            color: Color("#7777FF")!,
                            data: .text(text: "+100 FUEL", fontSize: 20.0)
                        ))

                        let effectPosition = Vector2.lerp(_rocketShip.position, asteroid.position, by: 0.5)
                        _particles.append(contentsOf: Particle.explosion(position: effectPosition, velocity: _rocketShip.velocity * 0.5,
                            color: asteroid.baseColor, particleSize: 16.0, particleCount: 6, minDuration: 0.1, maxDuration: 0.2))
                        asteroid.destroy()
                    }
                    else {
                        context.soundPlayer.playSound("hit4", volume: 0.5)
                    }
                }
            }

            if context.inputState.keyboardKeyPressedState(.space).wasPressedThisFrame {
                if _grabber == nil {
                    let direction = -_rocketShip.forwardsDirection
                    let startPosition = _rocketShip.position + direction * _rocketShip.radius
                    let velocity = direction * 800.0 + _rocketShip.velocity
                    _grabber = Grabber(rocketShip: _rocketShip, startPosition: startPosition, velocity: velocity)
                    _ = context.soundPlayer.playSound("bas_grab", volume: 1.0)
                }
                else {
                    _grabber = nil
                }

                // if let projectile = _rocketShip.tryFireProjectile() {
                //     context.soundPlayer.playSound("shoot2")
                //     _projectiles.append(projectile)
                // }
            }

            // if context.inputState.keyboardKeyPressedState(.space).isPressed {
            //     if let projectile = _rocketShip.tryFireProjectile() {
            //         context.soundPlayer.playSound("shoot2")
            //         _projectiles.append(projectile)
            //     }
            // }
        }

        if _plusResourceAsteroidsCount > 0 {
            _timeSincePlusResources += context.frameTime.deltaSeconds
            if _timeSincePlusResources >= 1.5 {
                _plusResourceAsteroidsCount = 0
                _timeSincePlusResources = 0.0
            }
        }

        for projectile in _projectiles {
            projectile.update(context)
        }

        _timeToAsteroidSpawn -= context.frameTime.deltaSeconds
        if _timeToAsteroidSpawn <= 0.0 {
            randomizeTimeToAsteroidSpawn()
            _ = spawnAsteroid(gridRows: 1, difficulty: 1, type: .resource, outsideOfBounds: true)
        }

        for asteroid in _asteroids {
            asteroid.collided = false
            asteroid.isGrabbed = false
            if !asteroid.isSettled {
                asteroid.groundObject = nil
            }
            else if case .asteroid(let otherAsteroid) = asteroid.groundObject {
                if otherAsteroid.isDestroyed() {
                    asteroid.groundObject = nil
                }
            }
        }

        if let grabber = _grabber {
            grabber.update(context)
            if !grabber.isAttached {
                for asteroid in _asteroids {
                    if asteroid.type == .background {
                        continue
                    }
                    if (grabber.position - asteroid.position).magnitude() < asteroid.radius {
                        grabber.attach(asteroid: asteroid)
                    }
                }
            }
            if grabber.isDone {
                _grabber = nil
            }
        }

        for (index1, asteroid1) in _asteroids.enumerated() {
            if asteroid1.type != .normal {
                continue
            }
            for (index2, asteroid2) in _asteroids.enumerated() {
                if index1 == index2 {
                    continue
                }
                if asteroid2.type != .normal {
                    continue
                }
                if (asteroid1.position - asteroid2.position).magnitude() < asteroid1.shape.containingRadius + asteroid2.shape.containingRadius {
                    let collisionNormal = (asteroid1.position - asteroid2.position).direction()!
                    let collisionVelocity = asteroid1.velocity - asteroid2.velocity
                    let collisionSpeed = Vector2.dot(collisionVelocity, collisionNormal)
                    if collisionSpeed < 0.0 {
                        let impulse = -collisionNormal * collisionSpeed
                        if asteroid1.isSettled {
                            asteroid2.addCollisionResponseImpulse(-impulse)
                        }
                        else if asteroid2.isSettled {
                            asteroid1.addCollisionResponseImpulse(-impulse)
                        }
                        else {
                            asteroid1.addCollisionResponseImpulse(impulse * 0.5)
                            asteroid2.addCollisionResponseImpulse(-impulse * 0.5)
                        }
                        asteroid1.collided = true
                        asteroid2.collided = true

                        if collisionNormal.y < -0.5 {
                            asteroid1.groundObject = .asteroid(asteroid2)
                        }
                        else if collisionNormal.y > 0.5 {
                            asteroid2.groundObject = .asteroid(asteroid1)
                        }
                    }
                }
            }

            for (p1, p2) in _platform.boundaryLineSegments() {
                let (collided, normal) = asteroid1.handleWallCollision(p1, p2)
                if collided {
                    if normal.y < -0.5 {
                        asteroid1.groundObject = .platform
                    }
                    asteroid1.collided = true
                }
            }

            for (p1, p2) in _arenaBounds.bounds.boundaryLineSegments() {
                let (collided, normal) = asteroid1.handleWallCollision(p1, p2)
                if collided {
                    if normal.y < -0.5 {
                        asteroid1.groundObject = .ground
                    }
                    asteroid1.collided = true
                }
            }
        }

        for asteroid in _asteroids {
            // if asteroid.type != .resource && asteroid.type != .background {
            //     for otherAsteroid in _asteroids {
            //         otherAsteroid.updateAttraction(context, targetPosition: asteroid.position, targetVelocity: asteroid.velocity, targetRadius: asteroid.shape.containingRadius * asteroid.transform.scale.x, 
            //             attractionDistance: 10.0, positionAttractionForce: 50.0, velocityAttractionForce: 2.0)
            //     }
            // }

            for projectile in _projectiles {
                if let (impactPoint, impactNormal) = asteroid.handleProjectileCollision(projectile) {
                    projectile.destroyAfter(0.03)
                    let minAngle = impactNormal.angle() - .degrees(45.0)
                    let maxAngle = impactNormal.angle() + .degrees(45.0)
                    _particles.append(contentsOf: Particle.explosion(position: impactPoint, velocity: .zero, 
                        color: Color.lerp(Color("#FF3333")!, asteroid.baseColor, by: 0.5), particleSize: 12.0, particleCount: 3, 
                        minDuration: 0.2, maxDuration: 0.3, velocityAngleRange: (minAngle, maxAngle)))
                    break
                }
            }
            if asteroid.isDestroyed() {
                if asteroid.type == .resource {
                }
                else {
                    context.soundPlayer.playSound("hit106")
                    // _score += Int(ceil(Math.lerp(1.0, 10.0, by: asteroid.difficulty))) * asteroid.shape.gridRows
                    let (newAsteroids, newParticles) = asteroid.splitAlongHitAxis()
                    _asteroids.append(contentsOf: newAsteroids)
                    _particles.append(contentsOf: newParticles)
                }
            }
            if asteroid.wrapAround(_arenaBounds.bounds) {
                if asteroid.type == .resource && asteroid.timeSinceSpawned > 5.0 {
                    asteroid.destroy()
                }
            }
            asteroid.update(context)

            if !asteroid.isDestroyed() && !asteroid.isGrabbed && asteroid.collided && asteroid.velocity.magnitude() < 3.0 {
                asteroid.restoreToPrevPositionAndRotation()
                asteroid.isSettled = true
            }
            else {
                asteroid.isSettled = false
            }
        }

        // for asteroid in _asteroids {
        //     if !asteroid.isDestroyed() && asteroid.isSettled {
        //         if case .asteroid(let otherAsteroid) = asteroid.groundObject {
        //             if asteroid.radius > otherAsteroid.radius {
        //                 otherAsteroid.destroy()
        //             }
        //         }
        //     }
        // }

        for asteroid in _asteroids {
            let snowmanType = checkIfSnowman(asteroid: asteroid, asteroidsNeededBelow: 2, isProper: true)
            if snowmanType != .none {
                _snowmanType = snowmanType
            }
            if _snowmanType == .proper && !_gameCompleted {
                // print("snowman found")
                context.soundPlayer.playSound("bas_win", volume: 0.5)
                _gameCompleted = true
                _rocketShip.infiniteFuel = true
                onGameCompleted.invoke { $0() }
            }
        }

        for particle in _particles {
            particle.update(context)
        }
        _projectiles.removeAll { $0.isOutsideOfBounds(_arenaBounds.bounds) || $0.isDestroyed }
        _asteroids.removeAll { $0.isDestroyed() }
        _particles.removeAll { $0.isDestroyed }

        if !_shipDestroyed && _rocketShip.isDestroyed {
            context.soundPlayer.playSound("bas_gameover", volume: 1.0)
            _particles.append(contentsOf: Particle.explosion(position: _rocketShip.position, velocity: _rocketShip.velocity, 
                color: Color("#FF7777")!, particleSize: 24.0, particleCount: 10, minDuration: 0.2, maxDuration: 0.4))
            _shipDestroyed = true
        }
    }

    enum SnowmanType {
        case none
        case improper
        case proper
    }

    func checkIfSnowman(asteroid: Asteroid, asteroidsNeededBelow: Int, isProper: Bool) -> SnowmanType {
        if !asteroid.isSettled {
            return .none
        }
        var isProper = isProper
        if !asteroid.isSnow {
            isProper = false
        }

        if asteroidsNeededBelow == 0 {
            if case .platform = asteroid.groundObject {
                return isProper ? .proper : .improper
            }
        }
        else {
            if case .asteroid(let otherAsteroid) = asteroid.groundObject {
                if asteroid.radius >= otherAsteroid.radius {
                    isProper = false
                }
                return checkIfSnowman(asteroid: otherAsteroid, asteroidsNeededBelow: asteroidsNeededBelow - 1, isProper: isProper)
            }
        }
        return .none
    }

    func spawnAsteroid(gridRows: Int, difficulty: Double, type: Asteroid.AsteroidType, outsideOfBounds: Bool) -> Asteroid {
        let resourceChance = type == .background ? 0.0 : 0.2 + 0.2 * Double(PlayerData.shared.upgradeLevel(type: .moreOreOnAsteroids))
        let shape = AsteroidShape.randomShape(rows: gridRows, cols: gridRows, resourceChance: resourceChance, uniform: difficulty < 0.5)

        let rotation: Angle = .degrees(Double.random(in: 0.0...360.0))
        var rotationSpeed: Angle = .zero//.degrees(Double.random(in: -10.0...10.0))

        var position: Vector2 = .zero
        if outsideOfBounds {
            position = Vector2(Double.random(in: 0.0..._arenaBounds.bounds.size.x), -shape.containingRadius)
        }
        else {
            while true {
                position = Vector2(
                    Double.random(in: _arenaBounds.bounds.xMin..._arenaBounds.bounds.xMax), 
                    Double.random(in: _arenaBounds.bounds.yMin..._arenaBounds.bounds.yMax)
                )
                if type == .background {
                    break
                }
                if (position - _rocketShip.position).magnitude() > shape.containingRadius + 100 {
                    break
                }
            }
        }

        var direction = Vector2(angle: .degrees(Double.random(in: 45.0...135.0)))
        if _spawnedAsteroidCount % 2 == 0 {
            direction.y *= -1.0
        }
        // var velocity = direction * Double.random(in: 40.0...90.0)
        // velocity *= 1.0 + Double.random(in: 0.0...Double(PlayerData.shared.upgradeLevel(type: .dangerLevel) - 1) * 0.5)
        
        var velocity: Vector2 = Vector2(Double.random(in: -80.0...80.0), Double.random(in: 50.0...100.0))
        if type == .background {
            velocity.x *= 0.5
            rotationSpeed *= 0.5
        }

        let asteroid = Asteroid(type: type, shape: shape, difficulty: difficulty)
        asteroid.initPosition(position, rotation: rotation, baseRotationSpeed: rotationSpeed, startRotationSpeed: rotationSpeed, velocity: velocity)
        _asteroids.append(asteroid)
        _spawnedAsteroidCount += 1
        return asteroid
    }   

    func randomizeTimeToAsteroidSpawn() {
        _timeToAsteroidSpawn = 10.0 / Double(PlayerData.shared.upgradeLevel(type: .dangerLevel))
    }

    func randomAsteroidDifficulty() -> Double {
        // let minDifficulty = Math.lerp(0.0, 0.5, by: _timeSinceGameStarted / 120.0)
        // let maxDifficulty = Math.lerp(0.0, 1.0, by: _timeSinceGameStarted / 60.0)
        // var difficulty = Double.random(in: minDifficulty...maxDifficulty)
        // difficulty = round(difficulty * 10.0) / 10.0
        // return difficulty

        if Double.random(in: 0.0...1.0) < 0.75 {
            return 0.0
        }
        else {
            return 1.0
        }

        // let level = PlayerData.shared.upgradeLevel(type: .moreValuableAsteroids)
        // if level == 1 {
        //     return 0.0
        // }
        // if level >= 3 &&  Double.random(in: 0.0...1.0) < 0.03 * Double(level) {
        //     return 1.0
        // }
        // if Double.random(in: 0.0...1.0) < 0.1 * Double(level) {
        //     return 0.5
        // }
        // return 0.0
    }

    func renderStat(_ context: RenderContext, label: String, value: String, valueColor: Color? = nil, renderPosition: inout Vector2) {
        let statBox = GameStatBox()
        statBox.label = label
        statBox.value = value
        statBox.renderPosition = renderPosition
        if let valueColor {
            statBox.valueColor = valueColor
        }
        statBox.render(context)
        renderPosition.y += statBox.renderSize.y + 10.0
    }

    func render(_ context: RenderContext) {
        _grabber?.render(context)
        for asteroid in _asteroids {
            asteroid.render(context)
        }
        if !_shipDestroyed {
            _rocketShip.render(context)
        }
        for projectile in _projectiles {
            projectile.render(context)
        }
        for particle in _particles {
            particle.render(context)
        }

        // for asteroid in _asteroids {
        //     if let groundObject = asteroid.groundObject {
        //         if case .asteroid(let otherAsteroid) = groundObject {
        //             let direction = (otherAsteroid.position - asteroid.position).direction()!
        //             context.renderer.renderObject(RenderObject.line(
        //                 from: asteroid.position, 
        //                 to: otherAsteroid.position - direction * otherAsteroid.radius, 
        //                 width: 5.0, 
        //                 color: Color("#007700")!, 
        //                 depth: 0.0
        //             ))
        //         }
        //         else if case .platform = groundObject {
        //             context.renderer.renderObject(RenderObject.line(
        //                 from: asteroid.position, 
        //                 to: asteroid.position + Vector2(0, asteroid.radius), 
        //                 width: 5.0, 
        //                 color: Color("#007700")!, 
        //                 depth: 0.0
        //             ))
        //         }
        //     }
        // }

        for popupText in _popupTexts {
            context.renderer.renderObject(popupText)
        }

        context.renderer.renderObject(RenderObject.rectangle(_platform, color: Color("#000000")!))
        for (p1, p2) in _platform.boundaryLineSegments() {
            context.renderer.renderObject(RenderObject.line(
                from: p1, 
                to: p2, 
                width: 5.0, 
                color: Color("#777777")!, 
                depth: 0.0)
            )
        }
        _arenaBounds.render(context)

        var statsRenderPosition = _arenaBounds.bounds.min + Vector2(20.0, 20.0)
        // renderStat(context, label: "HULL", value: "\(Int(ceil(_rocketShip.health)))", renderPosition: &statsRenderPosition)
        let fuelColor = Color.lerp(Color("#777777")!, Color("#FF7777")!, by: Math.inverseLerp(50.0, 0.0, from: _rocketShip.fuel))
        renderStat(context, label: "FUEL", value: "\(Int(floor(_rocketShip.fuel)))", valueColor: fuelColor, renderPosition: &statsRenderPosition)
        // renderStat(context, label: "POWER", value: "\(Int(floor(_rocketShip.energy)))", renderPosition: &statsRenderPosition)
        // renderStat(context, label: "ORE", value: "\(PlayerData.shared.ore)", renderPosition: &statsRenderPosition)

        if _rocketShip.fuel <= 0.0 {
            let text = "You are out of fuel!"
            let position = _arenaBounds.bounds.center + Vector2(0.0, -200.0)

            context.renderer.renderObject(RenderObject(
                transform: Transform2D(translation: position, rotation: .zero, scale: .one), 
                color: Color("#FF7777")!, 
                data: .text(text: text, fontSize: 24.0)
            ))
        }

        if !_rocketShip.hasStarted {
            let text = "Maneuver with [Arrow Keys], use your grabber with [Space].";

            let position = _arenaBounds.bounds.center + Vector2(0.0, -200.0)

            context.renderer.renderObject(RenderObject(
                transform: Transform2D(translation: position, rotation: .zero, scale: .one), 
                color: Color("#777777")!, 
                data: .text(text: text, fontSize: 24.0)
            ))
        }

        do {
            let text = switch _snowmanType {
                case .none:
                    "BUILD A\n\n\nSNOWMAN"
                case .improper:
                    "THAT'S NOT A\n\n\nPROPER SNOWMAN :("
                case .proper:
                    "NICE!\n\n\nTHAT'S A PROPER\n\n\nSNOWMAN!"
            }

            let position = _platform.center + Vector2(0.0, -70.0)

            context.renderer.renderObject(RenderObject(
                transform: Transform2D(translation: position, rotation: .zero, scale: .one), 
                color: Color(_gameCompleted ? "#FFFFFF" : "#777777")!, 
                data: .text(text: text, fontSize: 24.0)
            ))
        }

        do {
            let text = "Press [Esc]\n\n\nto restart"

            let position = _platform.center + Vector2(0.0, 70.0)

            context.renderer.renderObject(RenderObject(
                transform: Transform2D(translation: position, rotation: .zero, scale: .one), 
                color: Color("#777777")!, 
                data: .text(text: text, fontSize: 24.0)
            ))
        }

    }
}
