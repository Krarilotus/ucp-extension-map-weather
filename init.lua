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
--   * The particles move in real time: they keep falling while the game is paused and do not
--     follow the game speed. The weather state steps in lua every 100 ms.
--   * Storm motion (gust, turbulence, lift) comes from the wall clock and fixed waves: no random
--     numbers. Without it in the weather, the particle code is assembled without it.
--   * Pressure is the game's own battle music state: battle music on (the state that switches
--     the music to the battle tune) and its "large army" level.
--   * The map editor gets no weather.

local templates = require("templates")

local M = {}

local AOB = {
  -- head of handleBattleEndMusicTransition: the game mode and the music state
  music = "A1 ? ? ? ? 56 57 BF 01 00 00 00 3B C7 8B F1 0F 84 ? ? ? ? 83 F8 06 0F 84 ? ? ? ? 83 3D ? ? ? ? 05",
  -- head of the function that starts the battle music: the music fields it sets
  battle = "83 3D ? ? ? ? 05 57 8B F9 0F 84 ? ? ? ? 53 56 8B 74 24 10 33 DB C7 05 ? ? ? ? 02 00 00 00 "
    .. "89 1D ? ? ? ? C7 05 ? ? ? ? 05 00 00 00 89 1D ? ? ? ? 89 35 ? ? ? ?",
}

local OFF = templates.OFF
local MAX_PARTICLES = 16384
-- the map surface: 4056 pixels per row, at least 2076 rows
local SURF_W, SURF_ROWS = 4056, 2076
local MAX_STATES = 16
-- music state: +0x00 = 5 while battle music plays, +0x10 = 1 for a large army, +0x18 = 1 once
-- the battle music ends
local MUSIC_BATTLE, MUSIC_LEVEL, MUSIC_ENDING = 0x00, 0x10, 0x18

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
    motionStart = true })(spec, "weather")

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
  known({ battle = true, large = true, linger = true, after = true })(pr, "pressure")
  out.battle = stateRef(pr.battle, "pressure.battle")
  out.large = stateRef(pr.large, "pressure.large") or out.battle
  out.after = stateRef(pr.after, "pressure.after")
  out.lingerLo, out.lingerHi = range(pr, "linger", 0, 3600, 0, "pressure.linger")
  out.windChangeLo, out.windChangeHi = range(spec, "windChange", 1, 3600, 30, "windChange")
  out.windEase = num(spec, "windEase", 0.1, 60, 3, "windEase")
  out.motionStart = num(spec, "motionStart", 0, 0.99, 0, "motionStart")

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

local S = {}            -- the running weather

local function params(st)
  return { density = st.density, speed = st.speed, size = st.size, wind = st.wind, gust = st.gust,
    turbulence = st.turbulence, lift = st.lift }
end

local function current(t)
  local k = 1
  if S.fadeTime > 0 then k = smooth((t - S.fadeStart) / S.fadeTime) end
  local c = {}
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
  S.from = current(t)
  S.to = params(st)
  S.fadeStart, S.fadeTime = t, fade
  S.shown = st
end

local function enterCalm(st, t)
  S.calm = st
  S.calmEnd = t + between(st.dwellLo, st.dwellHi)
  S.entered[st] = t
end

