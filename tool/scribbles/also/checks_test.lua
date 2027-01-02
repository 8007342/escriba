#!/usr/bin/env lua
-- What build.lua refuses, and what it lets through, in Hebrew, Japanese, Spanish and French.
--   lua tool/scribbles/also/checks_test.lua
local here = arg[0]:match('^(.*)/[^/]*$') or '.'
package.path = here .. '/../../content/?.lua;' .. package.path
local json = require('json')
local root = os.tmpname()
os.remove(root)
os.execute(("mkdir -p '%s/docs/research/scribbles/content' '%s/docs/research/scribbles/also' '%s/assets/scribbles'"):format(root, root, root))
local function put(path, s) local f = assert(io.open(root .. '/' .. path, 'w')) f:write(s) f:close() end

local failed, n = 0, 0
-- One sentence and one line of the list: what the build says must hold `says`
-- (nil: it must be content).
local function case(lang, text, answer, words, says, more)
  n = n + 1
  local s = { id = lang .. '.x.1', text = text, answer = answer, blank = 'word', kind = more or 'diary', words = json.arr {} }
  -- Another sentence brings in every letter.
  local letters = 'אבגדהוזחטיכלמנסעפצקרשתךםןףץ'
  if lang == 'ja' then
    letters = '猫犬水氷花本人電車'
    for c = 0x3041, 0x30FC do letters = letters .. utf8.char(c) end
  end
  if lang == 'es' or lang == 'fr' then letters = 'abcdefghijklmnopqrstuvwxyzñ' end
  local all = { id = lang .. '.x.2', text = letters .. ' {}', answer = answer, blank = 'word', kind = 'diary', words = json.arr {} }
  local function line(t) return (json.encode(t):gsub('\n%s*', '')) .. '\n' end
  put(('docs/research/scribbles/content/%s.jsonl'):format(lang), line(s) .. line(all))
  put(('docs/research/scribbles/also/%s.txt'):format(lang), ('x.1 %s %s\n'):format(answer, words))
  local p = io.popen(("ESCRIBA_ROOT='%s' lua '%s/build.lua' --tree '%s' %s 2>&1"):format(root, here, root, lang))
  local out = p:read('a')
  p:close()
  local wrong = out:match('\n(' .. lang .. '%.txt:.*)') or not out:find('gaps with other answers') and out or nil
  if (says == nil) ~= (wrong == nil) or says and not wrong:find(says, 1, true) then
    failed = failed + 1
    print(('%s %s %s: expected %s, got %s'):format(lang, answer, words, says or 'nothing', wrong or 'nothing'))
  end
end

case('he', 'קר לי. תסגור את {}!', 'החלון', '= הדלת')
case('he', 'קר לי. תסגור את {}!', 'החלון', '= דלת', 'does not go with "את"')
case('he', 'אני גר ב{} קטן.', 'בית', '= כפר')
case('he', 'אני גר ב{} קטן.', 'בית', '= הכפר', 'does not go with "ב"')
case('he', 'יש לי {} חדש.', 'תיק', '= ארנק, מעיל')
case('he', 'יש לי {} חדש.', 'תיק', '= עיפרונ', 'ends in ן')
case('he', 'יש לי {} חדש.', 'תיק', '= ארםק', 'only at the end')
case('he', 'יש לי {} חדש.', 'תיק', '= אַרנק', 'without points')
case('he', 'יש לי {} חדש.', 'תיק', '= קטשופ')
case('he', 'הכלב ראה {} חדש.', 'חתול', '= כלב', 'stands in the sentence')
case('he', 'יש לי {} חדש.', 'תיק', '= תיל', 'looks too much like')
case('he', 'יש לי {} חדש.', 'תיק', '= ארנק', 'keeps its word', 'proverb')
case('ja', 'お{}を のむ。', 'ちゃ', '= みず')
case('ja', 'お{}を のむ。', 'ちゃ', '= おゆ', 'does not go with "お"')
case('ja', '{}が いる。', '犬', '= 猫')
case('ja', '{}が いる。', '犬', '= 人, 花')
case('ja', '{}が いる。', '人', '= 入', 'letter no sentence has')
case('ja', '{}が ある。', '水', '= 氷', 'looks too much like')
case('ja', '{}が ある。', 'て', '= で', 'looks too much like')
case('ja', '{}が ある。', 'て', '= め')
case('ja', '{}が ある。', '水', '~ みず')
case('ja', 'しずか{}。', 'です', '= だね')
case('ja', '{}な 人。', 'しずか', '= まじめ, きれい')
case('ja', '{}な 人。', 'しずか', '= たかい', 'does not go with "な"')
case('ja', '{}に のる。', 'でんしゃ', '= ﾊﾞｽ', 'another width')
case('ja', '{}に のる。', 'でんしゃ', '= っふね', 'cannot begin so')
case('ja', 'バスを おりて {}に のる。', 'でんしゃ', '= バス', 'stands in the sentence')
case('es', 'Mañana voy a {} el tren.', 'tomar', '= agarrar')
case('es', 'Mañana voy a {} el tren.', 'tomar', '= coger', 'rude in some countries')
case('es', 'En la playa hay {}.', 'arena', '= conchas', 'rude in some countries')
case('fr', 'Il y a une {} noire.', 'robe', '= chatte', 'rude in some countries')
os.execute(("rm -r '%s'"):format(root))
print(('%d of %d as they should be'):format(n - failed, n))
os.exit(failed == 0 and 0 or 1)
