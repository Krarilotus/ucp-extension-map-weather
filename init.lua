-- Map Weather
--
-- Draws falling particles on the map picture and moves them through weather states that a
-- plugin supplies with setWeather (format: README.md). Without a plugin weather the module
-- patches nothing.
--
--   * The particles are drawn in renderDisplayElements, after its timeGetTime call and before
--     its first display element. The map picture is final there (Smooth Zoom calls the function
--     after enlarging the picture), and the display elements (chat, screen texts), menus and
--     HUD are drawn after it. Particles keep their size at every zoom and never take input.
--   * The particles move in real time: they keep falling while the game is paused and do not
--     follow the game speed. The weather state steps in lua every 100 ms.
--   * Pressure is the game's own battle music state: battle music on (the state that switches
--     the music to the battle tune) and its "large army" level.
--   * The map editor gets no weather.

local templates = require("templates")

local M = {}

local AOB = {
  -- renderDisplayElements: push ecx / push esi / call [timeGetTime] / mov esi,[elements] /
  -- xor ecx,ecx / cmp esi,ecx / mov [esp+4],eax / je end
  rde = "51 56 FF 15 ? ? ? ? 8B 35 ? ? ? ? 33 C9 3B F1 89 44 24 04 0F 84",
  -- renderMap: the map surface, the camera and the surface row size
  picture = "8B 0D ? ? ? ? 8B 93 80 00 00 00 89 4B 74 03 15 ? ? ? ? 8B 8B 84 00 00 00 03 D2 01 53 74 "
    .. "03 0D ? ? ? ? 8B 43 74 69 C9 ? ? ? ?",
  -- the camera and the screen size
  res = "83 EC 20 A1 ? ? ? ? 8B 15 ? ? ? ? 89 04 24 03 C2 56 8B F1 8B 0D ? ? ? ? 89 44 24 0C A1 ? ? ? ?",
  -- head of handleBattleEndMusicTransition: the game mode and the music state
  music = "A1 ? ? ? ? 56 57 BF 01 00 00 00 3B C7 8B F1 0F 84 ? ? ? ? 83 F8 06 0F 84 ? ? ? ? 83 3D ? ? ? ? 05",
  -- head of the function that starts the battle music: the music fields it sets
  battle = "83 3D ? ? ? ? 05 57 8B F9 0F 84 ? ? ? ? 53 56 8B 74 24 10 33 DB C7 05 ? ? ? ? 02 00 00 00 "
    .. "89 1D ? ? ? ? C7 05 ? ? ? ? 05 00 00 00 89 1D ? ? ? ? 89 35 ? ? ? ?",
}

local OFF = templates.OFF
local MAX_PARTICLES = 8192
local MAX_STATES = 16
-- music state: +0x00 = 5 while battle music plays, +0x10 = 1 for a large army, +0x18 = 1 once
-- the battle music ends
local MUSIC_BATTLE, MUSIC_LEVEL, MUSIC_ENDING = 0x00, 0x10, 0x18
local GAMEMODE_EDITOR = 1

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

local function s32(address)
  local v = u32(address)
  if v >= 0x80000000 then v = v - 0x100000000 end
  return v
end

local function w32(address, value) core.writeInteger(address, math.floor(value) & 0xFFFFFFFF) end

local function fix(v) return math.floor(v * 65536 + 0.5) end

-- core.allocateAssembly writes every value as a constant line in front of the script; only the
-- values a script uses go in, and none may be negative.
local function assemble(script, values, what)
  local used = {}
  for name, value in pairs(values) do
    if script:find("%f[%w_]" .. name .. "%f[^%w_]") then
      if type(value) ~= "number" or value < 0 or value > 0xFFFFFFFF or value ~= math.floor(value) then
        fail(string.format("%s: value %s = %s cannot go into the assembly", what, name, tostring(value)))
      end
      used[name] = value
    end
  end
  return core.allocateAssembly(script, used)
end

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
  known({ particles = true, states = true, start = true, pressure = true, windChange = true, windEase = true })(spec, "weather")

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
      out.layers[#out.layers + 1] = {
        share = num(l, "share", 0, 1000, 1, path .. ".share"),
        size = num(l, "size", 0.5, templates.MAX_SIZE, 1, path .. ".size"),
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
    dwell = true, fade = true, fadeOut = true, cooldown = true, next = true })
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

  if #out.layers == 0 then warn("particles.layers has no layer") end
  if #out.states == 0 then warn("states has no state") end
  return out, typeErrors, warnings
end

---------------------------------------------------------------------------------------
-- state
---------------------------------------------------------------------------------------

local W                 -- the weather (readSpec)
local A = {}            -- game addresses
local D                 -- data block
local PARTS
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
  return { density = st.density, speed = st.speed, size = st.size, wind = st.wind }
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
  S.from = { density = 0, speed = W.start.speed, size = W.start.size, wind = 0 }
  S.to = S.from
  S.fadeStart, S.fadeTime = t, 0
  S.pressure, S.pressureEnd = nil, nil
  S.windFrom, S.windTo, S.windStart, S.windNext = 0, 0, t, t
  enterCalm(W.start, t)
  show(W.start, t)
  w32(D + OFF.RESET, 1)
end

local function pressureState()
  if u32(A.music + MUSIC_BATTLE) ~= 5 or u32(A.music + MUSIC_ENDING) ~= 0 then return nil end
  if u32(A.music + MUSIC_LEVEL) == 1 then return W.large end
  return W.battle
