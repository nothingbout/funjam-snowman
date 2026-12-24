import Foundation
import Engine

class SceneManager {
    private var _initialized: Bool = false
    private var _mainMenuScene: MainMenuScene
    private var _stationScene: StationScene? = nil
    private var _gameScene: AsteroidsGameScene? = nil
    private var _gotoMainMenuScene: Bool = false
    private var _gotoStationScene: Bool = false
    private var _gotoGameScene: Bool = false

    private var _currentMusicName: String? = nil
    private var _currentMusic: WebPlayingAudio? = nil
    private var _fadingOutMusics: [WebPlayingAudio] = []

    init() {
        _mainMenuScene = MainMenuScene()
        _mainMenuScene.onStartGame.addListener { [weak self] in
            self?._gotoGameScene = true
        }
        _mainMenuScene.onStation.addListener { [weak self] in
            self?._gotoStationScene = true
        }
        _gotoGameScene = true
    }

    func playMusic(_ context: UpdateContext, _ name: String, volume: Double = 1.0) {
        if _currentMusicName == name {
            return
        }
        if let currentMusic = _currentMusic {
            _fadingOutMusics.append(currentMusic)
        }
        _currentMusicName = name
        _currentMusic = context.soundPlayer.playSound(name, volume: volume, looping: true, extension: "mp3")
    }
    
    func update(_ context: UpdateContext) {
        if !_initialized {
            _initialized = true
            PlayerData.load(storage: context.storage)
        }

        for music in _fadingOutMusics {
            music.volume -= 0.3 * context.frameTime.deltaSeconds
            if music.volume <= 0.0 {
                music.stop()
            }
        }
        _fadingOutMusics.removeAll { $0.volume <= 0.0 }

        if _gotoMainMenuScene {
            _gotoMainMenuScene = false
            PlayerData.shared.save(storage: context.storage)
            _gameScene = nil
            _stationScene = nil
            _mainMenuScene.update(context)
        }

        if _gotoStationScene {
            _gotoStationScene = false
            PlayerData.shared.save(storage: context.storage)
            _gameScene = nil
            _stationScene = StationScene()
            _stationScene?.onStartGame.addListener { [weak self] in
                self?._gotoGameScene = true
            }
            _stationScene?.onMainMenu.addListener { [weak self] in
                self?._gotoMainMenuScene = true
            }
        }

        if _gotoGameScene {
            _gotoGameScene = false
            PlayerData.shared.save(storage: context.storage)
            _stationScene = nil
            _gameScene = AsteroidsGameScene()
            _gameScene?.onGameOver.addListener { [weak self] in
                self?._gotoGameScene = true
            }
            _gameScene?.onRocketShipStarted.addListener { [weak self] in
                self?.playMusic(context, "snowman")
            }
            _gameScene?.onRocketShipDestroyed.addListener { [weak self] in
                self?.playMusic(context, "snowman_menu")
            }
            _gameScene?.onGameCompleted.addListener { [weak self] in
                self?.playMusic(context, "snowman_menu")
            }
            playMusic(context, "snowman_menu")
        }

        if let stationScene = _stationScene {
            stationScene.update(context)
        }
        else if let gameScene = _gameScene {
            gameScene.update(context)
        }
        else {
            _mainMenuScene.update(context)
        }
    }

    func render(_ context: RenderContext) {
        if let gameScene = _gameScene {
            gameScene.render(context)
        }
        else if let stationScene = _stationScene {
            stationScene.render(context)
        }
        else {
            _mainMenuScene.render(context)
        }
    }
}
