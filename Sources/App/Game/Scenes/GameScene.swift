import Foundation
import Engine

class GroundCell {
    private let _object: RenderObject

    init(position: Vector2, size: Double) {
        _object = RenderObject(
            transform: Transform2D(translation: position, rotation: .zero, scale: .one),
            color: Color("#ffffff")!,
            data: .text(text: "#", fontSize: size)
        )
    }

    func render(_ context: RenderContext) {
        context.renderer.renderObject(_object)
    }
}

class GroundLayer {
    private let _object: RenderObject
    private let _rows: Int
    private let _cols: Int
    private let _cellHeight: Double

    private var _buffer: [UInt16]

    let fullBlock: UInt16 = UInt16(Unicode.Scalar("█").value) 
    let snowBlock: UInt16 = UInt16(Unicode.Scalar("x").value) 
    let emptyBlock: UInt16 = UInt16(Unicode.Scalar(" ").value) 

    init(position: Vector2, cellHeight: Double, rows: Int, cols: Int) {
        _cellHeight = cellHeight
        _rows = rows
        _cols = cols

        _buffer = Array(repeating: 0, count: rows * (cols + 1))

        _object = RenderObject(
            transform: Transform2D(translation: position, rotation: .zero, scale: .one),
            color: Color("#ffffff")!,
            data: .text(text: "", fontSize: cellHeight)
        )

        for row in 0..<_rows {
            for col in 0..<_cols+1 {
                let idx = row * (_cols + 1) + col
                if col == _cols {
                    _buffer[idx] = UInt16(UInt8(ascii: "\n"))
                    continue
                }

                if Double.random(in: 0.0...1.0) < 0.7 {
                    _buffer[idx] = emptyBlock
                } else {
                    _buffer[idx] = snowBlock
                }
            }
        }
        _object.data = .text(text: String(decoding: _buffer, as: UTF16.self), fontSize: _cellHeight)
    }

    func update(_ context: UpdateContext) {
    }

    func render(_ context: RenderContext) {
        context.renderer.renderObject(_object)
    }
}

class GameScene {
    private let _arenaBounds: ArenaBounds
    private var _gameStarted: Bool = false

    private var _groundCells: [GroundCell] = []
    private var _groundLayers: [GroundLayer] = []

    var onGameOver: Event<() -> Void> = Event()

    init() {
        _arenaBounds = ArenaBounds(topMargin: 20.0, otherMargins: 20.0)
    }
    
    func update(_ context: UpdateContext) {
        _arenaBounds.update(context)

        if !_gameStarted {
            _gameStarted = true

            // _populateGroundCells()
            _populateGroundLayers()
        }

        if context.inputState.keyboardKeyPressedState(.escape).isPressed {
            onGameOver.invoke { $0() }
            return
        }

        for groundLayer in _groundLayers {
            groundLayer.update(context)
        }
    }

    func render(_ context: RenderContext) {
        // print("render \(_groundCells.count) ground cells")
        for groundCell in _groundCells {
            groundCell.render(context)
        }

        for groundLayer in _groundLayers {
            groundLayer.render(context)
        }

        _arenaBounds.render(context)
    }

    private func _populateGroundLayers() {
        let cellHeight = 24.0
        let cellWidth = cellHeight * 0.59

        let rows = Int(_arenaBounds.bounds.size.y / cellHeight)
        let cols = Int(_arenaBounds.bounds.size.x / cellWidth)

        for x in 0..<4 {
            for y in 0..<4 {
                var position = _arenaBounds.bounds.center
                position.x += Double(x) * cellWidth / 4.0
                position.y += Double(y) * cellHeight / 4.0

                let layer = GroundLayer(position: position, cellHeight: cellHeight, rows: rows, cols: cols)
                _groundLayers.append(layer)
            }
        }
    }

    private func _populateGroundCells() {
        let cellSize = Vector2(30, 40)

        let columns = Int(_arenaBounds.bounds.size.x / cellSize.x)
        let rows = Int(_arenaBounds.bounds.size.y / cellSize.y)

        for x in 0..<columns {
            for y in 0..<rows {
                // let position = Vector2(
                //     Double.random(in: _arenaBounds.bounds.xMin..._arenaBounds.bounds.xMax), 
                //     Double.random(in: _arenaBounds.bounds.yMin..._arenaBounds.bounds.yMax)
                // )

                let position = _arenaBounds.bounds.min + Vector2(Double(x) * cellSize.x, Double(y) * cellSize.y)

                _groundCells.append(GroundCell(position: position, size: cellSize.y))
            }
        }
    }
}
