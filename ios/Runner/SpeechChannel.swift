import AVFoundation
import Flutter

/// Speaks with the voices of the device and plays the app's own short sounds.
/// The Dart side is lib/audio/speech_native.dart.
final class SpeechChannel: NSObject, AVSpeechSynthesizerDelegate {
  private let synthesizer = AVSpeechSynthesizer()
  /// Each utterance answers its own call, so a word cancelled late never
  /// ends the one after it.
  private var waiting: [ObjectIdentifier: FlutterResult] = [:]
  private var player: AVAudioPlayer?

  init(messenger: FlutterBinaryMessenger) {
    super.init()
    synthesizer.delegate = self
    // Ambient: other apps' music goes on, and Silent Mode is respected.
    try? AVAudioSession.sharedInstance().setCategory(.ambient)
    // The channel keeps this object: the handler refers to it.
    FlutterMethodChannel(name: "escriba/speech", binaryMessenger: messenger)
      .setMethodCallHandler { self.handle($0, $1) }
  }

  private func handle(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any] ?? [:]
    switch call.method {
    case "languages":
      result(Array(Set(AVSpeechSynthesisVoice.speechVoices().map(\.language))).sorted())
    case "speak":
      guard let text = args["text"] as? String, let language = args["language"] as? String,
        let voice = AVSpeechSynthesisVoice(language: language)
      else { return result(false) }
      let utterance = AVSpeechUtterance(string: text)
      utterance.voice = voice
      utterance.rate = Float(args["rate"] as? Double ?? Double(AVSpeechUtteranceDefaultSpeechRate))
      utterance.pitchMultiplier = Float(args["pitch"] as? Double ?? 1)
      waiting[ObjectIdentifier(utterance)] = result
      synthesizer.speak(utterance)
    case "stop":
      synthesizer.stopSpeaking(at: .immediate)
      result(nil)
    case "play":
      guard let wav = args["wav"] as? FlutterStandardTypedData else { return result(false) }
      player = try? AVAudioPlayer(data: wav.data)
      result(player?.play() ?? false)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func finish(_ utterance: AVSpeechUtterance, _ spoken: Bool) {
    DispatchQueue.main.async { self.waiting.removeValue(forKey: ObjectIdentifier(utterance))?(spoken) }
  }

  func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
    finish(utterance, true)
  }

  func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
    finish(utterance, false)
  }
}
