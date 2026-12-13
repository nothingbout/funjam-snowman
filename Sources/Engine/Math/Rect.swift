import Foundation

public struct Rect: Equatable, Hashable, Sendable {
    public var position: Vector2
    public var size: Vector2

    @inlinable public init(position: Vector2, size: Vector2) {
        self.position = position
        self.size = size
    }

    @inlinable public init(center: Vector2, size: Vector2) {
        self.init(position: center - size * 0.5, size: size)
    }

    @inlinable public static var zero: Rect { .init(position: .zero, size: .zero) }

    @inlinable public var center: Vector2 {
        get { position + size * 0.5 }
        set { position = newValue - size * 0.5 }
    }

    @inlinable public var min: Vector2 {
        get { Vector2(xMin, yMin) }
        set { xMin = newValue.x; yMin = newValue.y }
    }

    @inlinable public var max: Vector2 {
        get { Vector2(xMax, yMax) }
        set { xMax = newValue.x; yMax = newValue.y }
    }

    @inlinable public var xMin: Double {
        get { position.x }
        set { size.x -= newValue - position.x; position.x = newValue }
    }

    @inlinable public var yMin: Double {
        get { position.y }
        set { size.y -= newValue - position.y; position.y = newValue }
    }

    @inlinable public var xMax: Double {
        get { position.x + size.x }
        set { size.x = newValue - position.x }
    }

    @inlinable public var yMax: Double {
        get { position.y + size.y }
        set { size.y = newValue - position.y }
    }

    @inlinable public func contains(_ point: Vector2) -> Bool {
        return point.x >= xMin && point.x <= xMax && point.y >= yMin && point.y <= yMax
    }

    @inlinable public func outset(by amount: Double) -> Rect {
        return Rect(position: position - Vector2(amount, amount), size: size + Vector2(amount * 2.0, amount * 2.0))
    }

    public func boundaryLineSegments() -> [(Vector2, Vector2)] {
        return [
            (Vector2(xMin, yMin), Vector2(xMax, yMin)),
            (Vector2(xMax, yMin), Vector2(xMax, yMax)),
            (Vector2(xMax, yMax), Vector2(xMin, yMax)),
            (Vector2(xMin, yMax), Vector2(xMin, yMin)),
        ]
    }
}
