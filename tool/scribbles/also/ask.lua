-- Questions to the models on this computer (Ollama), one at a time. Every
-- answer is kept, so a run that was stopped goes on where it was.
--   ESCRIBA_OLLAMA  where it listens    ESCRIBA_ANSWERS  where answers are kept
local here = debug.getinfo(1, 'S').source:match('^@(.*)/[^/]*$') or '.'
package.path = here .. '/../../content/?.lua;' .. package.path
local json = require('json')
local M = {}
local url = os.getenv('ESCRIBA_OLLAMA') or 'http://inference:11434'
local dir = os.getenv('ESCRIBA_ANSWERS') or (os.getenv('HOME') .. '/.cache/escriba-also')
os.execute("mkdir -p '" .. dir .. "'")

local kept, out = {}, {}
local function one(s) return (json.encode(s):gsub('\n%s*', '')) end
local function open(model)
  if kept[model] then return kept[model] end
  local t, path = {}, dir .. '/' .. model:gsub('[^%w.]', '-') .. '.jsonl'
  local f = io.open(path)
  if f then
    for line in f:lines() do
      local ok, r = pcall(json.decode, line)
      if ok and r[1] then t[r[1]] = r[2] end -- a line cut short is asked again
    end
    f:close()
  end
  kept[model], out[model] = t, assert(io.open(path, 'a'))
  return t
end
local function keep(model, key, v)
  kept[model][key] = v
  out[model]:write(one(json.arr { key, v }), '\n')
  out[model]:flush()
end
local body = os.tmpname()
-- M.only: answers from before, nothing is asked.
local function post(path, t)
  if M.only then error({ unasked = true }) end
  for try = 1, 5 do
    local f = assert(io.open(body, 'w'))
    f:write(one(t))
    f:close()
    local p = assert(io.popen(("curl -s -m 300 '%s%s' -d @%s"):format(url, path, body)))
    local s = p:read('a')
    p:close()
    local ok, r = pcall(json.decode, s)
    if ok and not r.error then return r end
    io.stderr:write('no answer (', s:sub(1, 200), '), try ', try, '\n')
    os.execute('sleep ' .. 5 * try)
  end
  error('the model does not answer')
end

-- How sure the model is that the answer is yes, 0 to 1. `messages` is a list
-- of { role, text }.
local function chat(messages)
  local m = json.arr {}
  for i, x in ipairs(messages) do m[i] = { role = x[1], content = x[2] } end
  return m
end
local function key(...) return table.concat({ ... }, '\1') end
local function flat(messages) local t = {} for i, x in ipairs(messages) do t[i] = x[2] end return table.concat(t, '\2') end
function M.yes(model, messages)
  local k, have = key('yes', flat(messages)), open(model)
  if have[k] then return have[k] end
  local r = post('/api/chat', { model = model, stream = false, logprobs = true, top_logprobs = 12, messages = chat(messages),
    options = { temperature = 0, num_predict = 1, num_ctx = 4096 } })
  local yes, no = 0, 0
  for _, x in ipairs(r.logprobs and r.logprobs[1] and r.logprobs[1].top_logprobs or {}) do
    local w = x.token:lower():gsub('[^%a]', '')
    if w == 'yes' then yes = yes + math.exp(x.logprob) elseif w == 'no' then no = no + math.exp(x.logprob) end
  end
  local p = yes + no > 0 and yes / (yes + no) or 0
  keep(model, k, p)
  return p
end
function M.say(model, messages, most, seed)
  local k, have = key('say', most, seed or 0, flat(messages)), open(model)
  if have[k] then return have[k] end
  local r = post('/api/chat', { model = model, stream = false, messages = chat(messages),
    options = { temperature = seed and 0.8 or 0, seed = seed or 0, num_predict = most, num_ctx = 4096 } })
  keep(model, k, r.message.content)
  return r.message.content
end
-- How likely a model finds the whole text, as the log of its probability. The
-- answer is held to these very words, so nothing is asked and nothing chosen.
-- (Ollama cuts words into pieces a little differently then: a rough measure.)
function M.weight(model, lang, text)
  local k, have = key('weight', lang, text), open(model)
  if have[k] then return have[k] end
  local r = post('/api/chat', { model = model, stream = false, logprobs = true,
    messages = chat { { 'user', 'Write a short text in good ' .. lang .. '.' } },
    format = { type = 'string', enum = json.arr { text } }, options = { temperature = 0, num_predict = 200, num_ctx = 4096 } })
  local s = 0
  for _, x in ipairs(r.logprobs or {}) do s = s + x.logprob end
  keep(model, k, s)
  return s
end
local vectors = {}
local function vector(model, text)
  local k = model .. key('', text)
  if not vectors[k] then
    local v, n = post('/api/embed', { model = model, input = text }).embeddings[1], 0
    for _, x in ipairs(v) do n = n + x * x end
    vectors[k] = { v, math.sqrt(n) }
  end
  return vectors[k]
end
-- How alike two texts are to an embedding model, -1 to 1.
function M.alike(model, a, b)
  local k, have = key('alike', a, b), open(model)
  if have[k] then return have[k] end
  local x, y, s = vector(model, a), vector(model, b), 0
  for i, v in ipairs(x[1]) do s = s + v * y[1][i] end
  s = s / (x[2] * y[2])
  keep(model, k, s)
  return s
end
return M
