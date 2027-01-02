-- The judges: local models that say whether a translation is right.
-- Every answer is saved at once in build/i18n/, so a run that was stopped
-- goes on where it was. One request at a time: the card is shared.
local json = require('json')
local lfs = require('lfs')
local M = {}

local HOST = os.getenv('OLLAMA') or 'http://inference:11434'
local DIR = 'build/i18n'
local BATCH = 8 -- question and answer stay well inside num_ctx
local NUM_CTX = 4096 -- the same for everybody on this card, or the model loads anew
M.names = { en = 'English', es = 'Spanish', fr = 'French', it = 'Italian', pt = 'Portuguese (Brazil)', ro = 'Romanian', hr = 'Croatian',
  ru = 'Russian', mk = 'Macedonian', el = 'Greek', ar = 'Arabic (standard)', he = 'Hebrew', hi = 'Hindi', te = 'Telugu', ko = 'Korean',
  ja = 'Japanese', ['zh-Hans'] = 'Chinese (simplified)', ['zh-Hant'] = 'Chinese (traditional)', nah = 'Classical Nahuatl' }

local function post(path, body)
  local tmp = os.tmpname() -- two runs at once must not mix their questions
  local f = assert(io.open(tmp, 'w')) f:write(json.encode(body)) f:close()
  for try = 1, 3 do
    local p = io.popen(("curl -sS -m 300 '%s%s' --data-binary @%s 2>&1"):format(HOST, path, tmp))
    local out = p:read('a') p:close()
    local ok, v = pcall(json.decode, out)
    if ok and type(v) == 'table' and not v.error then os.remove(tmp) return v end
    io.stderr:write('try ', try, ': ', out:sub(1, 200), '\n')
    os.execute('sleep 5')
  end
  os.remove(tmp)
  error('no answer from ' .. HOST)
end

local function chat(model, system, user, schema)
  local v = post('/api/chat', { model = model, stream = false, format = schema, keep_alive = '10m',
    options = { num_ctx = NUM_CTX, temperature = 0, seed = 1, num_predict = 1400 },
    messages = { { role = 'system', content = system }, { role = 'user', content = user } } })
  local ok, out = pcall(json.decode, v.message.content)
  return ok and out or nil
end

function M.key(p) return table.concat({ p.al, p.a, p.bl, p.b, p.topic or '' }, '\t') end
function M.swap(p) return { al = p.bl, a = p.b, bl = p.al, b = p.a, topic = p.topic } end

-- Calls [ask] for the pairs that have no saved answer under [name].
local function saved(name, pairs_, size, ask)
  os.execute('mkdir -p ' .. DIR)
  local path, got = DIR .. '/' .. name:gsub('[:/]', '_') .. '.jsonl', {}
  local f = io.open(path)
  if f then
    for line in f:lines() do local ok, r = pcall(json.decode, line) if ok then got[r.key] = r end end
    f:close()
  end
  local groups, open = {}, {}
  for _, p in ipairs(pairs_) do
    local k = M.key(p)
    if not got[k] then
      got[k] = { key = k, none = true }
      local lk = p.al .. p.bl -- one pair of languages in a request
      if not open[lk] or #open[lk] >= size then open[lk] = {} groups[#groups + 1] = open[lk] end
      table.insert(open[lk], p)
    end
  end
  f = assert(io.open(path, 'a'))
  local t0 = os.time()
  for i, g in ipairs(groups) do
    local out = ask(g)
    for j, p in ipairs(g) do
      local r = out and out[j]
      if r then
        r.key = M.key(p)
        got[r.key] = r
        f:write((json.encode(r):gsub('\n%s*', ' ')), '\n')
      end
    end
    f:flush()
    if i % 10 == 0 or i == #groups then io.stderr:write(('%s %d/%d, %d s\n'):format(name, i, #groups, os.time() - t0)) end
  end
  f:close()
  return got
end

