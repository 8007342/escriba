-- Simulation of the practice director (openspec/changes/practice-modes,
-- design D6-D8). Run: lua docs/research/practice-modes/director_sim.lua
--
-- It models only the director: which card comes next given each card's
-- estimated success chance and the learner's strain. The planner's own
-- rules (due first, gates, ladders) are replaced by a pool of cards that
-- is refilled every turn. Numbers here are the ones in design.md; change
-- them in both places.
--
-- A learner type is: the true success chance of its ordinary cards, of its
-- hardest cards (peak material) and of its relief cards, and the error of
-- the app's estimate (bias: estimate minus truth; noise: uniform +-).

local R = { -- the rules
  round = 30, open = 2, close = 2,
  buildStart = 0.90, buildStep = 0.03, buildCards = 5, buildFloor = 0.75,
  peakLo = 0.60, peakHi = 0.75, peakMax = 2,
  relief = 0.95, reliefMin = 2, reliefMax = 4,
  calm = 0.30, strained = 0.60,
  miss = 0.40, slow = 0.15, hesitate = 0.05, cleanDecay = 0.60,
  tenseTarget = 0.90, calmWaveStart = 0.87,
}

local function clamp(x, lo, hi) return math.max(lo, math.min(hi, x)) end

local seed = 20261228
local function rnd() -- small LCG so that runs repeat on any Lua build
  seed = (seed * 1103515245 + 12345) % 2147483648
  return seed / 2147483648
end
local function uni(a, b) return a + (b - a) * rnd() end

-- One candidate card: true chance t, estimated chance e, kind.
local function card(L, kind)
  local t
  if kind == 'relief' then t = uni(L.relief[1], L.relief[2])
  elseif kind == 'hard' then t = uni(L.hard[1], L.hard[2])
  else t = uni(L.ordinary[1], L.ordinary[2]) end
  local e = clamp(t + L.bias + uni(-L.noise, L.noise), 0.05, 0.99)
  -- A relief card has its model shown or is very well known: the estimate
  -- of those is not biased the same way (it rests on many attempts).
  if kind == 'relief' then e = clamp(t + uni(-0.02, 0.02), 0.05, 0.99) end
  return { t = t, e = e, kind = kind }
end

