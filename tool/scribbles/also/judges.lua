-- The ways of asking whether another word fits a gap as well. Each gives a
-- number, the higher the better it fits. `g` is { lang, text with {}, seeded }.
local ask = require('ask')
local M = {}
M.names = { en = 'English', es = 'Spanish', fr = 'French', ar = 'Arabic', ko = 'Korean', he = 'Hebrew', ja = 'Japanese' }
local function fill(g, w) return (g.text:gsub('{}', (w:gsub('%%', '%%%%')))) end
M.fill = fill

function M.plain(model, g, w)
  return ask.yes(model, { { 'user', ('%s sentence with a gap: "%s"\nThe missing word is "%s". A learner wrote "%s" instead. Does it fit as well? Answer yes or no.')
    :format(M.names[g.lang], g.text:gsub('{}', '____'), g.seed, w) } })
end
function M.same(model, g, w)
  return ask.yes(model, { { 'user', ('Do these two %s sentences mean the same?\n1. %s\n2. %s\nAnswer yes or no.'):format(M.names[g.lang], fill(g, g.seed), fill(g, w)) } })
end

local rules = [[You are a kind and careful %s teacher. A learner fills a gap in a text. The text was written with one word, but any other word is accepted when a native reader would find the finished text faultless.
Say yes when: every form is right (gender, number, article, verb form, particle) AND the whole text still makes sense, each part agreeing with the others. The word may mean something a little different from the original one.
Say no when: there is any mistake of grammar or agreement, the word is of the wrong kind, the word is not what one says there, or it goes against another part of the text.
Answer only yes or no.]]
local shots = { -- English on purpose: the same for every language
  { 'The ____ is barking at the cat. | dog', { { 'puppy', 'yes' }, { 'dogs', 'no' }, { 'bird', 'no' } } },
  { 'My coffee is cold. I want a ____ one. | hot', { { 'fresh', 'yes' }, { 'heat', 'no' }, { 'cold', 'no' } } },
  { 'She bought a ____ for her birthday party. | dress', { { 'cake', 'yes' }, { 'clothes', 'no' }, { 'dressing', 'no' } } },
}
local function rule(g, w, n)
  local m = { { 'system', rules:format(M.names[g.lang]) } }
  for i = 1, n do
    local text, seed = shots[i][1]:match('^(.-) | (.*)$')
    for _, x in ipairs(shots[i][2]) do
      m[#m + 1] = { 'user', ('Text: %s\nOriginal word: %s\nLearner: %s'):format(text:gsub('____', '[' .. x[1] .. ']'), seed, x[1]) }
      m[#m + 1] = { 'assistant', x[2] }
    end
  end
  m[#m + 1] = { 'user', ('Text: %s\nOriginal word: %s\nLearner: %s'):format(fill(g, '[' .. w .. ']'), g.seed, w) }
  return m
end
function M.rules(model, g, w) return ask.yes(model, rule(g, w, 0)) end
function M.shots(model, g, w) return ask.yes(model, rule(g, w, 3)) end

-- Two questions that do not know of each other: is it well written, and does
-- it make sense? The lower one counts.
function M.grammar(model, g, w)
  return ask.yes(model, { { 'system', ('You proofread %s. Look only at grammar: agreement of gender and number, articles, verb forms, particles, word order, and the kind of word.'):format(M.names[g.lang]) },
    { 'user', ('"%s"\nIs this written without any mistake of grammar? Answer yes or no.'):format(fill(g, w)) } })
end
function M.sense(model, g, w)
  return ask.yes(model, { { 'system', ('You read %s texts as a native speaker. Look only at the meaning.'):format(M.names[g.lang]) },
    { 'user', ('"%s"\nIs this something a person would naturally say, with every part agreeing with the others? Answer yes or no.'):format(fill(g, w)) } })
end
function M.split(model, g, w) return math.min(M.grammar(model, g, w), M.sense(model, g, w)) end

-- Looks for mistakes in words first, then says it.
function M.think(model, g, w)
  local s = ask.say(model, { { 'system', rules:format(M.names[g.lang]):gsub('Answer only yes or no%.', 'First write one short sentence about the grammar of the word there, then one about the meaning of the whole text, then on a new line "VERDICT: yes" or "VERDICT: no".') },
    { 'user', ('Text: %s\nOriginal word: %s\nLearner: %s'):format(fill(g, '[' .. w .. ']'), g.seed, w) } }, 160)
  return s:upper():match('VERDICT:%W*(%a+)') == 'YES' and 1 or 0
end

-- Nothing asked: how much likelier the text is with this word than with the
-- seeded one.
function M.weigh(model, g, w) return ask.weight(model, M.names[g.lang], fill(g, w)) - ask.weight(model, M.names[g.lang], fill(g, g.seed)) end

-- Embeddings: the two words, and the two finished texts.
function M.words(model, g, w) return ask.alike(model, g.seed, w) end
function M.texts(model, g, w) return ask.alike(model, fill(g, g.seed), fill(g, w)) end
return M
