import Foundation
import Engine

class Grabber {
    let _rocketShip: RocketShip
    let _startPosition: Vector2
    var _position: Vector2
    var _velocity: Vector2
    var _isDone: Bool = false
    var _asteroid: Asteroid? = nil

    var isDone: Bool { _isDone }
    var isAttached: Bool { _asteroid != nil }
    var position: Vector2 { _position }

    init(rocketShip: RocketShip, startPosition: Vector2, velocity: Vector2) {
        _rocketShip = rocketShip
        _startPosition = startPosition
        _position = startPosition
        _velocity = velocity
    }

    public func attach(asteroid: Asteroid) {
        _asteroid = asteroid
        asteroid.isGrabbed = true
    }

    func update(_ context: UpdateContext) {
        if let asteroid = _asteroid {
            _attachedUpdate(context, asteroid)
        }
        else {
            let deltaTime = context.frameTime.deltaSeconds
            _position += _velocity * deltaTime
            if (_position - _startPosition).magnitude() > 150.0 {
                _isDone = true
            }
        }
    }

    func _attachedUpdate(_ context: UpdateContext, _ asteroid: Asteroid) {
        let deltaTime = context.frameTime.deltaSeconds

        let targetLength = asteroid.radius + _rocketShip.radius + 50
        let delta = asteroid.position - _rocketShip.position

        let currentLength = delta.magnitude()
        let direction = delta.direction() ?? .zero

        // let acceleration = direction * (targetLength - currentLength) * 40.0
        // let damping = -_asteroid.velocity * 10

        // _asteroid.addImpulse(acceleration * deltaTime + damping * deltaTime)

        // _rocketShip.addImpulse(-acceleration * 0.2 * deltaTime)

        let stiffness = 10.0
        let dampingRatio = 0.4
        let damping = 2.0 * sqrt(stiffness) * dampingRatio

        let displacement = Math.clamp(targetLength - currentLength, min: -100.0, max: 0.0)
        let relativeVelocity = asteroid.velocity - _rocketShip.velocity
        let velocityAlongSpring = Vector2.dot(relativeVelocity, direction)
        let springAcceleration = displacement * stiffness - velocityAlongSpring * damping

        let sidewaysDirection = direction.turned90(towards: WindingDirection.positiveAngle)
        let velocitySideways = sidewaysDirection * Vector2.dot(asteroid.velocity, sidewaysDirection)
        let sidewaysDamping = -velocitySideways * 0.05
        // let sidewaysDamping: Vector2 = .zero

        asteroid.addImpulse(direction * springAcceleration * deltaTime + sidewaysDamping * deltaTime)
        _rocketShip.addImpulse(-direction * (springAcceleration * 0.5 * deltaTime))
        asteroid.isGrabbed = true

        _position = asteroid.position - direction * asteroid.radius
    }

    func render(_ context: RenderContext) {
        let direction = (_position - _rocketShip.position).direction() ?? .zero
        let line = RenderObject.line(
            from: _rocketShip.position + direction * _rocketShip.radius, 
            to: _position, 
            width: 2.0, 
            color: Color("#88CCFF")!, 
            depth: 0.0)
        context.renderer.renderObject(line)
    }
}
