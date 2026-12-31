#!/usr/bin/env lua
-- enrich_v2.lua — upgrades assets/content/*.json to schema v2:
--   1. Adds explicit BCP-47 ttsLocale + ttsFallbacks to every pack.
--   2. Adds per-item tts cues {name, sound, carrier, ipa}.
--   3. Expands every target letter's examples[] to 3-5 position-tagged
--      (initial / medial / final) sample words mined from domains.json + shortWords.
--   4. Eliminates early-word dead zones in deva-hi (interleaves core vowels+consonants
--      + adds missing U+0949 ॉ) and hans/hant (real characters first, isolated strokes last).
--   5. Emits Hebrew's 14 niqqud from docs/research/content-seed/hebrew.json into hebr.json.
package.path = arg[0]:gsub("[^/]+$", "") .. "?.lua;" .. package.path
local json = require("json")

local root = arg[0]:gsub("[^/]+$", "") .. "../../"
local cdir = root .. "assets/content/"
local sdir = root .. "docs/research/content-seed/"

local function readf(p) local f = assert(io.open(p, "rb")); local s = f:read("a"); f:close(); return s end
local function writef(p, s) local f = assert(io.open(p, "wb")); f:write(s); f:close() end

local domains = json.decode(readf(cdir .. "domains.json"))

local TTS_LOCALES = {
  ["arab"] = { "ar-SA", { "ar-EG", "ar" } },
  ["cyrl-ru"] = { "ru-RU", { "ru" } },
  ["deva-hi"] = { "hi-IN", { "hi" } },
  ["hang-ko"] = { "ko-KR", { "ko" } },
  ["hans"] = { "zh-CN", { "zh-Hans", "zh" } },
  ["hant"] = { "zh-TW", { "zh-Hant", "zh-CN", "zh" } },
  ["hebr"] = { "he-IL", { "he" } },
  ["hira"] = { "ja-JP", { "ja" } },
  ["kana"] = { "ja-JP", { "ja" } },
  ["jpan-kanji"] = { "ja-JP", { "ja" } },
  ["latin"] = { "en-US", { "fr-FR", "es-ES" } },
}

local WORD_KEY = {
  ["arab"] = { sp = "ar", sw = "ar", swf = "text" },
  ["cyrl-ru"] = { sp = "ru", sw = "ru", swf = "text" },
  ["deva-hi"] = { sp = "hi", sw = "hi", swf = "text" },
  ["hang-ko"] = { sp = "ko", sw = "ko", swf = "text" },
  ["hans"] = { sp = "zh-Hans", sw = "zh", swf = "simplified" },
  ["hant"] = { sp = "zh-Hant", sw = "zh", swf = "traditional" },
  ["hebr"] = { sp = "he", sw = "he", swf = "text" },
  ["hira"] = { sp = "ja", sw = "ja", swf = "kana" },
  ["kana"] = { sp = "ja", sw = "ja", swf = "kana" },
  ["jpan-kanji"] = { sp = "ja", sw = "ja", swf = "kanji" },
}

-- Collect all candidate words for a pack from domains.shortWords + domains.domains
local function word_pool(pack_id)
  local wk = WORD_KEY[pack_id]
  if not wk then return {} end
  local out, seen = {}, {}
  local function push(text, translit, meanings, vocalized, tts)
    if not text or text == "" or seen[text] then return end
    seen[text] = true
    out[#out + 1] = {
      text = text,
      translit = translit or "",
      meanings = meanings or {},
      vocalized = vocalized,
      ttsText = tts,
    }
  end
  local sw = domains.shortWords and domains.shortWords[wk.sw] or {}
  for _, w in ipairs(sw) do
    local tr = w.translit or w.romanized or w.pinyin or w.romaji or ""
    local voc = w.vocalized or w.pointed
    local tts = w.ttsText or voc or w.stressed or w.kana
    push(w[wk.swf], tr, w.meaning, voc, tts)
  end
  for _, dom in ipairs(domains.domains or {}) do
    for _, w in ipairs(dom.words or {}) do
      local sp = w.spellings and w.spellings[wk.sp]
      if sp then
        local tr = sp.translit or sp.romanized or sp.pinyin or sp.romaji or ""
        local voc = sp.vocalized or sp.pointed
        local tts = sp.ttsText or voc or sp.stressed or sp.kana
        if pack_id == "hira" or pack_id == "kana" then
          push(sp.kana, tr, w.meanings, nil, sp.kana)
        else
          push(sp.text, tr, w.meanings, voc, tts)
        end
      end
    end
  end
  return out
end

-- Determine where glyph appears inside word: initial / medial / final / nil
local function glyph_position(word, glyph)
  if not word or not glyph or glyph == "" then return nil end
  local s, e = word:find(glyph, 1, true)
  if not s then return nil end
  if s == 1 then return "initial" end
  if e == #word then return "final" end
  return "medial"
end

-- Build explicit TTS cue for an item so bare consonants / signs / strokes speak cleanly.
local function build_tts(pack_id, it)
  local names = it.names or {}
  local cue = {}
  if it.sound and it.sound ~= "" then cue.ipa = it.sound end
  if pack_id == "arab" then
    cue.name = names.ar or it.glyph
    -- Attach fatha for clean consonant carrier syllable
    cue.carrier = it.kind == "letter" and (it.glyph .. "\u{064E}") or it.glyph
    cue.sound = cue.carrier
  elseif pack_id == "hebr" then
    cue.name = names.he or it.glyph
    cue.carrier = (it.kind == "letter" or it.kind == "final") and (it.glyph .. "\u{05B7}") or it.glyph
    cue.sound = cue.carrier
  elseif pack_id == "cyrl-ru" then
    cue.name = names.ru or it.glyph
    if it.kind == "sign" then
      cue.sound = names.ru or it.glyph
    else
      cue.sound = it.glyph
    end
  elseif pack_id == "deva-hi" then
    cue.name = it.glyph
    cue.sound = it.glyph
    if it.forms and it.forms.withKa then cue.carrier = it.forms.withKa end
  elseif pack_id == "hang-ko" then
    cue.name = names.ko or it.glyph
    if it.kind == "consonant" then
      cue.carrier = names.ko or it.glyph
      cue.sound = cue.carrier
    else
      cue.sound = it.glyph
    end
  elseif pack_id == "hans" or pack_id == "hant" then
    if it.kind == "stroke" then
      cue.name = (pack_id == "hant" and names["zh-Hant"]) or names["zh-Hans"] or names.en or it.glyph
      cue.sound = cue.name
    else
      cue.name = it.glyph
      -- Disambiguate polyphonic single hanzi via first example when available
      cue.sound = (it.examples and it.examples[1] and it.examples[1].text) or it.glyph
    end
  elseif pack_id == "jpan-kanji" then
    cue.name = names.kana or it.glyph
    cue.sound = (it.examples and it.examples[1] and (it.examples[1].reading or it.examples[1].text)) or names.kana or it.glyph
  elseif pack_id == "hira" or pack_id == "kana" then
    cue.name = it.glyph
    cue.sound = it.glyph
  end
  return cue
end

-- Reorder items + rebuild teachingGroups so early words unlock within items 1-6.
local function fix_deva_order(pack)
  -- Ensure U+0949 (ॉ) exists so domain words using it are spellable.
  local has_candra_o = false
  for _, it in ipairs(pack.items) do
    if it.glyph == "\u{0949}" or (it.forms and it.forms.matra == "\u{0949}") then has_candra_o = true end
  end
  if not has_candra_o then
    pack.items[#pack.items + 1] = {
      id = "deva-hi.candra_o",
      kind = "extra",
      glyph = "ॉ",
      order = #pack.items + 1,
      extended = true,
      forms = { display = "कॉ", matra = "ॉ" },
      names = { iast = "candra o", romanized = "candra o" },
      translit = "o",
      sound = "/ɔː/",
      examples = ({
        { text = "कॉफ़ी", translit = "kāfī", meanings = { en = "coffee", fr = "café", es = "café" }, position = "medial", cognateOf = ({ "en", "fr", "es" }) },
      }),
      notes = ({ "Used in English loanwords such as coffee and doctor." }),
    }
  end
  -- Interleave core high-frequency vowels & consonants at the front so words unlock by item 4-5.
  local front = {
    ["क"] = 1, ["अ"] = 2, ["म"] = 3, ["आ"] = 4, ["न"] = 5, ["र"] = 6,
    ["ल"] = 7, ["इ"] = 8, ["ई"] = 9, ["स"] = 10, ["त"] = 11, ["प"] = 12,
  }
  local by_id = {}
  for _, it in ipairs(pack.items) do by_id[it.id] = it end
  table.sort(pack.items, function(a, b)
    local fa, fb = front[a.glyph], front[b.glyph]
    if fa and fb then return fa < fb end
    if fa then return true end
    if fb then return false end
    return a.order < b.order
  end)
  for i, it in ipairs(pack.items) do it.order = i end
  -- Rebuild first teaching group as the interleaved starter bridge (items 1-6), rest preserved.
  local starter_ids, starter_set = ({}), {}
  for i = 1, 6 do
    starter_ids[#starter_ids + 1] = pack.items[i].id
    starter_set[pack.items[i].id] = true
  end
  local new_groups = ({ { id = "deva.starter", label = "First words (core vowels & consonants)", itemIds = starter_ids } })
  for _, g in ipairs(pack.teachingGroups) do
    local rest = ({})
    for _, id in ipairs(g.itemIds) do
      if not starter_set[id] then rest[#rest + 1] = id end
    end
    if #rest > 0 then new_groups[#new_groups + 1] = { id = g.id, label = g.label, itemIds = rest } end
  end
  if not has_candra_o then
    new_groups[#new_groups].itemIds[#new_groups[#new_groups].itemIds + 1] = "deva-hi.candra_o"
  end
  pack.teachingGroups = new_groups
end

local function fix_han_order(pack)
  -- Real characters from the first card: every stroke is taught inside the
  -- characters it builds, by their stroke-order demos. The isolated strokes
  -- come last, as a reference: 24 one-stroke cards in front kept learners
  -- from ever reaching the characters.
  -- The first forty are chosen so that words and sentences open at once
  -- (docs/research/flow-and-rewards/chinese-first-40.tsv).
  local simplified = "人大天口日月明我女好你中国一本木林山水火小心手目看见不有上下门车生学十来电字家三"
  local front, first, n = {}, {}, 0
  for _, cp in utf8.codes(simplified) do n = n + 1; front[utf8.char(cp)] = n end
  local function rank(it) return it.kind ~= "stroke" and front[it.forms and it.forms.simplified or it.glyph] or nil end
  table.sort(pack.items, function(a, b)
    local sa, sb = a.kind == "stroke", b.kind == "stroke"
    if sa ~= sb then return sb end
    local fa, fb = rank(a), rank(b)
    if fa and fb then return fa < fb end
    if fa then return true end
    if fb then return false end
    return a.order < b.order
  end)
  for i, it in ipairs(pack.items) do it.order = i end
  -- Pairs the grader took for each other (variant_harness_test.dart).
  local ids = {}
  for _, it in ipairs(pack.items) do ids[it.forms and it.forms.simplified or it.glyph] = it end
  for _, p in ipairs({ { "土", "上" }, { "见", "月" }, { "来", "星" } }) do
    local a, b = ids[p[1]], ids[p[2]]
    if a and b then a.confusables, b.confusables = { b.id }, { a.id } end
  end
  -- Eight groups of five, then the other groups with what is left of them.
  local groups = {}
  for g = 1, n // 5 do
    local ids, glyphs = {}, {}
    for i = 5 * g - 4, 5 * g do
      ids[#ids + 1], glyphs[#glyphs + 1] = pack.items[i].id, pack.items[i].glyph
      first[pack.items[i].id] = true
    end
    groups[g] = { id = pack.pack.id .. ".g" .. g, label = "Characters " .. (5 * g - 4) .. "–" .. (5 * g) .. ": " .. table.concat(glyphs, " "), itemIds = ids }
  end
  table.sort(pack.teachingGroups, function(a, b)
    local sa, sb = a.id:find("strokes", 1, true) ~= nil, b.id:find("strokes", 1, true) ~= nil
    if sa ~= sb then return sb end
    return a.id < b.id
  end)
  -- The group these eight replace leaves what it had to the easiest one.
  local spare = {}
  for i, g in ipairs(pack.teachingGroups) do
    if g.id == pack.pack.id .. ".starter" then spare = table.remove(pack.teachingGroups, i).itemIds break end
  end
  for _, g in ipairs(pack.teachingGroups) do
    local rest = {}
    if g.id == pack.pack.id .. ".g.stage1" then table.move(spare, 1, #spare, 1, rest) end
    for i = #rest, 1, -1 do
      if first[rest[i]] then table.remove(rest, i) end
    end
    for _, id in ipairs(g.itemIds) do
      if not first[id] then rest[#rest + 1] = id end
    end
    if #rest > 0 then groups[#groups + 1] = { id = g.id, label = g.label, itemIds = rest } end
  end
  pack.teachingGroups = groups
end

local function fix_arab_order(pack)
  -- Shape families, ordered so that joined words open early (docs/research/
  -- arabic-stroke-order/cursive-bridge.md, section 5): one body told apart
  -- by dots; the letters that never join forward; then ل م, which most short
  -- words need, with the hamza that أ words need; the rest by family.
  local groups = {
    { "alif-ba", { "alef", "beh", "teh", "noon", "yeh", "theh" } },
    { "dal-ra-waw", { "dal", "reh", "waw", "zain", "thal" } },
    { "lam-mim-ha", { "lam", "meem", "lam-alif", "hamza", "kaf", "heh" } },
    { "jim", { "jeem", "hah", "khah" } },
    { "sin", { "seen", "sheen" } },
    { "sad", { "sad", "dad" } },
    { "ta", { "tah", "zah" } },
    { "ayn", { "ain", "ghain" } },
    { "fa", { "feh", "qaf" } },
    { "extras", { "taa-marbuta", "alif-maqsura" } },
  }
  local by_id = {}
  for _, it in ipairs(pack.items) do by_id[it.id] = it end
  local items, teaching = {}, {}
  for _, g in ipairs(groups) do
    local ids, glyphs = {}, {}
    for _, name in ipairs(g[2]) do
      local it = assert(by_id["arab." .. name], "no letter " .. name)
      by_id[it.id] = nil
      items[#items + 1] = it
      it.order = #items
      ids[#ids + 1] = it.id
      glyphs[#glyphs + 1] = it.glyph
    end
    teaching[#teaching + 1] = { id = "arab.g." .. g[1], label = "Letters " .. table.concat(glyphs, " "), itemIds = ids }
  end
  assert(next(by_id) == nil, "letter left out of the Arabic order: " .. tostring(next(by_id)))
  pack.items, pack.teachingGroups = items, teaching
end

local function add_hebrew_niqqud(pack)
  local has_niqqud = false
  for _, it in ipairs(pack.items) do
    if it.kind == "niqqud" then has_niqqud = true end
  end
  if has_niqqud then return end
  local seed = json.decode(readf(sdir .. "hebrew.json"))
  local nids = {}
  for idx, n in ipairs(seed.niqqud or {}) do
    local id = "hebr.niqqud_" .. idx
    local ex_arr = {}
    local ex_word = n.example and (n.example.he or n.example.word)
    if ex_word and ex_word ~= "" then
      ex_arr[#ex_arr + 1] = {
        text = ex_word,
        vocalized = ex_word,
        translit = n.example.translit or "",
        meanings = n.example.meaning or {},
        position = "medial",
      }
    end
    local he_name = type(n.name) == "table" and (n.name.he or n.name.romanized or "") or (n.hebrew_name or n.name or "")
    local rom_name = type(n.name) == "table" and (n.name.romanized or n.name.he or "") or (n.name or "")
    pack.items[#pack.items + 1] = {
      id = id,
      kind = "niqqud",
      glyph = n.mark or n.symbol or "",
      order = #pack.items + 1,
      extended = true,
      forms = n.display and { display = n.display } or nil,
      names = { he = he_name, romanized = rom_name },
      translit = n.translit or rom_name,
      sound = n.sound_ipa or n.ipa or "",
      examples = ex_arr,
      notes = { "Vowel pointing mark (niqqud) used in learners' texts and TTS." },
    }
    nids[#nids + 1] = id
  end
  if #nids > 0 then
    pack.teachingGroups[#pack.teachingGroups + 1] = {
      id = "hebr.niqqud",
      label = "Vowel points (niqqud)",
      itemIds = nids,
    }
  end
end

local packs = {
  "arab.json", "cyrl-ru.json", "deva-hi.json", "hang-ko.json",
  "hans.json", "hant.json", "hebr.json", "hira.json", "kana.json",
  "jpan-kanji.json", "latin.json",
}

for _, fname in ipairs(packs) do
  local pack = json.decode(readf(cdir .. fname))
  local pid = pack.pack.id
  pack.schema = 2
  local loc = TTS_LOCALES[pid]
  if loc then
    pack.pack.ttsLocale = loc[1]
    pack.pack.ttsFallbacks = (loc[2])
  end
  if pid == "deva-hi" then fix_deva_order(pack)
  elseif pid == "hans" or pid == "hant" then fix_han_order(pack)
  elseif pid == "arab" then fix_arab_order(pack)
  elseif pid == "hebr" then add_hebrew_niqqud(pack)
  end

  local pool = word_pool(pid)
  local expanded = 0
  for _, it in ipairs(pack.items) do
    local cue = build_tts(pid, it)
    if next(cue) ~= nil then it.tts = cue end

    -- Tag existing examples with position and expand up to 4 diverse examples (initial/medial/final).
    local exs = it.examples or {}
    local seen_text = {}
    local pos_count = { initial = 0, medial = 0, final = 0 }
    for _, ex in ipairs(exs) do
      seen_text[ex.text] = true
      local p = ex.position or glyph_position(ex.text, it.glyph)
      if p then ex.position = p; pos_count[p] = (pos_count[p] or 0) + 1 end
    end

    if pid ~= "latin" and it.kind ~= "stroke" and it.kind ~= "niqqud" and #exs < 4 then
      -- Match against glyph or matra form
      local needles = { it.glyph }
      if it.forms and it.forms.matra and it.forms.matra ~= "" then needles[#needles + 1] = it.forms.matra end
      -- Prefer filling unseen positions (initial, medial, final) first!
      for _, want_pos in ipairs({ "initial", "medial", "final", "any" }) do
        if #exs >= 4 then break end
        for _, w in ipairs(pool) do
          if #exs >= 4 then break end
          if not seen_text[w.text] then
            local matched_pos = nil
            for _, nd in ipairs(needles) do
              local p = glyph_position(w.text, nd)
              if p then matched_pos = p; break end
            end
            if matched_pos and (want_pos == "any" or (matched_pos == want_pos and (pos_count[want_pos] or 0) == 0)) then
              seen_text[w.text] = true
              pos_count[matched_pos] = (pos_count[matched_pos] or 0) + 1
              exs[#exs + 1] = {
                text = w.text,
                translit = w.translit,
                vocalized = w.vocalized,
                ttsText = w.ttsText,
                position = matched_pos,
                meanings = w.meanings,
              }
              expanded = expanded + 1
            end
          end
        end
      end
      it.examples = (exs)
    end
  end

  writef(cdir .. fname, json.encode(pack) .. "\n")
  print(string.format("enriched %s (schema v2, locale=%s, items=%d, +%d examples)", fname, pack.pack.ttsLocale or "-", #pack.items, expanded))
end
