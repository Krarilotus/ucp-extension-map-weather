-- Map Weather
--
-- Draws falling particles on the map picture and moves them through weather states that a
-- plugin supplies with setWeather (format: README.md). Without a plugin weather the module
-- patches nothing.
--
--   * The particles are a Map Render layer: drawn on the map picture after the map, below the
--     overlays drawn after it, the screen texts and chat, the menus and the HUD. They never take
--     input. When a zoom module enlarges the picture, they are enlarged with the world (fewer,
--     bigger particles); when it shrinks the picture, they keep their screen size.
--   * The particles move at (game speed / 50) ^ 0.43 times real time, 0.3 to 3: normal at 50,
--     half at 10, double at 250. They keep falling at that speed while the game is paused. The
--     weather state steps in lua every 100 ms and its dwell, fade and linger times are real time.
--     A gap of more than 5 s between steps (the game window was away) does not count, so the
--     weather and the particles go on as they were. A new game or a loaded save starts it again.
--   * The particles stay with the map when the view scrolls. Density and wind vary slightly with
--     the view's place on the map (`variation`).
--   * Gusts and the speeds of the eddy field drift slowly between random values of the module's
--     own random numbers, so the motion does not repeat. Without storm motion in the weather, the
--     particle code is assembled without it.
--   * Pressure is the number of enemy lords attacking the local player, from the moment their
--     army sets out (AI attack phase 3) until it turns back (phase 7 and later). It tilts the
--     drift between states towards stronger ones; it never forces a state.
--   * The map editor gets no weather.

local templates = require("templates")

local M = {}

local AOB = {
  -- head of handleBattleEndMusicTransition: the game mode (GameCore +0x68)
  music = "A1 ? ? ? ? 56 57 BF 01 00 00 00 3B C7 8B F1 0F 84 ? ? ? ? 83 F8 06 0F 84 ? ? ? ? 83 3D ? ? ? ? 05",
  -- determineGameTicksToPerform, after the tick rate is set (with the multiplayer catch-up): ecx is
  -- the tick period in ms; the 6-byte `mov [..], edi` at +16 is hooked
  tick = "8B 15 ? ? ? ? 8B 3D ? ? ? ? 2B D1 03 FA 89 3D ? ? ? ? 79 1D 8B C1 F7 D8",
  -- the game loop's pause check: the pause flag (+2)
  pause = "39 1D ? ? ? ? 75 3A B9 ? ? ? ? E8 ? ? ? ? 85 C0 75 2C B9 ? ? ? ? E8 ? ? ? ? 85 C0 74 1E",
  -- the game speed's range and value: the game mode (+1; 0 or 99 = single player) and the
  -- multiplayer game speed (+39)
  speedRange = "A1 ? ? ? ? 85 C0 74 25 83 F8 63 74 20 8B 44 24 0C 8B 4C 24 10 8B 54 24 14 C7 00 14 00 00 "
    .. "00 C7 01 5A 00 00 00 A1 ? ? ? ? 89 02 C3",
  -- a read of the single-player game speed (+9)
  speed = "8B 35 ? ? ? ? 57 8B 3D ? ? ? ? 3B F7 7D 1D 85 F6 74 19",
  -- the AI's taunt to the player it attacks: the players' data (+0x2300 at +30, +0x2BD8 at +70)
  -- and the local player (+45)
  attacks = "56 8B 74 24 08 56 B9 ? ? ? ? E8 ? ? ? ? 85 C0 74 58 8B C6 69 C0 F4 39 00 00 8B 88 ? ? ? ? 53 "
    .. "8B 1C B5 ? ? ? ? 57 8B 3D ? ? ? ? 33 D2 83 E9 01 3B 1C BD ? ? ? ? 75 05 BA 17 00 00 00 39 B8 ? ? ? ?",
}

local OFF = templates.OFF
local MAX_PARTICLES = 16384
-- the map surface: 4056 pixels per row, at least 2076 rows
local SURF_W, SURF_ROWS = 4056, 2076
local MAX_STATES = 16
-- players' data: 0x39F4 bytes per player 1..8. +0x2300 AI type (0 = no AI), +0x2210 and +0x2244
-- not 0 while the AI does not run (the AI scheduler's own checks), +0x2BA4 AI attack phase,
-- +0x2BD8 the player it attacks
local PLAYER_SIZE = 0x39F4
local AI_TYPE, AI_OUT1, AI_OUT2, ATTACK_PHASE, ATTACK_TARGET = 0x2300, 0x2210, 0x2244, 0x2BA4, 0x2BD8
-- from the game mode (GameCore +0x68): the game's tick count (GameCore +0x98; a new game sets it
-- back) and the tick count at the last map or save load (GameCore +0xA0; written only by the
-- loader)
local TICKS, LOADED = 0x98 - 0x68, 0xA0 - 0x68
-- world pixels of one cell of the map variation field
local FIELD_CELL = 2048