end

local function mapArea()
  local w, h = s32(A.resx), s32(A.resy)
  if s32(A.hudflag) ~= 2 then h = h - 128 end
  return w, h
end

local function step()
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
  local w, h = mapArea()
  local count = 0
  if w > 0 and h > 0 then count = math.min(W.max, math.floor(w * h / W.per)) end
  local active = math.floor(c.density * count + 0.5)
  w32(D + OFF.AEND, PARTS + active * templates.PART_SIZE)
  w32(D + OFF.CEND, PARTS + count * templates.PART_SIZE)
  w32(D + OFF.SPEED, fix(c.speed))
  w32(D + OFF.SIZE, fix(c.size))
  -- px per 1/60 s to px per ms
  w32(D + OFF.WIND, fix(c.wind * dir * 0.06))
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

-- A soft ellipse, d pixels wide and d * stretch high: 4 x 4 samples per pixel, full inside
-- (1 - soft) of the radius, fading to nothing at the edge. Alpha 0..32.
local function makeMask(d, layer)
  local w = d
  local h = math.max(1, math.floor(d * layer.stretch + 0.5))
  local rx, ry = w / 2, h / 2
  local bytes = {}
  for y = 0, h - 1 do
    for x = 0, w - 1 do
      local sum = 0
      for sy = 0, 3 do
        for sx = 0, 3 do
          local dx = (x + (sx + 0.5) / 4 - rx) / rx
          local dy = (y + (sy + 0.5) / 4 - ry) / ry
          local r = math.sqrt(dx * dx + dy * dy)
          local v
          if layer.soft <= 0 then
            v = (r <= 1) and 1 or 0
          else
            v = math.max(0, math.min(1, (1 - r) / layer.soft))
          end
          sum = sum + v
        end
      end
      bytes[#bytes + 1] = math.floor(32 * layer.alpha * sum / 16 + 0.5)
    end
  end
  local m = core.allocate(8 + #bytes, true)
  w32(m, w)
  w32(m + 4, h)
  core.writeBytes(m + 8, bytes)
  return m
end

local function install()
  -- find everything first; nothing is patched before all of it was found
  local rde = scan("rde")
  local picture = scan("picture")
  local res = scan("res")
  local music = scan("music")
  local battle = scan("battle")

  A.camx = u32(res + 4)
  A.resx = u32(res + 10)
  A.camy = u32(res + 24)
  A.resy = u32(res + 33)
  A.surfptr = u32(picture + 2)
  A.pitch = u32(picture + 43)
  A.hudflag = A.resx + 0x98           -- window struct +0xD0 (2 = no menu bar), resX is +0x38
  A.colormode = A.resx + 0x1C         -- window struct +0x54 (0x565 or 0x555)
  A.gamemode = u32(music + 1)
  A.music = u32(music + 33)

  -- the pieces have to agree with each other
  if A.camy ~= A.camx + 4 or A.resy ~= A.resx + 4 then fail("the camera or screen size is not where expected") end
  if A.surfptr ~= A.resx + 0xA0 then fail("the window struct does not line up") end
  if A.pitch ~= 0x1FB0 then fail("the map surface has an unknown row size") end
  if u32(battle + 2) ~= A.music or u32(battle + 42) ~= A.music + MUSIC_BATTLE
    or u32(battle + 52) ~= A.music + MUSIC_ENDING or u32(battle + 58) ~= A.music + MUSIC_LEVEL then
    fail("the battle music fields are not where expected")
  end
  local rdeBack = rde + 0x1C
  local rdeEmpty = (rdeBack + s32(rde + 0x18)) & 0xFFFFFFFF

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
    w32(L + 24, fix(l.size))
    for d = 1, templates.MAX_SIZE do w32(L + 28 + 4 * (d - 1), makeMask(d, l)) end
  end

  local pad = core.allocateCode({ 0x90, 0x90, 0x90, 0x90, 0x90, 0xC3 })
  local values = {
    GAMEMODE = A.gamemode, RESX = A.resx, RESY = A.resy, HUDFLAG = A.hudflag,
    SURFPTR = A.surfptr, CAMX = A.camx, CAMY = A.camy, COLORMODE = A.colormode, PITCH = A.pitch,
    PARTS = PARTS, PARTS_DW = W.max * templates.PART_SIZE // 4, SINE = sine, PAD = pad,
    LAYER_SIZE = templates.LAYER_SIZE, MAX_SIZE = templates.MAX_SIZE,
    RDE_BACK = rdeBack, RDE_EMPTY = rdeEmpty,
  }
  for name, o in pairs(OFF) do values["D_" .. name] = D + o end
  values.DRAW = assemble(templates.draw, values, "draw")
  local hook = assemble(templates.hook, values, "hook")

  core.detourCode(function(registers)
    safeStep()
    return registers
  end, pad, 5)

  -- patch: jmp hook over `mov [esp+4], eax / je end` (10 bytes)
  local site = rde + 0x12
  local rel = (hook - (site + 5)) & 0xFFFFFFFF
  core.writeCode(site, { 0xE9, rel & 0xFF, (rel >> 8) & 0xFF, (rel >> 16) & 0xFF, (rel >> 24) & 0xFF,
    0x90, 0x90, 0x90, 0x90, 0x90 })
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