local function pickNext(st, t)
  local total, choices = 0, {}
  for _, n in ipairs(st.next) do
    local last = S.entered[n.state]
    if n.state.cooldown <= 0 or last == nil or t - last >= n.state.cooldown then
      choices[#choices + 1] = n
      total = total + n.weight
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
  S.pressure, S.pressureEnd = nil, nil
  S.windFrom, S.windTo, S.windStart, S.windNext = 0, 0, t, t
  enterCalm(W.start, t)
  show(W.start, t)
  w32(D + OFF.RESET, 1)
end

local function pressureState()
  if not A.music then return nil end
  if u32(A.music + MUSIC_BATTLE) ~= 5 or u32(A.music + MUSIC_ENDING) ~= 0 then return nil end
  if u32(A.music + MUSIC_LEVEL) == 1 then return W.large end
  return W.battle
end

local buildMasks

local function step()
  if not masksBuilt then buildMasks() end
  local t = u32(D + OFF.NOW) / 1000
  if S.last == nil or t - S.last > 5 or t < S.last then restart(t) end
  S.last = t

  -- pressure holds its state while the battle music plays and for the linger time after it
  local p = pressureState()
  if p then
    S.pressure, S.pressureEnd = p, nil
  elseif S.pressure then
    if S.pressureEnd == nil then S.pressureEnd = t + between(W.lingerLo, W.lingerHi) end
    if t >= S.pressureEnd then
      S.pressure, S.pressureEnd = nil, nil
      if W.after then enterCalm(W.after, t) end
    end
  end

  if t >= S.calmEnd then enterCalm(pickNext(S.calm, t), t) end
  local target = S.calm
  if S.pressure and S.pressure.order > target.order then target = S.pressure end
  show(target, t)

  if t >= S.windNext then
    local sign = (S.windTo < 0) and -1 or 1
    if rand() < 0.25 then sign = -sign end
    S.windFrom = S.windFrom + (S.windTo - S.windFrom) * smooth((t - S.windStart) / W.windEase)
    S.windTo = sign * between(0.25, 1)
    S.windStart = t
    S.windNext = t + between(W.windChangeLo, W.windChangeHi)
  end
  local dir = S.windFrom + (S.windTo - S.windFrom) * smooth((t - S.windStart) / W.windEase)

  local c = current(t)
  local w, h = V.mapArea()
  local count = 0
  if w > 0 and h > 0 then count = math.min(W.max, math.floor(w * h / W.per)) end
  -- an enlarged world shows less of it: fewer, bigger particles
  local zoom = u32(V.zoom) / 65536
  if zoom < 1 then zoom = 1 end
  local active = math.floor(c.density * count / (zoom * zoom) + 0.5)
  w32(D + OFF.AEND, PARTS + active * templates.PART_SIZE)
  w32(D + OFF.CEND, PARTS + count * templates.PART_SIZE)
  w32(D + OFF.SPEED, fix(c.speed))
  w32(D + OFF.SIZE, fix(c.size))
  local wind = c.wind * dir
  if W.storm then
    -- storm motion grows from 0 at motionStart to full at density 1
    local m = 1
    if W.motionStart > 0 then m = smooth((c.density - W.motionStart) / (1 - W.motionStart)) end
    local gust, turbulence, lift = c.gust * m, c.turbulence * m, c.lift * m
    -- gust envelope 0..1: two slow waves (9.4 s and 6.1 s), negative half cut off
    local g = math.max(0, (math.sin(t * 2 * math.pi / 9.4) + math.sin(t * 2 * math.pi / 6.1)) / 2)
    -- gusts blow in the wind's direction, easing through zero when it turns
    wind = wind + gust * math.max(-1, math.min(1, 4 * dir)) * g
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
  local m = core.allocate(20 + #bytes, true)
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

-- The battle music state, bound only for a weather with pressure states.
local function bindPressure(music)
  local battle = scan("battle")
  local state = u32(music + 33)
  if u32(battle + 2) ~= state or u32(battle + 42) ~= state + MUSIC_BATTLE
    or u32(battle + 52) ~= state + MUSIC_ENDING or u32(battle + 58) ~= state + MUSIC_LEVEL then
    fail("the battle music fields are not where expected")
  end
  A.music = state
end

local function install()
  -- find everything first; nothing is patched before all of it was found
  local render = modules["map-render"]
  local music = scan("music")
  A.gamemode = u32(music + 1)
  if W.battle or W.large then
    local ok, err = pcall(bindPressure, music)
    if not ok then log(ERROR, "Map Weather: battle pressure is off: " .. tostring(err)) end
  end

  -- memory
  D = core.allocate(templates.DATA_SIZE, true)
  PARTS = core.allocate(W.max * templates.PART_SIZE, true)
  local sine = core.allocate(256 * 4, true)
  for k = 0, 255 do w32(sine + 4 * k, fix(math.sin(2 * math.pi * k / 256))) end

  local r, g, b = math.floor(W.color[1]), math.floor(W.color[2]), math.floor(W.color[3])
  w32(D + OFF.C565, spread565(r, g, b))
  w32(D + OFF.C555, spread555(r, g, b))
  w32(D + OFF.NLAYERS, #W.layers)
  w32(D + OFF.RNG, 0x9E3779B9)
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
  local corePixel = core.allocate(21, true)
  w32(corePixel, 1)
  w32(corePixel + 4, 1)
  w32(corePixel + 8, 32)
  core.writeBytes(corePixel + 20, { 32 })
  local values = {
    GAMEMODE = A.gamemode, TIMEGET = V.timeGetTime, RESX = V.resX, RESY = V.resY,
    HUDFLAG = V.menuBar, SURFPTR = V.surface, CAMX = V.camX, CAMY = V.camY,
    COLORMODE = V.colorMode, PITCH = V.pitch, SCALE = V.scale, ZOOM = V.zoom, SMOOTH = V.smooth,
    SURF_W = SURF_W, SURF_ROWS = SURF_ROWS,
    PARTS = PARTS, PARTS_DW = W.max * templates.PART_SIZE // 4, SINE = sine, PAD = pad,
    LAYER_SIZE = templates.LAYER_SIZE, MASK_MAX = templates.MASK_MAX, LIFE = templates.LIFE,
    CORE = corePixel, STORM = W.storm and 1 or 0,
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