local function list(g, both)
  local t = {}
  for i, p in ipairs(g) do
    t[i] = ('%d. %s: "%s"%s%s'):format(i, M.names[p.al], p.a, both and (' = %s: "%s"'):format(M.names[p.bl], p.b) or '',
      p.topic and p.topic ~= '' and ('   (topic: %s)'):format(p.topic) or '')
  end
  return table.concat(t, '\n')
end

local function byNumber(out, key)
  local t = {}
  for _, r in ipairs(out and out[key] or {}) do if type(r.n) == 'number' then t[r.n] = r end end
  return t
end
local function schemaOf(key, props, order)
  return { type = 'object', required = { key }, properties = { [key] = { type = 'array', items = { type = 'object', properties = props, required = order } } } }
end

local RULES = [[A translation is wrong when it is a false friend, fits another sense than the topic, is another part of speech (noun, verb, adjective), has the wrong gender or article, is bad grammar, or is slang, literary or outdated.
It is right when a fluent speaker would use it for this topic. Words of Spain and of America are both right, and so are usual synonyms.]]

-- Asked straight out: what would you print, and is ours right as well?
function M.direct(model, pairs_)
  return saved('direct-' .. model, pairs_, BATCH, function(g)
    local out = chat(model, 'You check the word cards of a language course.\n' .. RULES
        .. '\nFor every card first give the best translation of the first word (best), then say whether the one on the card is right (right).',
      list(g, true), schemaOf('cards', { n = { type = 'integer' }, best = { type = 'string' }, right = { type = 'boolean' } }, { 'n', 'best', 'right' }))
    return byNumber(out, 'cards')
  end)
end

-- First says what each word means, then judges.
function M.reason(model, pairs_)
  return saved('reason-' .. model, pairs_, BATCH, function(g)
    local out = chat(model, 'You are a strict bilingual lexicographer who checks the word cards of a language course. For every card write in English what the first word means in this topic (meaning_a), then what the second word means to a native speaker (meaning_b), a few words each. Then give the best translation (best) and judge the one on the card (right).\n' .. RULES,
      list(g, true), schemaOf('cards', { n = { type = 'integer' }, meaning_a = { type = 'string' }, meaning_b = { type = 'string' },
        best = { type = 'string' }, right = { type = 'boolean' } }, { 'n', 'meaning_a', 'meaning_b', 'best', 'right' }))
    return byNumber(out, 'cards')
  end)
end

-- The help under a sentence (help.lua): [one] sentence in a request, and only
-- what is wrong comes back, which keeps thousands of words short. [all] asks
-- for a verdict on every word.
function M.help(model, groups, all)
  local asked = {}
  for i, g in ipairs(groups) do
    local t = {}
    for n, p in ipairs(g.pairs) do t[n] = ('%d. "%s" = "%s"'):format(n, p[1], p[2]) end
    asked[i] = { al = g.id, a = g.text, bl = g.bl, b = table.concat(t, '\n'), from = g.al }
  end
  local props = all and { n = { type = 'integer' }, best = { type = 'string' }, right = { type = 'boolean' } }
    or { n = { type = 'integer' }, better = { type = 'string' } }
  local got = saved((all and 'helpall-' or 'help-') .. model, asked, 1, function(g)
    local p = g[1]
    local out = chat(model, ('You check the word help under a sentence of a %s course. The reader speaks %s. Each line gives words of the sentence and their meaning in this sentence.\nA meaning is wrong when it belongs to another sense of the word than the one in the sentence, to another word, or is bad %s. The dictionary form (to go, flower) is right for any form of the word, and so are usual synonyms, free translations of idioms and two meanings for a play on words.\n')
        :format(M.names[p.from], M.names[p.bl], M.names[p.bl])
        .. (all and 'For every line give the best meaning in this sentence (best) and whether the one given is right (right).'
          or 'List only the lines that are wrong, with a better meaning; an empty list when all are right.'),
      'Sentence: ' .. p.a .. '\n\n' .. p.b, schemaOf('lines', props, all and { 'n', 'best', 'right' } or { 'n', 'better' }))
    return { { lines = out and out.lines or json.arr({}) } }
  end)
  local out = {}
  for i, g in ipairs(groups) do
    local r, bad = got[M.key(asked[i])], {}
    for _, l in ipairs(r and r.lines or {}) do
      local p, better = g.pairs[l.n], (l.better or l.best or ''):gsub('^.- = ', '')
      if p and l.right ~= true and not M.same(better, p[2], p[1]) then bad[l.n] = better end
    end
    out[i] = bad
  end
  return out