---------------------------------------------------------------------------------------
-- helpers
---------------------------------------------------------------------------------------

local function fail(msg) error(msg, 0) end

local function scan(name)
  local ok, address = pcall(core.AOBScan, AOB[name])
  if not ok or address == nil or address == 0 then fail("could not find " .. name) end
  return address
end

local function u32(address) return core.readInteger(address) & 0xFFFFFFFF end

local function w32(address, value) core.writeInteger(address, math.floor(value) & 0xFFFFFFFF) end

local function fix(v) return math.floor(v * 65536 + 0.5) end

---------------------------------------------------------------------------------------
-- the weather spec
---------------------------------------------------------------------------------------

-- Reads a spec into plain numbers. Wrong types refuse the weather (ERROR); values out of range
-- are clamped and unknown names ignored (WARNING).
local function readSpec(spec)
  local typeErrors, warnings = {}, {}
  local function typeError(path, want) typeErrors[#typeErrors + 1] = path .. " must be " .. want end
  local function warn(msg) warnings[#warnings + 1] = msg end

  local function tab(t, key, path, optional)
    local v = t[key]
    if v == nil then
      if not optional then warn(path .. " is missing") end
      return nil
    end
    if type(v) ~= "table" then typeError(path, "a table") return nil end
    return v
  end

  local function num(t, key, lo, hi, default, path)
    local v = t[key]
    if v == nil then return default end
    if type(v) ~= "number" then typeError(path, "a number") return default end
    if v < lo or v > hi then
      warn(string.format("%s = %s is outside %s..%s", path, tostring(v), tostring(lo), tostring(hi)))
      v = math.max(lo, math.min(hi, v))
    end
    return v
  end

  -- a number or a {low, high} range
  local function range(t, key, lo, hi, default, path)
    local v = t[key]
    if v == nil then return default, default end
    if type(v) == "number" then
      local x = num(t, key, lo, hi, default, path)
      return x, x
    end
    if type(v) ~= "table" then typeError(path, "a number or {low, high}") return default, default end
    local a = num(v, 1, lo, hi, default, path .. "[1]")
    local b = num(v, 2, lo, hi, a, path .. "[2]")
    if b < a then a, b = b, a end
    return a, b
  end

  local function known(t)
    return function(tbl, path)
      for k in pairs(tbl) do
        if not t[k] then warn(path .. "." .. tostring(k) .. " is not a known field") end
      end
    end
  end

  local out = { layers = {}, states = {}, byName = {} }
  if type(spec) ~= "table" then
    typeError("weather", "a table")
    return nil, typeErrors, warnings
  end
  known({ particles = true, states = true, start = true, pressure = true, windChange = true, windEase = true,
    motionStart = true, variation = true })(spec, "weather")

  local p = tab(spec, "particles", "particles") or {}
  known({ color = true, per = true, max = true, layers = true })(p, "particles")
  local color = tab(p, "color", "particles.color", true) or {}
  out.color = {
    num(color, 1, 0, 255, 255, "particles.color[1]"),
    num(color, 2, 0, 255, 255, "particles.color[2]"),
    num(color, 3, 0, 255, 255, "particles.color[3]"),
  }
  out.per = num(p, "per", 50, 1000000, 1000, "particles.per")
  out.max = math.floor(num(p, "max", 1, MAX_PARTICLES, 1000, "particles.max"))
  local layers = tab(p, "layers", "particles.layers") or {}
  local knownLayer = known({ share = true, size = true, speed = true, alpha = true, sway = true,
    swayTime = true, wind = true, soft = true, stretch = true })
  for i, l in ipairs(layers) do
    local path = "particles.layers[" .. i .. "]"
    if i > templates.MAX_LAYERS then
      warn(path .. ": at most " .. templates.MAX_LAYERS .. " layers")
      break
    end
    if type(l) ~= "table" then
      typeError(path, "a table")
    else
      knownLayer(l, path)
      local lo, hi = range(l, "speed", 0, 20, 1, path .. ".speed")
      local sizeLo, sizeHi = range(l, "size", 1, templates.MASK_MAX, 1, path .. ".size")
      out.layers[#out.layers + 1] = {
        share = num(l, "share", 0, 1000, 1, path .. ".share"),
        sizeLo = sizeLo, sizeHi = sizeHi,
        speedLo = lo, speedHi = hi,
        alpha = num(l, "alpha", 0, 1, 1, path .. ".alpha"),
        sway = num(l, "sway", 0, 16, 0, path .. ".sway"),
        swayTime = num(l, "swayTime", 0.5, 60, 4, path .. ".swayTime"),
        wind = num(l, "wind", 0, 4, 1, path .. ".wind"),
        soft = num(l, "soft", 0, 1, 0, path .. ".soft"),
        stretch = num(l, "stretch", 1, 4, 1, path .. ".stretch"),
      }
    end
  end

  local states = tab(spec, "states", "states") or {}
  local knownState = known({ name = true, density = true, speed = true, size = true, wind = true,
    dwell = true, fade = true, fadeOut = true, cooldown = true, next = true, gust = true,
    turbulence = true, lift = true })
  for i, s in ipairs(states) do
    local path = "states[" .. i .. "]"
    if i > MAX_STATES then
      warn(path .. ": at most " .. MAX_STATES .. " states")
      break
    end
    if type(s) ~= "table" then
      typeError(path, "a table")
    elseif type(s.name) ~= "string" then
      typeError(path .. ".name", "a string")
    elseif out.byName[s.name] then
      warn(path .. ": the name " .. s.name .. " is used twice")
    else
      knownState(s, path)
      local st = {
        name = s.name, order = #out.states + 1,
        density = num(s, "density", 0, 1, 0, path .. ".density"),
        speed = num(s, "speed", 0, 4, 1, path .. ".speed"),
        size = num(s, "size", 0.25, 4, 1, path .. ".size"),
        wind = num(s, "wind", 0, 10, 0, path .. ".wind"),
        gust = num(s, "gust", 0, 4, 0, path .. ".gust"),
        turbulence = num(s, "turbulence", 0, 2, 0, path .. ".turbulence"),
        lift = num(s, "lift", 0, 1, 0, path .. ".lift"),
        cooldown = num(s, "cooldown", 0, 86400, 0, path .. ".cooldown"),
        nextRaw = tab(s, "next", path .. ".next", true) or {},
        path = path,
      }
      st.dwellLo, st.dwellHi = range(s, "dwell", 1, 86400, 60, path .. ".dwell")
      st.fadeLo, st.fadeHi = range(s, "fade", 0, 600, 10, path .. ".fade")
      if s.fadeOut ~= nil then
        st.fadeOutLo, st.fadeOutHi = range(s, "fadeOut", 0, 600, 10, path .. ".fadeOut")
      end
      out.states[#out.states + 1] = st
      out.byName[st.name] = st
      if st.gust > 0 or st.turbulence > 0 or st.lift > 0 then out.storm = true end
    end
  end

  local function stateRef(v, path)
    if v == nil then return nil end
    if type(v) ~= "string" then typeError(path, "a state name") return nil end
    local st = out.byName[v]
    if not st then warn(path .. ": no state named " .. v) end
    return st
  end

  for _, st in ipairs(out.states) do
    st.next = {}
    for name, weight in pairs(st.nextRaw) do
      local path = st.path .. ".next." .. tostring(name)
      local target = type(name) == "string" and out.byName[name] or nil
      if type(weight) ~= "number" then
        typeError(path, "a number")
      elseif not target then
        warn(path .. ": no state with this name")
      elseif weight > 0 then
        st.next[#st.next + 1] = { state = target, weight = weight }
      end
    end
    table.sort(st.next, function(a, b) return a.state.order < b.state.order end)
    st.nextRaw = nil
  end

  out.start = stateRef(spec.start, "start") or out.states[1]
  local pr = tab(spec, "pressure", "pressure", true) or {}
  known({ attacks = true, linger = true })(pr, "pressure")
  out.attacks = {}
  local attacks = tab(pr, "attacks", "pressure.attacks", true) or {}
  for i = 1, #attacks do
    out.attacks[i] = num(attacks, i, 1, 100, 1, "pressure.attacks[" .. i .. "]")
  end
  out.lingerLo, out.lingerHi = range(pr, "linger", 0, 3600, 0, "pressure.linger")
  out.windChangeLo, out.windChangeHi = range(spec, "windChange", 1, 3600, 30, "windChange")
  out.windEase = num(spec, "windEase", 0.1, 60, 3, "windEase")
  out.motionStart = num(spec, "motionStart", 0, 0.99, 0, "motionStart")
  out.variation = num(spec, "variation", 0, 0.5, 0, "variation")

  if #out.layers == 0 then warn("particles.layers has no layer") end
  if #out.states == 0 then warn("states has no state") end
  return out, typeErrors, warnings
end

---------------------------------------------------------------------------------------
-- state
---------------------------------------------------------------------------------------

local W                 -- the weather (readSpec)
local A = {}            -- game addresses
local V                 -- the map picture's binding (Map Render)
local D                 -- data block
local PARTS
local masksBuilt = false
local rng = 0x2545F491

-- lua's own xorshift, so the game's random numbers are never touched
local function rand()
  rng = rng ~ ((rng << 13) & 0xFFFFFFFF)
  rng = rng ~ (rng >> 17)
  rng = rng ~ ((rng << 5) & 0xFFFFFFFF)
  return rng / 4294967296
end

local function between(lo, hi) return lo + (hi - lo) * rand() end

local function smooth(x)
  if x <= 0 then return 0 end
  if x >= 1 then return 1 end
  return x * x * (3 - 2 * x)
end

-- A value that eases from one random target to the next, each reached after `spanLo`..`spanHi`
-- seconds; pick() draws the targets.
local function drift(spanLo, spanHi, pick)
  local d = { from = pick(), to = pick(), at = nil, span = between(spanLo, spanHi) }
  return function(t)
    if d.at == nil or t < d.at or t > d.at + 60 then d.at = t end
    while t >= d.at + d.span do
      d.from, d.to = d.to, pick()
      d.at = d.at + d.span
      d.span = between(spanLo, spanHi)
    end
    return d.from + (d.to - d.from) * smooth((t - d.at) / d.span)
  end
end

-- -1..1 from a whole-number place, the same every game
local function hash(ix, iy, k)
  local h = (ix * 374761393 + iy * 668265263 + k * 2246822519) & 0xFFFFFFFF
  h = ((h ~ (h >> 13)) * 1274126177) & 0xFFFFFFFF
  return ((h ~ (h >> 16)) & 0xFFFF) / 32767.5 - 1
end

-- Smooth noise over the map, -1..1: cells of FIELD_CELL world pixels with a random value at each
-- corner, eased in between.
local function field(x, y, k)
  local fx, fy = x / FIELD_CELL, y / FIELD_CELL
  local ix, iy = math.floor(fx), math.floor(fy)
  local u, v = smooth(fx - ix), smooth(fy - iy)
  local a, b = hash(ix, iy, k), hash(ix + 1, iy, k)
  local c, d = hash(ix, iy + 1, k), hash(ix + 1, iy + 1, k)
  local top, bottom = a + (b - a) * u, c + (d - c) * u
  return top + (bottom - top) * v
end

local function s32(address)
  local v = u32(address)
  if v >= 0x80000000 then v = v - 0x100000000 end
  return v
end

local S = {}            -- the running weather
-- gusts: lulls (0) and gusts of 0.3..1, each reached in 2..6 s
local gustDrift = drift(2, 6, function() return rand() < 0.35 and 0 or between(0.3, 1) end)
-- the eddy field: its three waves' speeds (0.55..1.45 of 179, 263 and 331 / 4096 of 1/256 turn
-- per ms) and the turbulence strength (0.6..1.4), each reached in 4..12 s
local WAVE_SPEED = { 179 / 4096, 263 / 4096, 331 / 4096 }
local WAVE_OFF = { OFF.Q1, OFF.Q2, OFF.Q3 }
local function factor() return between(0.55, 1.45) end
local waveDrift = { drift(4, 12, factor), drift(4, 12, factor), drift(4, 12, factor) }
local turbDrift = drift(4, 12, function() return between(0.6, 1.4) end)

local function params(st)
  return { density = st.density, speed = st.speed, size = st.size, wind = st.wind, gust = st.gust,
    turbulence = st.turbulence, lift = st.lift }
end

-- the cross-faded values now, into c
local function current(t, c)
  local k = 1
  if S.fadeTime > 0 then k = smooth((t - S.fadeStart) / S.fadeTime) end
  for key, v in pairs(S.to) do c[key] = S.from[key] + (v - S.from[key]) * k end
  return c
end

local function show(st, t)
  if S.shown == st then return end
  local fade
  if S.shown and S.shown.fadeOutLo then
    fade = between(S.shown.fadeOutLo, S.shown.fadeOutHi)
  else
    fade = between(st.fadeLo, st.fadeHi)
  end
  S.from = current(t, {})
  S.to = params(st)
  S.fadeStart, S.fadeTime = t, fade
  S.shown = st
end

-- The bias stretches the dwell of the strongest state by bias and shrinks the calmest one's by
-- 1 / bias, the states between on a sliding scale.
local function dwellFactor(st)
  if #W.states < 2 then return 1 end
  return S.bias ^ ((st.order - 1) / (#W.states - 1) * 2 - 1)
end

local function enterCalm(st, t)
  S.calm = st
  S.calmFactor = dwellFactor(st)
  S.calmEnd = t + between(st.dwellLo, st.dwellHi) * S.calmFactor
  S.entered[st] = t
end

-- Each next state's weight is multiplied by bias ^ (how many states stronger it is).
local function pickNext(st, t)
  local total, choices = 0, {}
  for _, n in ipairs(st.next) do
    local last = S.entered[n.state]
    if n.state.cooldown <= 0 or last == nil or t - last >= n.state.cooldown then
      local weight = n.weight * S.bias ^ (n.state.order - st.order)
      choices[#choices + 1] = { state = n.state, weight = weight }
      total = total + weight
    end
  end
  if total <= 0 then return st end
  local r = rand() * total
  for _, n in ipairs(choices) do
    r = r - n.weight
    if r < 0 then return n.state end
  end
  return choices[#choices].state
end

local function restart(t)
  S.entered = {}
  S.shown = nil
  S.from = { density = 0, speed = W.start.speed, size = W.start.size, wind = 0, gust = 0,
    turbulence = 0, lift = 0 }
  S.to = S.from
  S.fadeStart, S.fadeTime = t, 0
  S.bias, S.biasEnd = 1, nil
  S.windFrom, S.windTo, S.windStart, S.windNext = 0, 0, t, t
  S.waves, S.clock, S.waveLast = { 0, 0, 0 }, 0, 0
  enterCalm(W.start, t)
  show(W.start, t)
  S.now = {}
  w32(D + OFF.RESET, 1)
end

-- The bias for the number of AI lords attacking the local player: their army has set out (phase
-- 3) and not yet turned back (7 and later).
local function attackBias()
  if not A.players then return 1 end
  local me = u32(A.me)
  local count = 0
  for p = 1, 8 do
    local P = A.players + p * PLAYER_SIZE
    if p ~= me and u32(P + AI_TYPE) ~= 0 and u32(P + AI_OUT1) == 0 and u32(P + AI_OUT2) == 0
      and u32(P + ATTACK_TARGET) == me then
      local phase = u32(P + ATTACK_PHASE)
      if phase >= 3 and phase <= 6 then count = count + 1 end
    end
  end
  if count == 0 then return 1 end
  return W.attacks[math.min(count, #W.attacks)]
end

-- The motion speed for the rate the game ticks at (1000 / the tick period in ms), or with Time
-- Provider for the game speed setting of the game mode; kept while the game is paused, real time
-- before the first tick and without the sites.
local lastSpeed, lastFactor = 0, 1
local function speedFactor()
  if not A.paused or u32(A.paused) ~= 0 then return lastFactor end
  local v
  if A.speed then
    local mode = u32(A.mode)
    v = s32((mode == 0 or mode == 99) and A.speed or A.mpSpeed)
  else
    local p = u32(D + OFF.TICK)
    v = p > 0 and 1000 / p or 0
  end
  if v ~= lastSpeed then
    lastSpeed = v
    lastFactor = v > 0 and math.max(0.3, math.min(3, (v / 50) ^ 0.43)) or 1
  end
  return lastFactor
end

local buildMasks

local function step()
  if not masksBuilt then buildMasks() end
  -- weather time: real time without gaps of more than 5 s
  local now = u32(D + OFF.NOW) / 1000
  local gap = S.last and now - S.last or 0
  if gap < 0 or gap > 5 then gap = 0 end
  S.last = now
  local t = (S.time or 0) + gap
  S.time = t
  local loaded, ticks = u32(A.gamemode + LOADED), u32(A.gamemode + TICKS)
  if loaded ~= S.loaded or ticks < S.ticks then
    S.loaded = loaded
    restart(t)
  end
  S.ticks = ticks
  local f = speedFactor()
  w32(D + OFF.SPD, fix(f))
  -- storm motion runs on motion time
  S.clock = S.clock + gap * f

  -- the bias rises at once and falls after the linger time; the current state's remaining dwell
  -- follows it
  local b = attackBias()
  local bias = S.bias
  if b >= S.bias then
    bias, S.biasEnd = b, nil
  else
    if S.biasEnd == nil then S.biasEnd = t + between(W.lingerLo, W.lingerHi) end
    if t >= S.biasEnd then bias, S.biasEnd = b, nil end
  end
  if bias ~= S.bias then
    S.bias = bias
    local f = dwellFactor(S.calm)
    S.calmEnd = t + (S.calmEnd - t) * f / S.calmFactor
    S.calmFactor = f
  end

  if t >= S.calmEnd then enterCalm(pickNext(S.calm, t), t) end
  show(S.calm, t)

  if t >= S.windNext then
    local sign = (S.windTo < 0) and -1 or 1
    if rand() < 0.25 then sign = -sign end
    S.windFrom = S.windFrom + (S.windTo - S.windFrom) * smooth((t - S.windStart) / W.windEase)
    S.windTo = sign * between(0.25, 1)
    S.windStart = t
    S.windNext = t + between(W.windChangeLo, W.windChangeHi)
  end
  local dir = S.windFrom + (S.windTo - S.windFrom) * smooth((t - S.windStart) / W.windEase)

  local c = current(t, S.now)
  -- the view's place on the map shifts density and wind direction by up to `variation`
  local vary, shift = 1, 0
  if W.variation > 0 then
    local x, y = s32(V.viewX), s32(V.viewY)
    vary = 1 + W.variation * field(x, y, 1)
    shift = W.variation * field(x, y, 2)
  end
  local w, h = V.mapArea()
  local count = 0
  if w > 0 and h > 0 then count = math.min(W.max, math.floor(w * h / W.per)) end
  -- an enlarged world shows less of it: fewer, bigger particles
  local zoom = u32(V.zoom) / 65536
  if zoom < 1 then zoom = 1 end
  local active = math.min(count, math.floor(c.density * vary * count / (zoom * zoom) + 0.5))
  w32(D + OFF.AEND, PARTS + active * templates.PART_SIZE)
  w32(D + OFF.SPEED, fix(c.speed))
  w32(D + OFF.SIZE, fix(c.size))
  local wind = c.wind * (dir + shift)
  if W.storm then
    -- storm motion grows from 0 at motionStart to full at density 1
    local m = 1
    if W.motionStart > 0 then m = smooth((c.density - W.motionStart) / (1 - W.motionStart)) end
    local gust, turbulence, lift = c.gust * m, c.turbulence * m * turbDrift(S.clock), c.lift * m
    local g = gustDrift(S.clock)
    -- gusts blow in the wind's direction, easing through zero when it turns
    wind = wind + gust * math.max(-1, math.min(1, 4 * dir)) * g
    -- the eddy field's phases in time, at drifting speeds
    local ms = (S.clock - S.waveLast) * 1000
    S.waveLast = S.clock
    for i = 1, 3 do
      S.waves[i] = (S.waves[i] + WAVE_SPEED[i] * waveDrift[i](S.clock) * ms) % 256
      w32(D + WAVE_OFF[i], math.floor(S.waves[i]))
    end
    w32(D + OFF.TURB, fix(turbulence * 0.06))
    -- the share of the fall an updraft of strength 1 takes away: up to 1.125, so a particle
    -- rises at most at 1/8 of its fall speed
    w32(D + OFF.LIFT, fix(1.125 * lift * (0.65 + 0.35 * g)))
    w32(D + OFF.MOVE, (turbulence > 0 or lift > 0) and 1 or 0)
  end
  -- px per 1/60 s to px per ms
  w32(D + OFF.WIND, fix(wind * 0.06))
end

local function safeStep()
  local ok, err = pcall(step)
  if not ok then
    w32(D + OFF.ON, 0)
    log(ERROR, "Map Weather is off: " .. tostring(err))
  end
end

---------------------------------------------------------------------------------------
-- install
---------------------------------------------------------------------------------------

local function spread565(r, g, b)
  local p = ((r >> 3) << 11) | ((g >> 2) << 5) | (b >> 3)
  return (p | (p << 16)) & 0x07E0F81F
end

local function spread555(r, g, b)
  local p = ((r >> 3) << 10) | ((g >> 3) << 5) | (b >> 3)
  return (p | (p << 16)) & 0x03E07C1F
end

-- A soft ellipse `size` pixels wide and size x stretch high in a box of whole pixels: 4 x 4
-- samples per pixel, full inside (1 - soft) of the radius, fading to nothing at the edge.
-- Coverage 0..32.
local function makeMask(size, soft, stretch)
  local w = math.ceil(size)
  local h = math.max(1, math.ceil(size * stretch))
  local rx, ry = size / 2, size * stretch / 2
  local cx, cy = w / 2, h / 2
  local bytes = {}
  for y = 0, h - 1 do
    for x = 0, w - 1 do
      local sum = 0
      for sy = 0, 3 do
        for sx = 0, 3 do
          local dx = (x + (sx + 0.5) / 4 - cx) / rx
          local dy = (y + (sy + 0.5) / 4 - cy) / ry
          local r = math.sqrt(dx * dx + dy * dy)
          if soft <= 0 then
            if r <= 1 then sum = sum + 1 end
          else
            sum = sum + math.max(0, math.min(1, (1 - r) / soft))
          end
        end
      end
      bytes[#bytes + 1] = math.floor(32 * sum / 16 + 0.5)
    end
  end
  local peak, at = 0, 1
  for i, b in ipairs(bytes) do
    if b > peak then peak, at = b, i end
  end
  -- 8 bytes more: the blend reads coverage eight bytes at a time
  local m = core.allocate(20 + #bytes + 8, true)
  w32(m, w)
  w32(m + 4, h)
  w32(m + 8, peak)
  w32(m + 12, (at - 1) % w)
  w32(m + 16, (at - 1) // w)
  core.writeBytes(m + 20, bytes)
  return m
end

-- The mask tables, one per shape, made on the first step in a game rather than at startup.
buildMasks = function()
  local tables = {}
  for i, l in ipairs(W.layers) do
    local key = l.soft .. "/" .. l.stretch
    if not tables[key] then
      local t = core.allocate(4 * templates.MASK_STEPS, true)
      for k = 0, templates.MASK_STEPS - 1 do w32(t + 4 * k, makeMask(1 + k / 4, l.soft, l.stretch)) end
      tables[key] = t
    end
    w32(D + OFF.LAYERS + (i - 1) * templates.LAYER_SIZE + 28, tables[key])
  end
  masksBuilt = true
end

-- The pause flag and the tick scheduler's hook site, or with Time Provider (it runs the ticks
-- itself and ends the scheduler before the site) the game speed settings and the game mode.
local function bindSpeed(timeProvider)
  local paused = u32(scan("pause") + 2)
  if timeProvider then
    local range = scan("speedRange")
    A.mode, A.mpSpeed, A.speed = u32(range + 1), u32(range + 39), u32(scan("speed") + 9)
  else
    A.tick = scan("tick")
  end
  A.paused = paused
end

-- The players' data and the local player, bound only for a weather with attack states.
local function bindAttacks()
  local site = scan("attacks")
  local players = u32(site + 30) - AI_TYPE
  if u32(site + 70) - ATTACK_TARGET ~= players then fail("the players' data is not where expected") end
  A.me = u32(site + 45)
  A.players = players
end

local function install()
  -- find everything first; nothing is patched before all of it was found
  local render = modules["map-render"]
  A.gamemode = u32(scan("music") + 1)
  local timeProvider = modules.timeprovider ~= nil
  if timeProvider then log(INFO, "Map Weather: Time Provider runs the game ticks; the particles follow the game speed setting") end
  local found, err = pcall(bindSpeed, timeProvider)
  if not found then log(ERROR, "Map Weather: the particles ignore the game speed: " .. tostring(err)) end
  if #W.attacks > 0 then
    local ok, err = pcall(bindAttacks)
    if not ok then log(ERROR, "Map Weather: attack pressure is off: " .. tostring(err)) end
  end

  -- memory
  D = core.allocate(templates.DATA_SIZE, true)
  PARTS = core.allocate(W.max * templates.PART_SIZE, true)
  local sine = core.allocate(256 * 4, true)
  for k = 0, 255 do w32(sine + 4 * k, fix(math.sin(2 * math.pi * k / 256))) end

  local r, g, b = math.floor(W.color[1]), math.floor(W.color[2]), math.floor(W.color[3])
  w32(D + OFF.C565, spread565(r, g, b))
  w32(D + OFF.C555, spread555(r, g, b))
  -- the SSE2 blend's constants per colour mode, eight words each, 16-byte aligned: 32, the blue,
  -- green and red masks, blue, green, red, the kept top bit, the red shift, masks of 1 to 7 lanes
  local xk = core.allocate(2 * 0x100 + 16, true)
  xk = (xk + 15) & ~15
  local function words(at, v)
    for k = 0, 3 do w32(at + 4 * k, v | (v << 16)) end
  end
  local function block(at, gMask, rShift, top, cr, cg, cb)
    for k, v in ipairs({ 32, 31, gMask, 31, cb, cg, cr, top }) do words(at + 16 * (k - 1), v) end
    w32(at + 128, rShift)
    for n = 1, 7 do
      for k = 0, n - 1 do core.writeSmallInteger(at + 128 + 16 * n + 2 * k, 0xFFFF) end
    end
  end
  block(xk, 63, 11, 0, r >> 3, g >> 2, b >> 3)
  block(xk + 0x100, 31, 10, 0x8000, r >> 3, g >> 3, b >> 3)
  w32(D + OFF.NLAYERS, #W.layers)
  w32(D + OFF.RNG, 0x9E3779B9)
  w32(D + OFF.SPD, 0x10000)
  local total = 0
  for _, l in ipairs(W.layers) do total = total + l.share end
  local cum = 0
  for i, l in ipairs(W.layers) do
    local L = D + OFF.LAYERS + (i - 1) * templates.LAYER_SIZE
    cum = cum + l.share
    local bound = (i == #W.layers or total <= 0) and 0x10000 or math.floor(cum / total * 0x10000)
    w32(L + 0, bound)
    w32(L + 4, fix(l.speedLo * 0.06))
    w32(L + 8, fix((l.speedHi - l.speedLo) * 0.06))
    w32(L + 12, math.floor(l.sway + 0.5))
    w32(L + 16, math.floor(65536 / (l.swayTime * 1000) + 0.5))
    w32(L + 20, fix(l.wind))
    w32(L + 24, math.floor(l.alpha * 1024 + 0.5))
    w32(L + 32, fix(l.sizeLo))
    w32(L + 36, fix(l.sizeHi - l.sizeLo))
  end

  local pad = utils.createLuaFunctionWrapper(function(registers)
    safeStep()
    return registers
  end)
  -- one fully covered pixel (the core of a particle drawn smaller than at 100 %)
  local corePixel = core.allocate(29, true)
  w32(corePixel, 1)
  w32(corePixel + 4, 1)
  w32(corePixel + 8, 32)
  core.writeBytes(corePixel + 20, { 32 })
  local values = {
    GAMEMODE = A.gamemode, TIMEGET = V.timeGetTime, RESX = V.resX, RESY = V.resY,
    HUDFLAG = V.menuBar, SURFPTR = V.surface, CAMX = V.camX, CAMY = V.camY,
    VIEWX = V.viewX, VIEWY = V.viewY, ZOOMOUT = V.zoomedOut,
    COLORMODE = V.colorMode, PITCH = V.pitch, SCALE = V.scale, ZOOM = V.zoom, SMOOTH = V.smooth,
    SURF_W = SURF_W, SURF_ROWS = SURF_ROWS,
    PARTS = PARTS, PARTS_DW = W.max * templates.PART_SIZE // 4, SINE = sine, PAD = pad,
    LAYER_SIZE = templates.LAYER_SIZE, MASK_MAX = templates.MASK_MAX, LIFE = templates.LIFE,
    CORE = corePixel, STORM = W.storm and 1 or 0, X565 = xk, X555 = xk + 0x100,
  }
  for name, o in pairs(OFF) do values["D_" .. name] = D + o end
  -- each script gets only the values it uses (every name takes some of FASM's fixed 64 KB)
  local function assemble(script)
    local used = {}
    for name, value in pairs(values) do
      if script:find("%f[%w_]" .. name .. "%f[^%w_]") then used[name] = value end
    end
    return core.allocateAssembly(script, used)
  end
  values.BLIT = assemble(templates.blit)
  values.SPAWN = assemble(templates.spawn)
  values.SHOW = assemble(templates.show)
  values.PARTICLES = assemble(templates.particles)
  values.VIEW = assemble(templates.view)
  local draw = assemble(templates.frame)

  -- the tick scheduler stores its tick period
  if A.tick then core.insertCode(A.tick + 16, 6, { 0x89, 0x0D, core.itob(D + OFF.TICK) }, nil, "after") end
  render:addLayer(draw)
  w32(D + OFF.ON, 1)
end

---------------------------------------------------------------------------------------
-- API
---------------------------------------------------------------------------------------

---Sets the weather; called by a plugin's enable. One weather per game start.
---@param spec table the weather (format: README.md)
---@return boolean true when the weather is on
function M:setWeather(spec)
  if W then
    log(WARNING, "Map Weather: a weather is already set, the second one is ignored")
    return false
  end
  local out, typeErrors, warnings = readSpec(spec)
  for _, msg in ipairs(warnings) do log(WARNING, "Map Weather: " .. msg) end
  if #typeErrors > 0 then
    log(ERROR, "Map Weather is off: " .. table.concat(typeErrors, "; "))
    return false
  end
  if #out.layers == 0 or #out.states == 0 then return false end
  W = out
  -- the map picture's binding; Map Render reports why it is missing
  local bound, view = pcall(function() return modules["map-render"]:binding() end)
  if not bound then
    log(WARNING, "Map Weather is off: Map Render's map picture binding is unavailable")
    return false
  end
  if view.viewX == nil then
    log(ERROR, "Map Weather is off: Map Render's binding has no view position (viewX)")
    return false
  end
  V = view
  local ok, err = pcall(install)
  if not ok then
    log(ERROR, "Map Weather is off: " .. tostring(err))
    return false
  end
  log(INFO, string.format("Map Weather: on, %d states, up to %d particles", #W.states, W.max))
  return true
end

function M:enable(config) end

function M:disable(config) end

-- Plugins only see what is listed as public.
return M, { public = { "setWeather" } }
