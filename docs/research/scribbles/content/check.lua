-- Checks the Scribbles sentences and topic words. The brief is plan/scribbles-content.md.
--
--   lua docs/research/scribbles/content/check.lua [en es ...]     (no language: every file present)
--
-- Prints errors (must be fixed; exit status 1), warnings (look at them) and a table of amounts.
--
-- Shapes the brief leaves open, settled here:
--   gloss    {"en": "...", "es": "...", "fr": "..."}                     own language left out
--   words    [{"text": "flour", "es": "harina", "fr": "farine"}, ...]    own language left out
--   related  {"text": "I like bread.", "es": "...", "fr": "..."}         own language left out
--   draw     {"tags": ["cat", "books"], "avoid": ["dog"]}                English tags; avoid may be []
--   item     an id in assets/content: a pack item ("latin.s", "arab.reh", "hira.ma")
--            or a topic word ("food.bread"); else null
--   words-<lang>.jsonl   {"topic", "word", "reading", "en", "es", "fr"}  all three always

local here = arg[0]:match("^(.*)/[^/]*$") or "."
local assets = here .. "/../../../../assets/content"

---------------------------------------------------------------- JSON
local null = setmetatable({}, {__tostring = function() return "null" end})
local esc = {b="\b", f="\f", n="\n", r="\r", t="\t", ['"']='"', ["\\"]="\\", ["/"]="/"}