local function pool(L)
  local p = {}
  for _ = 1, 8 do p[#p + 1] = card(L, 'ordinary') end
  for _ = 1, 3 do p[#p + 1] = card(L, 'hard') end
  for _ = 1, 3 do p[#p + 1] = card(L, 'relief') end
  return p
end

local function nearest(p, target, lo, hi)
  local best
  for _, c in ipairs(p) do
    if c.e >= lo and c.e <= hi then
      if not best or math.abs(c.e - target) < math.abs(best.e - target) then best = c end
    end
  end
  return best
end

local function highest(p)
  local best
  for _, c in ipairs(p) do if not best or c.e > best.e then best = c end end
  return best
end

-- Plays one round. director=false: a card at random from the ordinary and
-- hard cards (what a planner without a director does, more or less).
local function round(L, director)
  local strain, phase, n = 0, 'build', 0
  local target, peaks, reliefs = R.buildStart, 0, 0
  local gentle = false
  local out = { ok = 0, run = 0, longest = 0, easy = 0, hard = 0, misses = 0, reliefCards = 0 }
  for i = 1, R.round do
    local p = pool(L)
    local c
    if not director then
      repeat c = p[1 + math.floor(rnd() * #p)] until c.kind ~= 'relief'
    elseif i <= R.open then
      c = nearest(p, 0.93, R.buildStart, 1) or highest(p)
    elseif i > R.round - R.close then
      c = nearest(p, 0.97, i == R.round and R.relief or R.buildStart, 1) or highest(p)
    else
      if strain >= R.strained and phase ~= 'relief' then phase, reliefs = 'relief', 0 end
      if phase == 'relief' then
        c = nearest(p, 0.98, R.relief, 1) or highest(p)
      elseif phase == 'peak' then
        c = nearest(p, R.peakLo, R.peakLo, R.peakHi) or nearest(p, R.buildFloor, R.peakLo, 1) or highest(p)
      else
        local t = target
        if strain >= R.calm or gentle then t = math.max(t, R.tenseTarget) end
        c = nearest(p, t, R.peakLo, 1) or highest(p)
      end
    end
    -- the learner writes it
    local ok = rnd() < c.t
    local slow = ok and rnd() < 0.6 * (1 - c.t)
    local hes = ok and not slow and rnd() < 0.3 * (1 - c.t)
    if not ok then strain = strain + R.miss
    elseif slow then strain = strain + R.slow
    elseif hes then strain = strain + R.hesitate
    else strain = strain * R.cleanDecay end
    strain = clamp(strain, 0, 1)
    out.ok = out.ok + (ok and 1 or 0)
    if ok then out.run = 0 else
      out.run = out.run + 1; out.misses = out.misses + 1
      out.longest = math.max(out.longest, out.run)
    end
    if c.t > 0.95 then out.easy = out.easy + 1 end
    if c.t <= 0.85 then out.hard = out.hard + 1 end
    -- next phase
    if director and i > R.open and i <= R.round - R.close then
      if phase == 'relief' then
        reliefs = reliefs + 1
        out.reliefCards = out.reliefCards + 1
        if (reliefs >= R.reliefMin and strain < R.calm) or reliefs >= R.reliefMax then
          if reliefs >= R.reliefMax and strain >= R.calm then gentle = true end
          phase, n, target, peaks = 'build', 0, R.buildStart, 0
        end
      elseif phase == 'peak' then
        peaks = peaks + 1
        if strain >= R.calm then
          phase, reliefs = 'relief', (strain >= R.strained) and 0 or (R.reliefMin - 1)
        elseif peaks >= R.peakMax then
          phase, n, target, peaks = 'build', 0, R.calmWaveStart, 0
        end
      else
        n = n + 1
        target = math.max(R.buildFloor, target - R.buildStep)
        if n >= R.buildCards and strain < R.calm and not gentle then phase, peaks = 'peak', 0 end
      end
    end
  end
  return out
end

local function run(name, L, director)
  local N = 4000
  local ok, longest, worst, over2, easy, hard, relief = 0, 0, 0, 0, 0, 0, 0
  local hist = {}
  for _ = 1, N do
    local o = round(L, director)
    ok = ok + o.ok; longest = longest + o.longest
    worst = math.max(worst, o.longest)
    if o.longest > 2 then over2 = over2 + 1 end
    easy = easy + o.easy; hard = hard + o.hard; relief = relief + o.reliefCards
    hist[#hist + 1] = o.longest
  end
  table.sort(hist)
  print(string.format('%-34s %-9s success %5.1f%%  longest miss run: mean %.2f  p95 %d  max %d  rounds with 3+ in a row %4.1f%%  easy(>.95) %4.1f%%  hard(<=.85) %4.1f%%  relief cards/round %.1f',
    name, director and 'director' or 'none', 100 * ok / (N * R.round), longest / N, hist[math.floor(N * 0.95)], worst,
    100 * over2 / N, 100 * easy / (N * R.round), 100 * hard / (N * R.round), relief / N))
end

local learners = {
  { 'struggling, estimate +0.10 high', { ordinary = { 0.55, 0.90 }, hard = { 0.35, 0.60 }, relief = { 0.93, 0.99 }, bias = 0.10, noise = 0.05 } },
  { 'struggling, estimate +0.20 high', { ordinary = { 0.50, 0.85 }, hard = { 0.30, 0.55 }, relief = { 0.90, 0.99 }, bias = 0.20, noise = 0.08 } },
  { 'middle, estimate right', { ordinary = { 0.70, 0.97 }, hard = { 0.55, 0.75 }, relief = { 0.95, 0.99 }, bias = 0, noise = 0.05 } },
  { 'expert, estimate -0.05 low', { ordinary = { 0.90, 0.99 }, hard = { 0.75, 0.90 }, relief = { 0.98, 0.995 }, bias = -0.05, noise = 0.03 } },
  { 'expert, nothing hard left', { ordinary = { 0.95, 0.995 }, hard = { 0.93, 0.98 }, relief = { 0.99, 0.999 }, bias = 0, noise = 0.02 } },
}
for _, l in ipairs(learners) do
  run(l[1], l[2], false)
  run(l[1], l[2], true)
end
