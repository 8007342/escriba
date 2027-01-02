// How well Apple's on-device model judges whether another word fits a gap.
// Research only, no part of the app. See docs/research/apple-on-device-model.md.
//
//   swiftc -O -parse-as-library tool/ios/gap_judge/main.swift -o /tmp/gap_judge
//   /tmp/gap_judge about
//   /tmp/gap_judge time
//   /tmp/gap_judge ask TRIAL_DIR WAY odd|even LANG [--wrong]
//
// TRIAL_DIR holds en.txt, es.txt ... (tool/scribbles/also/trial, its README
// explains the marks). Choose a wording by the odd gaps only.
import Foundation
import FoundationModels

let names = ["en": "English", "es": "Spanish", "fr": "French", "ar": "Arabic", "ko": "Korean"]

struct Case {
  let lang: String, text: String, seed: String, word: String, sort: Character
  var good: Bool { sort == "=" || sort == "+" }
  var gap: String { text.replacingOccurrences(of: "{}", with: "____") }
  func filled(_ w: String) -> String { text.replacingOccurrences(of: "{}", with: w) }
}

func cases(_ dir: String, _ lang: String, odd: Bool) throws -> [Case] {
  var out: [Case] = [], n = 0, text = "", seed = ""
  for line in try String(contentsOfFile: "\(dir)/\(lang).txt", encoding: .utf8).split(separator: "\n") {
    if line.hasPrefix("@") {
      n += 1
      let p = line.dropFirst().split(separator: "|").map { $0.trimmingCharacters(in: .whitespaces) }
      (text, seed) = (p[0], p[1])
    } else if (n % 2 == 1) == odd {
      for w in line.dropFirst().split(whereSeparator: { $0 == "," || $0 == "、" }) {
        let word = w.trimmingCharacters(in: .whitespaces)
        if !word.isEmpty { out.append(Case(lang: lang, text: text, seed: seed, word: word, sort: line.first!)) }
      }
    }
  }
  return out
}

// A named field, never a bare Bool: generating: Bool.self said true to every
// word here, even "blue" for "meal", while a field or a yes/no choice did not.
@Generable struct Fit {
  @Guide(description: "true if the word fits the gap") var fits: Bool
}
@Generable struct Sound {
  @Guide(description: "true if the sentence is correct and natural") var good: Bool
}
@Generable struct Parts {
  @Guide(description: "true if every form is right there: gender, number, article, verb form, particle, kind of word") var grammar: Bool
  @Guide(description: "true if a native speaker could naturally say the finished text with this word, though its meaning may differ a little") var meaning: Bool
}
@Generable struct Thought {
  @Guide(description: "one short sentence about the grammar of the learner's word in the text") var grammar: String
  @Guide(description: "one short sentence about the meaning of the finished text") var meaning: String
  @Guide(description: "true if a native reader would find the finished text faultless") var fits: Bool
}

let rules = """
  You are a kind and careful %@ teacher. A learner fills a gap in a text. The text was written with one word, but any other word is accepted when a native reader would find the finished text faultless.
  Say true when every form is right (gender, number, article, verb form, particle) and the whole text still makes sense. The word may mean something a little different from the original one.
  Say false when there is any mistake of grammar, the word is of the wrong kind, the word is not what one says there, or it goes against another part of the text.
  """
let shots = """

  Examples:
  "The [puppy] is barking at the cat." Original: dog. true
  "The [dogs] is barking at the cat." Original: dog. false
  "The [bird] is barking at the cat." Original: dog. false
  "My coffee is cold. I want a [fresh] one." Original: hot. true
  "My coffee is cold. I want a [heat] one." Original: hot. false
  "She bought a [cake] for her birthday party." Original: dress. true
  "She bought a [clothes] for her birthday party." Original: dress. false
  """

let ways = ["plain", "parts", "shots", "think", "finished", "apart"]
let options = GenerationOptions(samplingMode: .greedy, maximumResponseTokens: 200)

