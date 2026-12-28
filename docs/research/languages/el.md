# Greek (el), track `grek`: notes

## Alphabet and its authority
- 24 letters α-ω, fixed since antiquity; the modern standard is the monotonic system (one accent, the
  tonos), official since 1982. Code points and case pairs from the Unicode Greek and Coptic block.
- The file has 32 entries: the 24 letters, final sigma ς (own entry, no capital), and the seven
  stressed vowels ά έ ή ί ό ύ ώ as precomposed NFC letters (U+03AC-03CE), because nearly every word of
  two or more syllables needs one.
- Not included: ϊ ϋ ΐ ΰ (dialytika). No word in the list needs them; add them with the first word that does.

## Choices made
- Teaching order: (1) letters that look and sound like Latin ones (α ο ε ι κ τ μ), (2) frequent new
  shapes (ν π ρ σ ς λ), (3) the tonos on known vowels, (4) the second and third letters for /i/ and /o/
  (η υ ω), (5) consonants whose sound surprises (δ γ β θ φ χ ζ ξ ψ). After group 2 words such as
  πόρτα, νότα, μάτι, ένα open as soon as the tonos arrives.
- Transliteration: ELOT 743 (= ISO 843 type 2, the Greek passport standard) for single letters, acute
  kept for stress, digraphs written as pronounced (see `unsure` in the JSON for the exact rules).
- Verbs in the 1st person singular (the Greek dictionary form), colours in the neuter.
- Digraphs (ου αι ει οι υι, μπ ντ γκ γγ τσ τζ, αυ ευ) are not entries: they are two known letters to
  write. They live in the notes of the letters; a later version could teach them as reading rules.

## Sounds that surprise
- β is v, δ is th of "this", γ is a soft gh (y before e/i); b, d, g are written μπ, ντ, γκ.
- η, ι, υ, ει, οι all sound /i/; ο and ω both /o/; αι sounds /e/. Spelling cannot be heard.
- False friends by shape: ν (n, not v), ρ (r, not p), η (i, not n), χ (kh, not x), ω (o, not w), Η Ρ Χ Β.
- αυ/ευ are av/ev before vowels and voiced consonants, af/ef before voiceless ones (αυτί aftí, αύριο ávrio).

## Handwriting facts (model font, grader, stroke order)
- The tonos is a short, nearly vertical or slightly right-leaning stroke above the vowel, written
  after the letter (often after the whole word, like a dot on i). Its angle and length vary a lot; the
  grader should accept anything from a dot to a clear acute and should not compare its exact shape.
  On capitals it stands to the upper left (Ά), and words in all capitals drop it.
- School print (taught in the first primary-school book) is upright and unjoined; adult hands join
  loosely. Shapes that differ from a sans font: α is one stroke like a fish loop; κ is often written
  in the cursive form ϰ; π sometimes as a rounded bar over two short legs or as ϖ; τ may get a hooked foot; ν is pointed (v) and υ round (u): this is the pair graders confuse most; θ is often a
  loop ("ϑ"); φ can be the closed loop-and-stem form or the open "ϕ/φ" form; ε is written as a reversed
  3 in one stroke; ζ and ξ start with a bar or hook at the top and end in a tail below the line.
- Descenders: γ ζ η μ ξ ρ ς φ χ ψ and β go below the line; β δ ζ θ λ ξ φ ψ rise above x-height.
  Line-relative position is the only difference between some pairs (ρ/σ start, ν/υ), so the grader
  needs the baseline.
- Stroke order as commonly taught: top to bottom, left to right; α ο σ start at the top right and go
  counter-clockwise (σ ends with its bar to the right); ρ starts at the bottom of its stem and goes up
  into the bowl in one stroke; μ starts with its long left stem from the top; λ long stroke first;
  ς is one stroke like a c with a tail. No official national stroke chart was found in the time
  available: these come from general description, not from an opened school source.
- Noto Sans (already the app's Latin/Cyrillic print font) covers every code point used; the repo's
  subset holds only a few Greek letters, so `tool/fonts/subset.sh` has to be rerun after the pack is added.

## What is unsure
- The handwriting and stroke-order points above (no school primer opened; ask a Greek teacher).
- Whether the tonos vowels should be separate items or forms of their base vowel.
- Variants (μέρα/ημέρα, άντρας/άνδρας, μιλάω/μιλώ, επτά/εφτά): the more colloquial or the dictionary
  headword was chosen case by case.

## A native speaker should check first
1. ήρεμος (calm), σχέδιο (pattern), μαλλί (yarn), αγώνας (match), χρήματα (money): meaning fits the domain word?
2. Transliteration of μπ/ντ/γκ inside words (mb/nd/ng) and of αι/ει/οι (kept ai/ei/oi).
3. The model shapes of κ, π, θ, φ, ν/υ against what children are taught today.

## Sources
- Unicode charts U+0370 (Unicode-3.0). Wikipedia: Greek alphabet, Greek orthography, Romanization of
  Greek (CC BY-SA 4.0). Wiktionary was unreachable (connection reset): 117 words agree exactly with
  Greek Wikipedia titles reached through interlanguage links; the rest rest on my own knowledge.