end

-- Translates without seeing our answer.
function M.blind(model, pairs_)
  return saved('blind-' .. model, pairs_, BATCH, function(g)
    local to = M.names[g[1].bl]
    local out = chat(model, ('Translate each item into %s as used in its topic. Give the usual translation first, then up to three other usual ones. Dictionary form, the same part of speech.'):format(to),
      list(g, false), schemaOf('items', { n = { type = 'integer' }, translations = { type = 'array', items = { type = 'string' } } }, { 'n', 'translations' }))
    return byNumber(out, 'items')
  end)
end

local function bare(s)
  s = s:gsub('%s*%b()', ''):gsub('[%.!%?¡¿"]', ''):gsub('’', "'")
  for _, c in ipairs({ { 'É', 'é' }, { 'À', 'à' }, { 'Á', 'á' }, { 'Ñ', 'ñ' } }) do s = s:gsub(c[1], c[2]) end
  s = s:lower():gsub('^%s+', ''):gsub('%s+$', '')
  for _, a in ipairs({ 'to ', 'the ', 'a ', 'an ', 'el ', 'la ', 'los ', 'las ', 'un ', 'une ', 'una ', 'le ', 'les ', "l'" }) do
    if s:sub(1, #a) == a and #s > #a then return s:sub(#a + 1) end
  end
  return s
end
-- Whether a better meaning is ours after all: another form of it, or the word itself.
function M.same(better, ours, word)
  local x, y = bare(better), bare(ours)
  if x == '' or x == bare(word) then return true end
  if (',' .. y:gsub('%s*[,;/]%s*', ',') .. ','):find(',' .. x .. ',', 1, true) then return true end
  local short = x:gsub('e?s$', '')
  return short == y:gsub('e?s$', '') or #x > 3 and x:sub(1, -2) == y:sub(1, -2)
end
-- A judge accuses a pair when it says so and does not give our word itself.
function M.accuses(r, b) return r ~= nil and r.right == false and not (r.best and bare(r.best) == bare(b)) end
-- Whether one of the blind translations is ours.
function M.found(r, b)
  local ours = {}
  for part in (b:gsub('%s*%b()', '') .. ','):gmatch('(.-)%s*[,;/]%s*') do if part ~= '' then ours[bare(part)] = true end end
  for _, t in ipairs(r and r.translations or {}) do
    for part in (t .. ','):gmatch('(.-)%s*[,;/]%s*') do if ours[bare(part)] then return true end end
  end
  return false
end

-- How near the two are for a model of meanings (1: the same).
function M.near(model, pairs_)
  return saved('near-' .. model, pairs_, 32, function(g)
    local input = {}
    for _, p in ipairs(g) do input[#input + 1] = p.a input[#input + 1] = p.b end
    local e = post('/api/embed', { model = model, input = json.arr(input), options = { num_ctx = NUM_CTX } }).embeddings
    local out = {}
    for i = 1, #g do
      local a, b, dot, aa, bb = e[2 * i - 1], e[2 * i], 0, 0, 0
      for k = 1, #a do dot, aa, bb = dot + a[k] * b[k], aa + a[k] ^ 2, bb + b[k] ^ 2 end
      out[i] = { cos = dot / math.sqrt(aa * bb) }
    end
    return out
  end)
end

return M
