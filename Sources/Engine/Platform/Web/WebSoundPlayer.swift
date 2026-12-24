import Foundation
import JavaScriptKit

public class WebPlayingAudio {
    public var audio: JSValue
    var _volume: Double

    public init(audio: JSValue, volume: Double = 1.0) {
        self.audio = audio
        self._volume = volume
        audio.volume = volume.jsValue
    }

    public func stop() {
        _ = audio.pause()
        _ = audio.remove()
    }

    public var volume: Double {
        get {
            return _volume
        }
        set {
            _volume = Math.clamp01(newValue)
            audio.volume = _volume.jsValue
        }
    }
}

public class WebSoundPlayer {
    public var volume: Double = 1.0

    public init() {
    }

    public func playSound(_ name: String, volume: Double = 1.0, pitch: Double = 1.0, pitchVariance: Double = 0.1, looping: Bool = false, extension: String = "wav") -> WebPlayingAudio {
        let filePath = "./resources/\(name).\(`extension`)"
        let Audio = JSObject.global.Audio.object!
        let audio = Audio.new(filePath).jsValue
        audio.volume = (self.volume * volume).jsValue
        audio.playbackRate = (pitch * Double.random(in: 1.0 / (1.0 + pitchVariance)...(1.0 + pitchVariance))).jsValue
        audio.preservesPitch = false.jsValue
        audio.loop = looping.jsValue
        _ = audio.play()
        return WebPlayingAudio(audio: audio, volume: self.volume * volume)
    }
}
