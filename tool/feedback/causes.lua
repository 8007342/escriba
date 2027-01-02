-- Counts the rows of causes_test.dart:
--   lua tool/feedback/causes.lua rows1.tsv rows2.tsv ... [limit=marksHigh:0.15 most=marksHigh:0.5 ...]
-- For each script and cause: how often it was named, how often rightly, on
-- how much right ink, and what else had been planted when it was wrong. Only
-- the cause that helped most counts as named.
local limit, most, files = {}, {}, {}
for _, a in ipairs(arg) do
  local which, id, by = a:match("^(%a+)=(%w+):([%d.]+)$")
  if id then (which == "most" and most or limit)[id] = tonumber(by) else files[#files + 1] = a end
end
local function split(s, sep)
  local t = {}
  for x in (s .. sep):gmatch("(.-)" .. sep) do t[#t + 1] = x end
  return t
end
local want = {
  marksHigh = { "marks moved", "-1" }, marksLow = { "marks moved", "1" },
  narrow = { "width", "-1" }, wide = { "width", "1" },
  tooHigh = { "height on the line", "-1" }, tooLow = { "height on the line", "1" },
  leansRight = { "lean", "1" }, leansLeft = { "lean", "-1" },
}
local tally, notes, asked, far = {}, {}, {}, {}
local function at(t, ...)
  for _, k in ipairs { ... } do t[k] = t[k] or {} t = t[k] end
  return t
end
local function add(t, k) t[k] = (t[k] or 0) + 1 end
for _, f in ipairs(files) do
  for line in io.lines(f) do
    local r = split(line, "\t")
    local group, script, kind, sign, legible, note, off, said = r[1], r[2], r[5], r[6], r[9], r[10], r[12], r[13]
    local key = script .. " " .. group
    add(at(asked, key), kind .. (legible == "true" and " passed" or " refused"))
    if legible ~= "true" and r[11] ~= "true" then
      add(at(notes, key, kind), note)
      for id, by in said:gmatch("(%w+):(%-?[%d.]+):") do
        -- Of two faults at once only the first has its sign written down.
        local unclear = kind == "marks moved + width" and (id == "narrow" or id == "wide") or kind == "marks moved + lean" and id:sub(1, 5) == "leans"
        if not unclear and math.abs(tonumber(by)) >= (limit[id] or 0) and math.abs(tonumber(by)) <= (most[id] or 9) then
          local t = at(tally, key, id)
          local w = want[id]
          local ok = kind:sub(1, #w[1]) == w[1] and sign == w[2] or kind == "word moved" and id:sub(1, 3) == "too" and sign == w[2]
          add(t, "fired")
          if ok then add(t, "right") else add(at(t, "wrong"), kind .. (sign == "0" and "" or sign == "1" and " +" or " -")) end
          if kind == "nothing" then add(t, "onRight") end
        end
      end
      if off ~= "" then
        add(at(far, key), "all")
        if tonumber(off) <= 0.12 then add(at(far, key), "near") end
      end
    end
  end
end
local function keys(t)
  local k = {}
  for x in pairs(t) do k[#k + 1] = x end
  table.sort(k)
  return k
end
local function line(t)
  local k = keys(t)
  table.sort(k, function(a, b) return t[a] > t[b] end)
  local o = {}
  for i = 1, math.min(6, #k) do o[i] = k[i] .. " " .. t[k[i]] end
  return table.concat(o, ", ")
end
for _, key in ipairs(keys(asked)) do
  local a = asked[key]
  local clean, bad = (a["nothing passed"] or 0) + (a["nothing refused"] or 0), a["nothing refused"] or 0
  print(("\n## %s: right ink %d, refused %d"):format(key, clean, bad))
  for _, kind in ipairs(keys(notes[key] or {})) do
    local n, p = a[kind .. " refused"], a[kind .. " passed"] or 0
    print(("  %-28s refused %4d of %4d   now: %s"):format(kind, n, n + p, line(notes[key][kind])))
  end
  for _, id in ipairs(keys(tally[key] or {})) do
    local t = tally[key][id]
    print(("  %-10s named %4d, right %3d%%, on right ink %d   wrong: %s"):format(id, t.fired, math.floor(100 * (t.right or 0) / t.fired + 0.5), t.onRight or 0, line(t.wrong or {})))
  end
  if far[key] then print(("  place shown within 0.12: %d of %d"):format(far[key].near or 0, far[key].all)) end
end