local function decode(s)
  local pos = 1
  local value
  local function fail(m) error(m .. " at byte " .. pos, 0) end
  local function ws() pos = s:find("[^ \t\r\n]", pos) or #s + 1 end
  local function str()
    local out = {}
    pos = pos + 1
    while true do
      local a = s:find('["\\]', pos)
      if not a then fail("open string") end
      out[#out + 1] = s:sub(pos, a - 1)
      if s:byte(a) == 34 then pos = a + 1; return table.concat(out) end
      local c = s:sub(a + 1, a + 1)
      if c == "u" then
        local cp = tonumber(s:sub(a + 2, a + 5), 16) or fail("bad \\u")
        pos = a + 6
        if cp >= 0xD800 and cp < 0xDC00 then
          local lo = tonumber(s:match("^\\u(%x%x%x%x)", pos) or fail("lone surrogate"), 16)
          cp = 0x10000 + (cp - 0xD800) * 0x400 + (lo - 0xDC00)
          pos = pos + 6
        end
        out[#out + 1] = utf8.char(cp)
      else
        out[#out + 1] = esc[c] or fail("bad escape")
        pos = a + 2
      end
    end
  end
  function value()
    ws()
    local c = s:sub(pos, pos)
    if c == '"' then return str() end
    if c == "{" or c == "[" then
      local out, close = {}, c == "{" and "}" or "]"
      pos = pos + 1; ws()
      if s:sub(pos, pos) == close then pos = pos + 1; return out end
      while true do
        if c == "{" then
          ws()
          if s:sub(pos, pos) ~= '"' then fail("name expected") end
          local k = str(); ws()
          if s:sub(pos, pos) ~= ":" then fail("':' expected") end
          pos = pos + 1
          if out[k] ~= nil then fail("field '" .. k .. "' twice") end
          out[k] = value()
        else out[#out + 1] = value() end
        ws()
        local d = s:sub(pos, pos)
        pos = pos + 1
        if d == close then return out end
        if d ~= "," then pos = pos - 1; fail("',' or '" .. close .. "' expected") end
      end
    end
    for lit, v in pairs({["true"] = true, ["false"] = false, ["null"] = null}) do
      if s:sub(pos, pos + #lit - 1) == lit then pos = pos + #lit; return v end
    end
    local n = s:match("^-?%d+%.?%d*[eE]?[+-]?%d*", pos) or fail("value expected")
    pos = pos + #n
    return tonumber(n) or fail("bad number")
  end
  local v = value(); ws()
  if pos <= #s then fail("text after the value") end
  return v
end

local function slurp(path)
  local f = io.open(path, "rb")
  if not f then return nil end
  local s = f:read("a"); f:close()
  return s
end

local function set(list) local t = {}; for _, v in ipairs(list) do t[v] = true end; return t end

---------------------------------------------------------------- what is allowed
local itemIds, topics, topicOrder = {}, {}, {}
local function addTopic(t) if not topics[t] then topics[t] = true; topicOrder[#topicOrder + 1] = t end end
do
  local lfs = require "lfs"
  local function pack(path)
    local d = decode(slurp(path))
    for _, i in ipairs(type(d.items) == "table" and d.items or {}) do if i.id then itemIds[i.id] = true end end
    for _, t in ipairs(d.domains or {}) do
      addTopic(t.id)
      for _, w in ipairs(t.words or {}) do itemIds[w.id] = true end
    end
  end
  for _, dir in ipairs {assets, assets .. "/lang"} do
    for f in lfs.dir(dir) do if f:match("%.json$") then pack(dir .. "/" .. f) end end
  end
end
local newTopics = {"chemistry", "physics", "biology", "countries", "business", "technology",
  "money_shopping", "art_books", "holidays", "sea"}
for _, t in ipairs(newTopics) do addTopic(t) end

local big = set {"food", "travel_places", "business", "countries", "chemistry", "animals"}
local kinds = set {"reminder", "list", "recipe", "fact", "joke", "pun", "riddle", "tongue_twister", "proverb",
  "saying", "haiku", "poem", "dialogue", "email", "sign", "diary"}
local moods = set {"funny", "calm", "warm", "excited", "serious", "poetic"}
local known = set {"id", "text", "answer", "blank", "item", "kind", "topics", "level", "mood", "title", "reading",
  "gloss", "words", "related", "draw", "check", "beta"}
local glossLangs = {"en", "es", "fr"}
local needsReading = set {"ar", "ja", "he"}

---------------------------------------------------------------- text
local lower = {}
do
  local up = "ÀÁÂÃÄÅÆÇÈÉÊËÌÍÎÏÑÒÓÔÕÖØÙÚÛÜÝŒŸ"
  local lo = "àáâãäåæçèéêëìíîïñòóôõöøùúûüýœÿ"
  local a, b = {}, {}
  for _, c in utf8.codes(up) do a[#a + 1] = c end
  for _, c in utf8.codes(lo) do b[#b + 1] = c end
  for i = 1, #a do lower[a[i]] = b[i] end
end
local function isMark(c)            -- vowel points and joiners do not count
  return c >= 0x0591 and c <= 0x05C7 and c ~= 0x05BE or c >= 0x064B and c <= 0x065F or c == 0x0670
    or c == 0x0640 or c >= 0x200B and c <= 0x200F or c >= 0x0300 and c <= 0x036F
end
local function isLetter(c)
  if c < 0x80 then return c >= 48 and c <= 57 or c >= 97 and c <= 122 end
  if c < 0xC0 or c == 0xD7 or c == 0xF7 then return false end
  if c >= 0x2000 and c <= 0x2BFF or c >= 0x3000 and c <= 0x3004 or c >= 0x3008 and c <= 0x303F then return false end
  if c == 0x060C or c == 0x061B or c == 0x061F or c == 0x05BE or c == 0x05F3 or c == 0x05F4 then return false end
  if c == 0x30FB or c >= 0xFF00 and c <= 0xFF0F or c >= 0xFF1A and c <= 0xFF20 then return false end
  return c < 0x1F000
end
local function tokens(s)
  local out, cur = {}, {}
  for _, c in utf8.codes(s) do
    if c >= 65 and c <= 90 then c = c + 32 end
    c = lower[c] or c
    if isLetter(c) then cur[#cur + 1] = utf8.char(c)
    elseif not isMark(c) and #cur > 0 then out[#out + 1] = table.concat(cur); cur = {} end
  end
  if #cur > 0 then out[#out + 1] = table.concat(cur) end
  return out
end
local function letters(s) return utf8.len(s) or #s end

-- Does `text` give `answer` away? Whole words; for Arabic and Hebrew also behind a joined "the", "and", "in";
-- for Japanese anywhere, unless the answer is a single kana.
local prefixes = {
  ar = {"ال", "و", "ف", "ب", "ك", "ل", "وال", "بال", "لل", "فال", "كال"},
  he = {"ה", "ו", "ב", "ל", "מ", "ש", "כ", "וה", "שה", "מה", "כש"},
}
local function gives(lang, text, answer)
  local a = tokens(answer)
  if #a == 0 then return false end
  if lang == "ja" then
    local w = table.concat(a)
    local only = letters(w) == 1 and utf8.codepoint(w) >= 0x3040 and utf8.codepoint(w) <= 0x30FF
    if only then return false end
    return table.concat(tokens(text)):find(w, 1, true) ~= nil
  end
  local t = tokens(text)
  for i = 1, #t - #a + 1 do
    local all = true
    for j = 1, #a do
      local same = t[i + j - 1] == a[j]
      if not same and j == 1 then
        for _, p in ipairs(prefixes[lang] or {}) do if t[i] == p .. a[1] then same = true end end
      end
      if not same and #a == 1 and not prefixes[lang] and (t[i] == a[1] .. "s" or t[i] == a[1] .. "es") then same = true end
      if not same then all = false; break end
    end
    if all then return true end
  end
  return false
end

local function shingles(s)
  local cs, t, n = {}, {}, 0
  for _, c in utf8.codes(table.concat(tokens(s), " ")) do cs[#cs + 1] = c end
  for i = 1, #cs - 2 do
    local k = cs[i] .. "," .. cs[i + 1] .. "," .. cs[i + 2]
    if not t[k] then t[k] = true; n = n + 1 end
  end
  return t, n
end

---------------------------------------------------------------- one language
local errors, warnings = 0, 0
local function err(where, m) errors = errors + 1; print("ERROR   " .. where .. ": " .. m) end
local function warn(where, m) warnings = warnings + 1; print("warning " .. where .. ": " .. m) end
local function isText(v) return type(v) == "string" and v:find("%S") ~= nil end

local function lines(path, name, each)
  local s = slurp(path)
  if not s then return false end
  local n = 0
  for line in (s .. "\n"):gmatch("(.-)\r?\n") do
    n = n + 1
    if line:find("%S") then
      local ok, v = pcall(decode, line)
      if not ok then err(name .. ":" .. n, v)
      elseif type(v) ~= "table" then err(name .. ":" .. n, "not an object")
      elseif not utf8.len(line) then err(name .. ":" .. n, "not UTF-8")
      else each(v, name .. ":" .. n) end
    end
  end
  return true
end

local function glosses(lang, t, where, what)
  if type(t) ~= "table" then err(where, what .. " is missing"); return end
  for _, g in ipairs(glossLangs) do
    if g ~= lang and not isText(t[g]) then err(where, what .. " has no " .. g) end
  end
end

local function sentences(lang)
  local all, ids = {}, {}
  local name = lang .. ".jsonl"
  local found = lines(here .. "/" .. name, name, function(s, where)
    if not isText(s.id) then return err(where, "no id") end
    where = s.id
    if ids[s.id] then err(where, "id used twice") end
    ids[s.id] = true
    for k in pairs(s) do if not known[k] then err(where, "unknown field '" .. k .. "'") end end
    for k in pairs(known) do if s[k] == nil then err(where, "field '" .. k .. "' is missing") end end
    if not isText(s.text) or not isText(s.answer) then return err(where, "text or answer is empty") end

    local a, b = s.text:find("{}", 1, true)
    local _, blanks = s.text:gsub("{}", "")
    if blanks ~= 1 then return err(where, blanks .. " blanks, not 1") end
    if s.answer:find("[{}]") then err(where, "braces in the answer") end

    local full = s.answer             -- the whole word around the blank
    local head, tail = "", ""
    if s.blank == "letter" then
      if letters(s.answer) > 2 then err(where, "a letter blank with answer '" .. s.answer .. "'") end
      local first, last
      for p, c in utf8.codes(s.text:sub(1, a - 1)) do
        if isLetter(lower[c] or (c >= 65 and c <= 90 and c + 32) or c) or isMark(c) then first = first or p else first = nil end
      end
      local rest = s.text:sub(b + 1)
      for p, c in utf8.codes(rest) do
        if not (isLetter(lower[c] or (c >= 65 and c <= 90 and c + 32) or c) or isMark(c)) then break end
        last = p + #utf8.char(c) - 1
      end
      head, tail = first and s.text:sub(first, a - 1) or "", last and rest:sub(1, last) or ""
      if head .. tail == "" then err(where, "a letter blank with no word around it") end
      full = head .. s.answer .. tail
    elseif s.blank ~= "word" then err(where, "blank is '" .. tostring(s.blank) .. "'") end
    if lang == "ja" and s.blank == "letter" then full = "" end   -- the word's ends are not marked

    if s.item ~= null and not itemIds[s.item] then err(where, "item '" .. tostring(s.item) .. "' is not in assets/content") end
    if not kinds[s.kind] then err(where, "kind '" .. tostring(s.kind) .. "'") end
    if not moods[s.mood] then err(where, "mood '" .. tostring(s.mood) .. "'") end
    if math.type(s.level) ~= "integer" or s.level < 1 or s.level > 5 then err(where, "level is not 1 to 5") end

    if type(s.topics) ~= "table" or #s.topics == 0 then return err(where, "no topics") end
    for _, t in ipairs(s.topics) do if not topics[t] then err(where, "topic '" .. tostring(t) .. "' is not known") end end
    local l, t, n = s.id:match("^([%a-]+)%.([%w_]+)%.(%d+)$")
    if l ~= lang or t ~= s.topics[1] or not n then err(where, "id is not " .. lang .. "." .. s.topics[1] .. ".<number>") end

    if s.title ~= null and not isText(s.title) then err(where, "title is empty (use null)") end
    if s.reading ~= null and not isText(s.reading) then err(where, "reading is empty (use null)") end
    if needsReading[lang] and s.reading == null then warn(where, "no reading") end
    glosses(lang, s.gloss, where, "gloss")

    if full ~= "" then
      if gives(lang, s.text:sub(1, a - 1 - #head) .. " \u{2022} " .. s.text:sub(b + 1 + #tail), full) then
        warn(where, "'" .. full .. "' stands elsewhere in the text")
      end
      if s.title ~= null and gives(lang, s.title, full) then err(where, "the title gives '" .. full .. "' away") end
    end

    if type(s.words) ~= "table" or #s.words < 2 or #s.words > 5 then err(where, "words: 2 to 5 are needed")
    else
      for _, w in ipairs(s.words) do
        if type(w) ~= "table" or not isText(w.text) then err(where, "a word without text")
        else
          glosses(lang, w, where, "word '" .. w.text .. "'")
          if full ~= "" and gives(lang, w.text, full) then err(where, "the word '" .. w.text .. "' gives the answer") end
        end
      end
    end
    if type(s.related) ~= "table" or not isText(s.related.text) then err(where, "no related sentence")
    else
      glosses(lang, s.related, where, "related")
      if full ~= "" and gives(lang, s.related.text, full) then err(where, "related gives '" .. full .. "' away") end
    end

    if type(s.draw) ~= "table" or type(s.draw.tags) ~= "table" or #s.draw.tags == 0 then err(where, "draw has no tags")
    elseif type(s.draw.avoid) ~= "table" then err(where, "draw has no avoid (use [])")
    else
      local av = set(s.draw.avoid)
      for _, d in ipairs(s.draw.tags) do if av[d] then err(where, "'" .. d .. "' is both a tag and avoided") end end
    end
    if s.kind == "fact" and not isText(s.check) then err(where, "a fact without check") end
    if s.beta ~= not set(glossLangs)[lang] then err(where, "beta must be " .. tostring(not set(glossLangs)[lang])) end

    local sh, count = shingles((s.text:gsub("{}", s.answer)))
    all[#all + 1] = {s = s, sh = sh, n = count}
  end)
  if not found then return end

  for i = 1, #all do
    for j = i + 1, #all do
      local x, y = all[i], all[j]
      if math.min(x.n, y.n) > 0.4 * math.max(x.n, y.n) then
        local both = 0
        for k in pairs(x.sh) do if y.sh[k] then both = both + 1 end end
        local like = both / math.max(1, x.n + y.n - both)
        if like >= 0.55 then err(x.s.id .. " / " .. y.s.id, "nearly the same text")
        elseif like >= 0.38 then warn(x.s.id .. " / " .. y.s.id, "much alike") end
      end
    end
  end

  -- amounts
  local by, sum = {}, {0, 0, 0, 0, 0, letter = 0, word = 0, all = 0}
  local kindCount, answers = {}, {}
  for _, e in ipairs(all) do
    local s = e.s
    local t = by[s.topics[1]] or {0, 0, 0, 0, 0, letter = 0, word = 0, all = 0}
    by[s.topics[1]] = t
    for _, c in ipairs {t, sum} do
      if c[s.level] then c[s.level] = c[s.level] + 1 end
      if c[s.blank] then c[s.blank] = c[s.blank] + 1 end
      c.all = c.all + 1
    end
    if s.kind then kindCount[s.kind] = (kindCount[s.kind] or 0) + 1 end
    if s.blank == "word" then
      local k = table.concat(tokens(s.answer), " ")
      answers[k] = (answers[k] or 0) + 1
    end
  end
  print(("\n%-18s %4s   L1  L2  L3  L4  L5   letter word"):format(lang, "all"))
  local function row(label, c)
    print(("%-18s %4d  %3d %3d %3d %3d %3d    %4d %4d"):format(label, c.all, c[1], c[2], c[3], c[4], c[5], c.letter, c.word))
  end
  for _, t in ipairs(topicOrder) do
    local c = by[t] or {0, 0, 0, 0, 0, letter = 0, word = 0, all = 0}
    row(t, c)
    local need = big[t] and 20 or 10
    if c.all < need then warn(lang .. "." .. t, c.all .. " of " .. need .. " sentences") end
  end
  row("total", sum)
  if sum.all > 0 then
    local p = function(n) return math.floor(100 * n / sum.all + 0.5) end
    print(("levels 1-2 %d%%, 3 %d%%, 4-5 %d%% (a third each); letters %d%% (a third)")
      :format(p(sum[1] + sum[2]), p(sum[3]), p(sum[4] + sum[5]), p(sum.letter)))
  end
  if sum.all < 320 then warn(lang, sum.all .. " of 320 sentences") end
  local function top(counts, min)
    local l = {}
    for k, v in pairs(counts) do if v >= min then l[#l + 1] = {k, v} end end
    table.sort(l, function(x, y) if x[2] ~= y[2] then return x[2] > y[2] end return x[1] < y[1] end)
    for i, e in ipairs(l) do l[i] = e[1] .. " " .. e[2] end
    return #l > 0 and table.concat(l, ", ") or "none"
  end
  print("kinds: " .. top(kindCount, 1))
  print("answers asked 4 times or more: " .. top(answers, 4) .. "\n")
end

local function wordList(lang)
  local name = "words-" .. lang .. ".jsonl"
  local concepts = decode(slurp(here .. "/concepts.json"))
  local seen, count = {}, {}
  local found = lines(here .. "/" .. name, name, function(w, where)
    if not concepts[w.topic] then return err(where, "topic '" .. tostring(w.topic) .. "' is not in concepts.json") end
    if not isText(w.word) then err(where, "no word") end
    if w.reading == nil then err(where, "field 'reading' is missing (use null)") end
    if w.reading == null and needsReading[lang] then warn(where, "no reading") end
    for _, g in ipairs(glossLangs) do if not isText(w[g]) then err(where, "no " .. g) end end
    if isText(w.en) then
      if set(glossLangs)[lang] and w.word ~= tostring(w[lang]):gsub(" %(.*$", "") then warn(where, "word and " .. lang .. " differ") end
      local k = w.topic .. "/" .. w.en
      if seen[k] then err(where, k .. " twice") end
      seen[k] = true
    end
    count[w.topic] = (count[w.topic] or 0) + 1
  end)
  if not found then return end
  for t, list in pairs(concepts) do
    if (count[t] or 0) ~= #list then err(name, t .. ": " .. (count[t] or 0) .. " words of " .. #list) end
    for _, c in ipairs(list) do if not seen[t .. "/" .. c] then warn(name, t .. ": no word whose en is '" .. c .. "'") end end
  end
end

---------------------------------------------------------------- run
local langs = {table.unpack(arg)}
if #langs == 0 then
  for f in require("lfs").dir(here) do
    local l = f:match("^([%a-]+)%.jsonl$")
    if l and not l:match("^words%-") then langs[#langs + 1] = l end
  end
  table.sort(langs)
end
for _, l in ipairs(langs) do sentences(l); wordList(l) end
print(("%d errors, %d warnings"):format(errors, warnings))
os.exit(errors == 0 and 0 or 1)
