import AVFoundation
import Flutter

/// Speaks with the voices of the device and plays the app's own short sounds.
/// The Dart side is lib/audio/speech_native.dart.
final class SpeechChannel: NSObject, AVSpeechSynthesizerDelegate {
  private let synthesizer = AVSpeechSynthesizer()
  private let channel: FlutterMethodChannel
  /// Each utterance answers its own call, so a word cancelled late never
  /// ends the one after it. `id` is the caller's, sent back with every word.
  private var waiting: [ObjectIdentifier: (id: Int, result: FlutterResult)] = [:]
  private var player: AVAudioPlayer?

  init(messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(name: "escriba/speech", binaryMessenger: messenger)
    super.init()
    synthesizer.delegate = self
    // Ambient: other apps' music goes on, and Silent Mode is respected.
    try? AVAudioSession.sharedInstance().setCategory(.ambient)
    // The channel keeps this object: the handler refers to it.
    channel.setMethodCallHandler { self.handle($0, $1) }
  }

  /// The voices that may teach: no joke voices, and not the learner's own.
  private static func voices() -> [AVSpeechSynthesisVoice] {
    AVSpeechSynthesisVoice.speechVoices().filter { voice in
      if #available(iOS 17.0, *), !voice.voiceTraits.isDisjoint(with: [.isNoveltyVoice, .isPersonalVoice]) { return false }
      return !voice.identifier.hasPrefix("com.apple.speech.synthesis.voice.")
    }
  }

  /// Premium, then enhanced, then the one the system would take; the tinny
  /// Eloquence voices only when the language has no other.
  private static func best(_ language: String) -> AVSpeechSynthesisVoice? {
    let usual = AVSpeechSynthesisVoice(language: language)?.identifier
    func score(_ voice: AVSpeechSynthesisVoice) -> Int {
      if voice.identifier.contains("eloquence") { return -1 }
      return voice.quality.rawValue * 2 + (voice.identifier == usual ? 1 : 0)
    }
    return voices().filter { $0.language == language }.max { score($0) < score($1) }
  }

  private func handle(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any] ?? [:]
    switch call.method {
    case "languages":
      result(Array(Set(Self.voices().map(\.language))).sorted())
    case "speak":
      guard let text = args["text"] as? String, let language = args["language"] as? String,
        let voice = Self.best(language)
      else { return result(false) }
      let utterance = AVSpeechUtterance(string: text)
      utterance.voice = voice
      utterance.rate = Float(args["rate"] as? Double ?? Double(AVSpeechUtteranceDefaultSpeechRate))
      utterance.pitchMultiplier = Float(args["pitch"] as? Double ?? 1)
      waiting[ObjectIdentifier(utterance)] = (args["id"] as? Int ?? 0, result)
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
    DispatchQueue.main.async { self.waiting.removeValue(forKey: ObjectIdentifier(utterance))?.result(spoken) }
  }

  private func tell(_ method: String, _ utterance: AVSpeechUtterance, _ start: Int) {
    DispatchQueue.main.async {
      guard let id = self.waiting[ObjectIdentifier(utterance)]?.id else { return }
      self.channel.invokeMethod(method, arguments: ["id": id, "start": start])
    }
  }

  func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didStart utterance: AVSpeechUtterance) {
    tell("started", utterance, 0)
  }

  /// The range counts UTF-16, as Dart does.
  func speechSynthesizer(
    _ synthesizer: AVSpeechSynthesizer, willSpeakRangeOfSpeechString range: NSRange, utterance: AVSpeechUtterance
  ) {
    tell("word", utterance, range.location)
  }

  func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
    finish(utterance, true)
  }

  func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
    finish(utterance, false)
  }
}