/// A new session for every question: no answer may colour the next one.
func judge(_ way: String, _ c: Case) async throws -> Bool {
  let name = names[c.lang]!
  let asked = "Text: \(c.filled("[" + c.word + "]"))\nOriginal word: \(c.seed)\nLearner: \(c.word)"
  switch way {
  case "plain":
    return try await LanguageModelSession().respond(
      to: "\(name) sentence with a gap: \"\(c.gap)\"\nThe missing word is \"\(c.seed)\". A learner wrote \"\(c.word)\" instead. Does it fit as well?",
      generating: Fit.self, options: options).content.fits
  case "parts":
    let p = try await LanguageModelSession(instructions: String(format: rules, name)).respond(
      to: asked, generating: Parts.self, options: options).content
    return p.grammar && p.meaning
  case "shots":
    return try await LanguageModelSession(instructions: String(format: rules, name) + shots).respond(
      to: asked, generating: Fit.self, options: options).content.fits
  case "think":
    return try await LanguageModelSession(instructions: String(format: rules, name)).respond(
      to: asked, generating: Thought.self, options: options).content.fits
  case "finished":  // the seeded word is not mentioned
    return try await LanguageModelSession().respond(
      to: "Is this a correct and natural \(name) sentence?\n\(c.filled(c.word))",
      generating: Sound.self, options: options).content.good
  case "apart":  // two questions that do not know of each other; the second only after a yes
    let grammar = try await LanguageModelSession(instructions: "You proofread \(name). Look only at grammar: agreement of gender and number, articles, verb forms, particles and the kind of word.").respond(
      to: "Is this written without any mistake of grammar?\n\(c.filled(c.word))", generating: Sound.self, options: options).content.good
    guard grammar else { return false }
    return try await LanguageModelSession(instructions: "You read \(name) texts as a native speaker. Look only at the meaning.").respond(
      to: "Is this something a person would naturally say, with every part agreeing with the others?\n\(c.filled(c.word))", generating: Sound.self, options: options).content.good
  default: fatalError("unknown way \(way)")
  }
}

func seconds(_ d: Duration) -> Double { Double(d.components.seconds) + Double(d.components.attoseconds) / 1e18 }

@main struct Main {
  static func main() async throws {
    setvbuf(stdout, nil, _IOLBF, 0)
    let a = CommandLine.arguments.dropFirst().map { $0 }
    let model = SystemLanguageModel.default
    switch a.first {
    case "about":
      print("availability: \(model.availability)")
      if #available(macOS 27.0, *) { print("variant: \(model.variant.displayName)") }
      print("context: \(model.contextSize) tokens")
      for l in ["en", "es", "fr", "ar", "he", "ko"] { print("\(l): \(model.supportsLocale(Locale(identifier: l)))") }
    case "time":
      let c = Case(lang: "en", text: "We had a big {} at noon and then a nap.", seed: "meal", word: "lunch", sort: "=")
      for way in ways {
        var t: [Double] = []
        for _ in 0..<6 {
          let s = ContinuousClock.now
          _ = try await judge(way, c)
          t.append(seconds(ContinuousClock.now - s))
        }
        print(way, t.map { String(format: "%.2f", $0) }.joined(separator: " "))
      }
    case "ask" where a.count >= 5:
      let (way, lang, wrong) = (a[2], a[4], a.contains("--wrong"))
      var n: [Character: Int] = [:], right: [Character: Int] = [:], failed: [String] = [], times: [Double] = []
      var fr = 0, good = 0, fa = 0, bad = 0
      for c in try cases(a[1], lang, odd: a[3] == "odd") {
        let s = ContinuousClock.now
        do {
          let yes = try await judge(way, c)
          times.append(seconds(ContinuousClock.now - s))
          n[c.sort, default: 0] += 1
          if yes == c.good { right[c.sort, default: 0] += 1 } else if wrong { print("  \(yes ? "ACCEPTED" : "REFUSED ") \(c.sort) \(c.word) [\(c.seed)] \(c.text)") }
          if c.good { good += 1; if !yes { fr += 1 } } else { bad += 1; if yes { fa += 1 } }
        } catch {
          failed.append("\(c.sort) \(c.word) [\(c.seed)]: \(String(describing: error).prefix(160))")
        }
      }
      times.sort()
      let kinds = "=+~-gx0".map { "\($0) \(right[$0] ?? 0)/\(n[$0] ?? 0)" }.joined(separator: "  ")
      print("\(way) \(lang) \(a[3]): refused \(fr)/\(good) fitting, accepted \(fa)/\(bad) wrong, \(failed.count) errors, median \(String(format: "%.2f", times.isEmpty ? 0 : times[times.count / 2])) s | right by mark: \(kinds)")
      for f in failed { print("  ERROR \(f)") }
    default:
      print("about | time | ask TRIAL_DIR \(ways.joined(separator: "|")) odd|even LANG [--wrong]")
    }
  }
}
