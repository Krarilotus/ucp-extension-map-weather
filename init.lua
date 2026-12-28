-- Map Weather
--
-- Draws falling particles on the map picture and moves them through weather states that a
-- plugin supplies with setWeather (format: README.md). Without a plugin weather the module
-- patches nothing.
--
--   * The particles are a Map Render layer (`draw = "map"`): drawn on the map picture after the
--     map, below the overlays drawn after it, the screen texts and chat, the menus and the HUD.
--     When a zoom module enlarges the picture, they are enlarged with the world (fewer, bigger
--     particles); when it shrinks the picture, they keep their screen size. With `draw =
--     "screen"` they are a Map Render screen layer instead: drawn on the screen after a zoom
--     module resampled the picture, and a zoom change flies them away from or toward its point.
--     Sheets, lightning, lens drops, smoke and heat are always a screen layer. Only the map
--     editor's test panel and a match's night button take input.
--   * The particles move at (game speed / 50) ^ 0.43 times real time, 0.3 to 3: normal at 50,
--     half at 10, double at 250. The weather state steps in lua every 100 ms; its dwell, fade
--     and linger times are real time (`timing = "real"`) or weather time (`timing = "game"`: real
--     time x the square root of the game speed / 50, 0.4 to 2.5). While the game is paused the
--     particles keep falling at the last speed and the weather goes on (`pause = "run"`), or the
--     whole weather waits (`pause = "wait"`).
--     A gap of more than 5 s between steps (the game window was away) does not count, so the
--     weather and the particles go on as they were. A new game or a loaded save starts it again.
--   * The particles stay with the map when the view scrolls. Density and wind vary slightly with
--     the view's place on the map (`variation`).
--   * Gusts and the speeds of the eddy field drift slowly between random values of the module's
--     own random numbers, so the motion does not repeat. Without storm motion in the weather, the
--     particle code is assembled without it.
--   * Pressure is the number of enemy lords attacking the local player, from the moment their
--     army sets out (AI attack phase 3) until it turns back (phase 7 and later). It tilts the
--     drift between states towards stronger ones; it never forces a state. Signals (attacks,
--     battle music, fires) can raise or lower single states' likelihood (`pressure.states`).
--   * Sheets are textures from the plugin that tile the map (fog, clouds, dust): each state sets
--     their strength, the wind and their drift move them, a depth makes them slide over the
--     ground as the view scrolls, and a zoom range can fade them in or out. Lightning flashes the
--     map toward a colour at random times a state sets. Both are a Map Render screen layer: drawn
--     over the particles after a zoom module resampled the picture, so they cost one screen at
--     every zoom.
--   * The map editor gets no weather, unless its test panel (editor.lua, top right) plays it.

local templates = require("templates")

local M = {}

local AOB = {
  -- a loop over the units: the units' state (UnitsState, +6; +0 the slots in use, the units from
  -- +0x614, 0x490 bytes each)
  units = "90 04 00 00 3B 15 ? ? ? ? 7C B9",
  -- a loop to the last unit slot: how many units there can be (+2; 2500, 10000 in Extreme)
  unitMax = "81 FF ? ? ? ? 7C DF 3B 3B 7C 05 8D 47 01 89",
  -- the game's TGX picture routine (its start, +0x27 the zoomed-out view's flag; patched at +0x1A,
  -- past what Map PNG looks for), and a read of the buildings' type (+3: the array + 0xD2)
  blit = "55 8B EC 83 EC 28 53 56 57 89 4D E0 C7 45 F8 ? ? ? ? C7 45 EC ? ? ? ? 83 7D 14 00 7F 05 E9 ? ? ? ? 83 3D ? ? ? ? 00",
  bldArray = "0F BF 89 ? ? ? ? 83 F9 3D 74 08 83 C1 B6",
  -- renderMap: the flattened view when both flags are set (+2, +10)
  -- the tiles' live heights, walls on them included (+9; +2 the base heights, renderMap's)
  -- the building on each tile (+4, a word a tile)
  bidmap = "0F BF 0C 75 ? ? ? ? 39 4C 24 3C 74 6B",
  -- renderMap's call of the picture routine for a tile's piece (its return address: +5)
  tilecall = "E8 ? ? ? ? 8B 44 24 48 85 C0 74",
  -- renderMap's calls of renderGmOverlayBuilding (+0xE) and renderGmOverlayBuilding2 (+0x18), and
  -- another one of the second (+0x23)
  entityPicture = "8B 54 24 14 85 D2 7D 1B 83 CB FF 2B DA 53 50 51 57 55 56 51 B9 ? ? ? ? E8",
  -- renderUnits: a unit's picture (its number at [esp+0x18], ebp, edi its place, [esp+0x10] and
  -- [esp+0x14] its size), its start and past it
  unitPre = "8B 4C 24 18 85 C9 0F 84",
  unitLoop = "83 7C 24 14 00 0F 8E ? ? ? ? 8D 49 00 8B 74 24 14 69 F6 90 04 00 00",
  unitPost = "83 7C 24 18 00 0F 8E ? ? ? ? 66 83 BE ? ? ? ? 00",
  overlayCalls = "A8 08 8B 44 24 10 50 51 52 8B CB 56 74 0A E8 ? ? ? ? E9 ? ? ? ? E8",
  overlayCall2 = "24 0C 3C 04 75 22 8B 15 ? ? ? ? A1 ? ? ? ? 51 8B 0D ? ? ? ? 03 D0 52 8B 54 24 28 51 52 8B CB E8",
  -- renderMap's calls for a tile's top (+0; +10 its row, +16 its lift, +22 its column, +28 the rows
  -- added) and for its sides (+0x40, +0xD3, +0xE7, +0xEE; +25 which columns); the sides' rows (+22)
  walltop = "85 F6 74 2E A1 ? ? ? ? 2B 05 ? ? ? ? 8B 0D ? ? ? ? 03 05",
  wallside = "0F BF 34 6D ? ? ? ? A1 ? ? ? ? 8B D6 83 E2 03 A9 00 01 00 00 89 15",
  wallrows = "0F B6 85 ? ? ? ? 0F B6 8D ? ? ? ? 8B 14 8D ? ? ? ? A3",
  -- renderMap draws a tree or bush: the first picture of each .gm1 (+0x18), the call (+0xA4)
  treecall = "69 F6 9C 00 00 00 0F BF 86 ? ? ? ? 85 C0 ? ? ? ? ? ? 8B 0C 85 ? ? ? ?",
  liveh = "8A 8B ? ? ? ? 0F B6 83 ? ? ? ? 0F B6 D1",
  flat = "39 3D ? ? ? ? 74 10 39 3D ? ? ? ? 74 08 C7 44 24 24 01 00 00 00",
  -- the entity slot search: the most entities (+12: 3000, 6000 in Extreme)
  entityMax = "53 55 8B D9 56 8B 73 08 33 ED 81 FE ? ? ? ? 7D 2F 8B C6 69 C0 E8 00 00 00 8D 44 18 3C "
    .. "8B FF 66 39 28 74 1C 81 FE ? ? ? ? 0F 8D BF 00 00 00",
  -- handleMenuElementsCallbacks: the mouse (MouseState, +0x1A after B9; +0x10, +0x14 its x, y,
  -- +0x34 a left click this frame)
  menuMouse = "8B 56 10 8B 46 4C 8B 4E 0C 52 8B 50 08 03 56 08 8B 40 04 03 46 04 51 52 50 B9 ? ? ? ? E8",
  -- head of handleBattleEndMusicTransition: the game mode (GameCore +0x68) and the music state (+33)
  music = "A1 ? ? ? ? 56 57 BF 01 00 00 00 3B C7 8B F1 0F 84 ? ? ? ? 83 F8 06 0F 84 ? ? ? ? 83 3D ? ? ? ? 05",
  -- head of the function that starts the battle music: the music fields it sets
  battle = "83 3D ? ? ? ? 05 57 8B F9 0F 84 ? ? ? ? 53 56 8B 74 24 10 33 DB C7 05 ? ? ? ? 02 00 00 00 "
    .. "89 1D ? ? ? ? C7 05 ? ? ? ? 05 00 00 00 89 1D ? ? ? ? 89 35 ? ? ? ?",
  -- determineGameTicksToPerform, after the tick rate is set (with the multiplayer catch-up): ecx is
  -- the tick period in ms; the 6-byte `mov [..], edi` at +16 is hooked
  tick = "8B 15 ? ? ? ? 8B 3D ? ? ? ? 2B D1 03 FA 89 3D ? ? ? ? 79 1D 8B C1 F7 D8",
  -- the game loop's pause check: the pause flag (+2)
  -- the screen shown (+2; a match: 0xE building, 0x10 a building's or unit's panel)
  matchScreen = "83 3D ? ? ? ? 10 74 03 33 C0 C3 A1 ? ? ? ? 83 F8 04",
  -- a modal dialog check: the open dialog's id (+2, -1 for none; 5 the pause menu)
  modal = "83 3D ? ? ? ? FF 0F 85 ? ? ? ? 83 3D ? ? ? ? 00 C7 05 ? ? ? ? 00 00 00 00 0F 85 ? ? ? ? "
    .. "A1 ? ? ? ? 3B 05 ? ? ? ? 0F 85 ? ? ? ?",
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
  -- drawMinimap, the end of the map picture's copy: the surface's bytes per row (+8, its address 4
  -- before) and, after it, the test of Alt + R (+44, 7 bytes, hooked; its flag at +46)
  minimap = "81 C6 90 01 00 00 03 3D ? ? ? ? 4A 75 ? 83 7D 2C 00 74 17 A1 ? ? ? ? 3D A0 00 00 00 74 ? "
    .. "3D C8 00 00 00 75 ? 83 6D 08 02 80 3D ? ? ? ? 00 0F 85",
  -- renderMinimapTileColors: the tiles' logic layer (+3)
  layers = "8B 14 8D ? ? ? ? F6 C2 30 0F BE 99 ? ? ? ? 0F BF 04 4D ? ? ? ? 0F B6 B1 ? ? ? ? "
    .. "0F B6 89 ? ? ? ? 74",
  -- renderMap: a tile is drawn lifted by table[its height]: the heights (+10) and the table (+17)
  lift = "83 7C 24 24 00 75 ? 0F B6 95 ? ? ? ? 8B 04 95 ? ? ? ? A3 ? ? ? ? EB",
  -- recountActiveFires: the fire counter (+11), the entities' +0x10 (+0 highest entity + 1,
  -- +0x14 the entities, 0xE8 bytes each, from entity 0)
  fires = "55 57 8B E9 BF 01 00 00 00 C7 05 ? ? ? ? 00 00 00 00 39 7D 04 7E ? 53 8D 85 24 01 00 00 "
    .. "8D 57 08 56 0F B7 08 66 85 C9 74 ? 66 83 F9 02 75 ? 66 39 50 02 75 ? 0F B7 48 04 8B 70 24",
  -- UpdateTunneler: the building standing on each tile, a word per tile (movzx ecx, word
  -- [eax*2 + buildingIdTileMap] at +0x8E3, its address at +0x8E7)
  buildings = "51 8B 0D ? ? ? ? 8B C1 69 C0 90 04 00 00 53 55 0F BF A8 ? ? ? ? 56 57 8B FD 69 FF F4 39 "
    .. "00 00 BA 01 00 00 00 01 97 ? ? ? ? 01 97 ? ? ? ? 33 DB",
  -- the game's sound manager: its object (+3)
  soundManager = "6A 01 B9 ? ? ? ? E8 ? ? ? ? 85 C0 0F 85 ? ? ? ? 8B 4C 24 04 56 8D 34 C9",
  -- its sample volume: the effects volume field (+0x30, 0..100) and the Miles imports
  -- AIL_set_sample_volume (+0x5A) and AIL_set_sample_loop_count (+0x8B)
  soundVolume = "56 8B F1 83 7E 08 00 0F 84 ? ? ? ? 57 8B 7C 24 0C 83 BC BE ? ? ? ? 00 7C ? 8B 8C BE "
    .. "? ? ? ? 8B 44 24 10 89 84 8E ? ? ? ? 8B 8E ? ? ? ? 0F AF C8 B8 1F 85 EB 51 F7 E9 8B 8C BE ? ? ? ? "
    .. "C1 FA 05 8B C2 C1 E8 1F 03 C2 8B 94 8E ? ? ? ? 50 52 FF 15 ? ? ? ? 8B 44 24 14 8B 8C BE ? ? ? ? "
    .. "8B 94 8E ? ? ? ? 50 52 FF 15 ? ? ? ? 8B 84 BE ? ? ? ? 8B 8C 86 ? ? ? ? 6A 01 51 FF 15",
  -- its sample start: AIL_set_named_sample_file (+0x3F) and AIL_start_sample (+0x59)
  soundFile = "56 8B F1 83 7E 08 00 74 ? 83 3E 00 74 ? 57 8B 7C 24 0C 8B 84 BE ? ? ? ? 85 C0 7C ? 8B 8C BE "
    .. "? ? ? ? 8B 94 BE ? ? ? ? 8B 84 86 ? ? ? ? 6A 00 51 52 68 ? ? ? ? 50 FF 15 ? ? ? ? 8B 8C BE ? ? ? ? "
    .. "8B 94 8E ? ? ? ? 5F 5E 89 54 24 04 FF 25",
  -- its sample status: AIL_sample_status (+0x29)
  soundStatus = "56 8B F1 83 7E 08 00 75 06 33 C0 5E C2 04 00 57 8B 7C 24 0C 8B 84 BE ? ? ? ? 85 C0 7C ? "
    .. "8B 84 86 ? ? ? ? 50 FF 15",
  -- its start-up: AIL_allocate_sample_handle (+0x0F); the digital driver is the manager's +4
  soundAlloc = "8B 03 50 B9 ? ? ? ? E8 ? ? ? ? 8B 2D ? ? ? ? 89 7E 20 89 7E 24 89 7E 28 89 7E 2C 89 7E 30 "
    .. "8D BE ? ? ? ? C7 44 24 10 20 00 00 00 8B 0B 51 FF D5",
  -- the start-up keeps the driver at the manager's +4 (lea ebx, [esi+4])
  soundDriver = "33 FF 57 8D 5E 04 BD 01 00 00 00 53",
  -- focusOnTile: the map's orientation (+1; 0, 2, 4 or 6)
  orientation = "A1 ? ? ? ? 85 C0 53 55 56 57 8B E9 BF 08 00 00 00 74 22 83 F8 06 75 07 BF 18 3A 01 00 "
    .. "EB 16 83 F8 04 75 07 BF 28 74 02 00",
  -- updateWind: every 32 wind steps the next of 40 strengths (0 still, 1 sway, 2 strong) from a
  -- table (+0x43) that trees and flags take their sway from
  -- renderGM(gm, picture, x, y): flags are animation pictures it hands on (+0x5C its type test)
  renderGM = "8B 54 24 08 56 8B 74 24 08 8B 04 B5 ? ? ? ? 69 F6 58 14 00 00",
  wind = "83 81 ? ? ? ? 01 8B 81 ? ? ? ? 83 F8 02 7C ? 57 33 FF 83 81 ? ? ? ? FF 89 B9 ? ? ? ? "
    .. "89 B9 ? ? ? ? 89 B9 ? ? ? ? 79 ? 8B 91 ? ? ? ? C7 81 ? ? ? ? 20 00 00 00 8B 04 95",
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
-- music state: +0x00 = 5 while battle music plays, +0x10 = 1 for a large army, +0x18 = 1 once
-- the battle music ends
local MUSIC_BATTLE, MUSIC_LEVEL, MUSIC_ENDING = 0x00, 0x10, 0x18
-- the signals `pressure.states` can name, in the order they are read
local SIGNALS = { "attacks", "battle", "fires" }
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

  -- one of `names`; the first is the default
  local function choice(t, key, names, path)
    local v = t[key]
    if v == nil then return names[1] end
    if type(v) ~= "string" then typeError(path, "a string") return names[1] end
    for _, n in ipairs(names) do
      if v == n then return v end
    end
    warn(string.format('%s = "%s" is not one of "%s"; "%s"', path, v, table.concat(names, '", "'), names[1]))
    return names[1]
  end

  local out = { layers = {}, states = {}, byName = {} }
  if type(spec) ~= "table" then
    typeError("weather", "a table")
    return nil, typeErrors, warnings
  end
  known({ particles = true, states = true, start = true, pressure = true, windChange = true, windEase = true,
    motionStart = true, variation = true, sheets = true, lightning = true, lens = true,
    sounds = true, smoke = true, heat = true, draw = true, blend = true, timing = true, pause = true,
    windTurn = true, newGame = true, flags = true, night = true })(spec, "weather")
  out.draw = choice(spec, "draw", { "map", "screen" }, "draw")
  out.blend = choice(spec, "blend", { "plain", "dither" }, "blend")
  out.timing = choice(spec, "timing", { "real", "game" }, "timing")
  out.pause = choice(spec, "pause", { "run", "wait" }, "pause")
  out.windTurn = choice(spec, "windTurn", { "flip", "round" }, "windTurn")
  out.newGame = choice(spec, "newGame", { "fade", "fresh" }, "newGame")
  out.flags = choice(spec, "flags", { "game", "wind" }, "flags")

  local function color3(t, path)
    t = t or {}
    return { num(t, 1, 0, 255, 255, path .. "[1]"), num(t, 2, 0, 255, 255, path .. "[2]"),
      num(t, 3, 0, 255, 255, path .. "[3]") }
  end

  out.sheets, out.sheetByName = {}, {}
  local knownSheet = known({ name = true, image = true, color = true, alpha = true, texel = true,
    depth = true, wind = true, drift = true, zoom = true, terrain = true, dark = true, cover = true,
    blend = true })
  local knownTerrain = known({ wet = true, near = true, high = true, dunes = true })
  for i, s in ipairs(tab(spec, "sheets", "sheets", true) or {}) do
    local path = "sheets[" .. i .. "]"
    if i > templates.MAX_SHEETS then
      warn(path .. ": at most " .. templates.MAX_SHEETS .. " sheets")
      break
    end
    if type(s) ~= "table" then
      typeError(path, "a table")
    elseif type(s.name) ~= "string" then
      typeError(path .. ".name", "a string")
    elseif type(s.image) ~= "string" then
      typeError(path .. ".image", "a file path")
    elseif out.sheetByName[s.name] then
      warn(path .. ": the name " .. s.name .. " is used twice")
    else
      knownSheet(s, path)
      local drift = tab(s, "drift", path .. ".drift", true) or {}
      local sh = {
        name = s.name, image = s.image, index = #out.sheets + 1,
        color = color3(tab(s, "color", path .. ".color", true), path .. ".color"),
        alpha = num(s, "alpha", 0, 1, 0.3, path .. ".alpha"),
        texel = num(s, "texel", 1, 32, 4, path .. ".texel"),
        depth = num(s, "depth", 0, 4, 1, path .. ".depth"),
        wind = num(s, "wind", 0, 4, 1, path .. ".wind"),
        driftX = num(drift, 1, -20, 20, 0, path .. ".drift[1]"),
        driftY = num(drift, 2, -20, 20, 0, path .. ".drift[2]"),
      }
      sh.cover = num(s, "cover", 0, 4, 0, path .. ".cover")
      if s.blend ~= nil and s.blend ~= "mix" and s.blend ~= "brighten" then
        warn(path .. ".blend: \"mix\" or \"brighten\"; mixed")
      end
      sh.brighten = s.blend == "brighten"
      if s.dark ~= nil then sh.dark = color3(tab(s, "dark", path .. ".dark", true), path .. ".dark") end
      local z = tab(s, "zoom", path .. ".zoom", true)
      if z then
        sh.zoomFull = num(z, 1, 0.1, 8, 0.5, path .. ".zoom[1]")
        sh.zoomNone = num(z, 2, 0.1, 8, 1, path .. ".zoom[2]")
        if math.abs(sh.zoomFull - sh.zoomNone) < 0.05 then
          warn(path .. ".zoom: its two zooms must be at least 0.05 apart")
          sh.zoomNone = sh.zoomFull + 0.05
        end
      end
      local tr = tab(s, "terrain", path .. ".terrain", true)
      if tr then
        knownTerrain(tr, path .. ".terrain")
        sh.terrain = {
          wet = num(tr, "wet", 0, 4, 1, path .. ".terrain.wet"),
          dunes = num(tr, "dunes", 0, 8, 1, path .. ".terrain.dunes"),
          near = num(tr, "near", 0, 16, 3, path .. ".terrain.near"),
        }
        sh.terrain.highLo, sh.terrain.highHi = range(tr, "high", 0, 255, 255, path .. ".terrain.high")
        if sh.terrain.highHi - sh.terrain.highLo < 1 then sh.terrain.highHi = sh.terrain.highLo + 1 end
        out.terrain = true
      end
      out.sheets[#out.sheets + 1] = sh
      out.sheetByName[sh.name] = sh
    end
  end
  -- sounds: looped WAV files, `far` share of their volume zoomed out, `near` zoomed in
  out.sounds, out.soundByName = {}, {}
  local knownSound = known({ name = true, file = true, volume = true, zoom = true, far = true, near = true,
    time = true, terrain = true })
  for i, so in ipairs(tab(spec, "sounds", "sounds", true) or {}) do
    local path = "sounds[" .. i .. "]"
    if i > 8 then
      warn(path .. ": at most 8 sounds")
      break
    end
    if type(so) ~= "table" then
      typeError(path, "a table")
    elseif type(so.name) ~= "string" then
      typeError(path .. ".name", "a string")
    elseif type(so.file) ~= "string" and (type(so.file) ~= "table" or #so.file == 0) then
      typeError(path .. ".file", "a path or a list of paths")
    elseif out.soundByName[so.name] then
      warn(path .. ": the name " .. so.name .. " is used twice")
    else
      knownSound(so, path)
      local files = type(so.file) == "table" and so.file or { so.file }
      for k, f in ipairs(files) do
        if type(f) ~= "string" then typeError(path .. ".file[" .. k .. "]", "a path") end
      end
      local o = { name = so.name, files = files, index = #out.sounds + 1,
        volume = num(so, "volume", 0, 1, 0.6, path .. ".volume"),
        far = num(so, "far", 0, 1, 0.3, path .. ".far"),
        near = num(so, "near", 0, 1, 1, path .. ".near"),
        time = choice(so, "time", { "any", "day", "night" }, path .. ".time"),
        terrain = choice(so, "terrain", { "any", "marsh" }, path .. ".terrain") }
      o.zoomLo, o.zoomHi = range(so, "zoom", 0.1, 8, 1, path .. ".zoom")
      out.sounds[#out.sounds + 1] = o
      out.soundByName[o.name] = o
    end
  end
  -- night (the experimental setting): the dark and the light tint (multipliers per channel, 0..2)
  -- and the lights' radii (world pixels) and strengths (0..1)
  local night = tab(spec, "night", "night", true) or {}
  known({ dark = true, light = true, torch = true, slave = true, engine = true, burning = true, fire = true, brazier = true, arrow = true,
    desaturate = true, rim = true, models = true, sprites = true })(night, "night")
  local function tint(t, path, def)
    if t == nil then return def end
    if type(t) ~= "table" then typeError(path, "a list of 3 numbers") return def end
    local o = {}
    for k = 1, 3 do o[k] = num(t, k, 0, 2, def[k], path .. "[" .. k .. "]") end
    return o
  end
  local function light(t, path, r, a)
    if t == nil then return { radius = r, strength = a } end
    if type(t) ~= "table" then typeError(path, "a table") return { radius = r, strength = a } end
    known({ radius = true, strength = true })(t, path)
    return { radius = num(t, "radius", 8, 400, r, path .. ".radius"),
      strength = num(t, "strength", 0, 1, a, path .. ".strength") }
  end
  out.night = {
    dark = tint(night.dark, "night.dark", { 0.45, 0.5, 0.66 }),
    light = tint(night.light, "night.light", { 1.2, 0.86, 0.5 }),
    torch = light(night.torch, "night.torch", 96, 0.62),
    slave = light(night.slave, "night.slave", 130, 0.78),
    engine = light(night.engine, "night.engine", 120, 0.66),
    burning = light(night.burning, "night.burning", 190, 1),
    fire = light(night.fire, "night.fire", 210, 0.95),
    brazier = light(night.brazier, "night.brazier", 150, 0.6),
    arrow = light(night.arrow, "night.arrow", 42, 0.9),
    desaturate = num(night, "desaturate", 0, 1, 0.55, "night.desaturate"),
    rim = num(night, "rim", 0, 1, 0.45, "night.rim"),
    models = {}, sprites = {},
  }
  -- files of buildings lit from a height map (see "Buildings with a height map" in the README)
  for k, f in ipairs(type(night.models) == "table" and night.models or { night.models }) do
    if type(f) == "string" then out.night.models[#out.night.models + 1] = f
    else typeError("night.models[" .. k .. "]", "a path") end
  end
  for k, f in ipairs(type(night.sprites) == "table" and night.sprites or { night.sprites }) do
    if type(f) == "string" then out.night.sprites[#out.night.sprites + 1] = f
    else typeError("night.sprites[" .. k .. "]", "a path") end
  end
  local smoke = tab(spec, "smoke", "smoke", true)
  if smoke then
    known({ color = true, alpha = true, rate = true, height = true, max = true,
      sprite = true })(smoke, "smoke")
    if smoke.sprite ~= nil and type(smoke.sprite) ~= "string" then
      typeError("smoke.sprite", "a path")
    end
    out.smoke = {
      color = color3(tab(smoke, "color", "smoke.color", true), "smoke.color"),
      sprite = type(smoke.sprite) == "string" and smoke.sprite or nil,
      alpha = num(smoke, "alpha", 0, 1, 0.4, "smoke.alpha"),
      rate = num(smoke, "rate", 0.1, 10, 1, "smoke.rate"),
      height = num(smoke, "height", 0.2, 5, 1, "smoke.height"),
      max = math.floor(num(smoke, "max", 8, templates.SMOKE_MAX, 256, "smoke.max")),
    }
  end
  local lens = tab(spec, "lens", "lens", true)
  if lens then
    known({ size = true, max = true, rate = true, slide = true, speed = true, life = true,
      alpha = true, fine = true })(lens, "lens")
    local L = {
      max = math.floor(num(lens, "max", 1, templates.MAX_DROPS, 32, "lens.max")),
      rate = num(lens, "rate", 0, 60, 3, "lens.rate"),
      slide = num(lens, "slide", 0, 1, 0.5, "lens.slide"),
      alpha = num(lens, "alpha", 0, 1, 1, "lens.alpha"),
      fine = num(lens, "fine", 0, 200, 0, "lens.fine"),
    }
    L.sizeLo, L.sizeHi = range(lens, "size", 1, templates.LENS_MAX, 4, "lens.size")
    L.speedLo, L.speedHi = range(lens, "speed", 5, 400, 60, "lens.speed")
    L.lifeLo, L.lifeHi = range(lens, "life", 0.2, 60, 4, "lens.life")
    out.lens = L
  end
  local heat = tab(spec, "heat", "heat", true)
  if heat then
    known({ amount = true, size = true, speed = true, fire = true })(heat, "heat")
    out.heat = {
      amount = math.floor(num(heat, "amount", 1, 4, 2, "heat.amount") + 0.5),
      size = num(heat, "size", 8, 128, 24, "heat.size"),
      speed = num(heat, "speed", 0.1, 4, 1, "heat.speed"),
      fire = num(heat, "fire", 0, 1, 1, "heat.fire"),
    }
  end
  local light = tab(spec, "lightning", "lightning", true) or {}
  known({ color = true, alpha = true, thunder = true })(light, "lightning")
  out.lightning = {
    color = color3(tab(light, "color", "lightning.color", true), "lightning.color"),
    alpha = num(light, "alpha", 0, 1, 0.35, "lightning.alpha"),
  }
  local th = tab(light, "thunder", "lightning.thunder", true)
  if th then
    known({ file = true, volume = true, delay = true })(th, "lightning.thunder")
    local files = type(th.file) == "table" and th.file or { th.file }
    if #files == 0 then typeError("lightning.thunder.file", "a path or a list of paths") end
    for k, f in ipairs(files) do
      if type(f) ~= "string" then typeError("lightning.thunder.file[" .. k .. "]", "a path") end
    end
    local o = { name = "thunder", files = files,
      volume = num(th, "volume", 0, 1, 0.9, "lightning.thunder.volume") }
    o.delayLo, o.delayHi = range(th, "delay", 0, 20, 1, "lightning.thunder.delay")
    out.thunder = o
  end

  local p = tab(spec, "particles", "particles") or {}
  known({ color = true, per = true, max = true, layers = true })(p, "particles")
  out.color = color3(tab(p, "color", "particles.color", true), "particles.color")
  out.per = num(p, "per", 50, 1000000, 1000, "particles.per")
  out.max = math.floor(num(p, "max", 1, MAX_PARTICLES, 1000, "particles.max"))
  local layers = tab(p, "layers", "particles.layers") or {}
  local knownLayer = known({ share = true, size = true, speed = true, alpha = true, sway = true,
    swayTime = true, wind = true, soft = true, stretch = true, slant = true, depth = true, steady = true, name = true,
    optIn = true, color = true })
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
      if l.name ~= nil and type(l.name) ~= "string" then typeError(path .. ".name", "a string") end
      local lo, hi = range(l, "speed", 0, 20, 1, path .. ".speed")
      local sizeLo, sizeHi = range(l, "size", 1, templates.MASK_MAX, 1, path .. ".size")
      out.layers[#out.layers + 1] = {
        share = num(l, "share", 0, 1000, 1, path .. ".share"),
        sizeLo = sizeLo, sizeHi = sizeHi,
        speedLo = lo, speedHi = hi,
        alpha = num(l, "alpha", 0, 1, 1, path .. ".alpha"),
        sway = num(l, "sway", 0, 16, 0, path .. ".sway"),
        swayTime = num(l, "swayTime", 0.5, 60, 4, path .. ".swayTime"),
        wind = num(l, "wind", 0, 8, 1, path .. ".wind"),
        soft = num(l, "soft", 0, 1, 0, path .. ".soft"),
        stretch = num(l, "stretch", 1, 16, 1, path .. ".stretch"),
        slant = num(l, "slant", 0, 2, 0, path .. ".slant"),
        depth = num(l, "depth", 0, 0.9, 0, path .. ".depth"),
        steady = l.steady == true,
        name = type(l.name) == "string" and l.name or nil,
        optIn = l.optIn == true,
        color = l.color ~= nil and color3(tab(l, "color", path .. ".color", true), path .. ".color") or nil,
      }
      if out.layers[#out.layers].slant > 0 then out.slant = true end
    end
  end

  local states = tab(spec, "states", "states") or {}
  local knownState = known({ name = true, density = true, speed = true, size = true, wind = true,
    dwell = true, fade = true, fadeOut = true, cooldown = true, next = true, gust = true,
    turbulence = true, lift = true, sheets = true, lightning = true, lens = true, layers = true,
    trees = true, sounds = true, shade = true, cover = true, heat = true, haze = true })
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
        lens = num(s, "lens", 0, 1, 0, path .. ".lens"),
        heat = num(s, "heat", 0, 1, 0, path .. ".heat"),
        haze = num(s, "haze", 0, 1, 0, path .. ".haze"),
        trees = num(s, "trees", 0, 1, 0, path .. ".trees"),
        shade = num(s, "shade", 0, 1, 0, path .. ".shade"),
        cover = num(s, "cover", 0, 1, 0, path .. ".cover"),
        cooldown = num(s, "cooldown", 0, 86400, 0, path .. ".cooldown"),
        nextRaw = tab(s, "next", path .. ".next", true) or {},
        path = path,
      }
      st.dwellLo, st.dwellHi = range(s, "dwell", 1, 86400, 60, path .. ".dwell")
      st.fadeLo, st.fadeHi = range(s, "fade", 0, 600, 10, path .. ".fade")
      if s.fadeOut ~= nil then
        st.fadeOutLo, st.fadeOutHi = range(s, "fadeOut", 0, 600, 10, path .. ".fadeOut")
      end
      -- each sheet's strength in this state (0 when not named)
      st.sheet = {}
      for k = 1, #out.sheets do st.sheet[k] = 0 end
      for name in pairs(tab(s, "sheets", path .. ".sheets", true) or {}) do
        local sh = type(name) == "string" and out.sheetByName[name] or nil
        if sh then
          st.sheet[sh.index] = num(s.sheets, name, 0, 1, 0, path .. ".sheets." .. name)
        else
          warn(path .. ".sheets." .. tostring(name) .. ": no sheet with this name")
        end
      end
      -- each layer's share in this state: the value `layers` gives its name; a layer it does not
      -- name is 0 when it is `optIn` or has a name while `layers` is given, else 1
      st.layer = {}
      local weights = tab(s, "layers", path .. ".layers", true)
      for k, l in ipairs(out.layers) do
        if l.optIn then st.layer[k] = 0
        elseif weights and l.name then st.layer[k] = 0
        else st.layer[k] = 1 end
      end
      for name in pairs(weights or {}) do
        local found = false
        for k, l in ipairs(out.layers) do
          if l.name == name then
            st.layer[k] = num(weights, name, 0, 1, 0, path .. ".layers." .. name)
            found = true
          end
        end
        if not found then warn(path .. ".layers." .. tostring(name) .. ": no layer with this name") end
      end
      if st.trees > 0 then out.trees = true end
      -- each sound's strength in this state (0 when not named)
      st.sound = {}
      for k = 1, #out.sounds do st.sound[k] = 0 end
      for name in pairs(tab(s, "sounds", path .. ".sounds", true) or {}) do
        local so = type(name) == "string" and out.soundByName[name] or nil
        if so then
          st.sound[so.index] = num(s.sounds, name, 0, 1, 0, path .. ".sounds." .. name)
        else
          warn(path .. ".sounds." .. tostring(name) .. ": no sound with this name")
        end
      end
      if s.lightning ~= nil then
        st.lightLo, st.lightHi = range(s, "lightning", 1, 3600, 30, path .. ".lightning")
        out.flash = true
      end
      out.states[#out.states + 1] = st
      out.byName[st.name] = st
      -- the layers' shares change only when the states' layer weights differ
      for k, v in ipairs(st.layer) do
        if v ~= out.states[1].layer[k] then out.layerMix = true end
      end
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
  known({ attacks = true, linger = true, states = true })(pr, "pressure")
  out.attacks = {}
  local attacks = tab(pr, "attacks", "pressure.attacks", true) or {}
  for i = 1, #attacks do
    out.attacks[i] = num(attacks, i, 1, 100, 1, "pressure.attacks[" .. i .. "]")
  end
  out.lingerLo, out.lingerHi = range(pr, "linger", 0, 3600, 0, "pressure.linger")
  -- per state and signal: the factors of its weight and dwell at signal level 1, 2, ... (the
  -- last one for every higher level)
  local signals = {}
  for _, sig in ipairs(SIGNALS) do signals[sig] = true end
  local used = {}
  for name, bySignal in pairs(tab(pr, "states", "pressure.states", true) or {}) do
    local path = "pressure.states." .. tostring(name)
    local st = type(name) == "string" and out.byName[name] or nil
    if not st then
      warn(path .. ": no state with this name")
    elseif type(bySignal) ~= "table" then
      typeError(path, "a table")
    else
      st.signal = {}
      for sig, levels in pairs(bySignal) do
        local p = path .. "." .. tostring(sig)
        if not signals[sig] then
          warn(p .. " is not a known signal")
        elseif type(levels) ~= "number" and type(levels) ~= "table" then
          typeError(p, "a number or a list of numbers")
        else
          if type(levels) == "number" then levels = { levels } end
          local f = {}
          for i = 1, #levels do f[i] = num(levels, i, 0, 100, 1, p .. "[" .. i .. "]") end
          if #f > 0 then
            st.signal[sig] = f
            used[sig] = true
          end
        end
      end
    end
  end
  out.signals = {}
  for _, sig in ipairs(SIGNALS) do
    if used[sig] then out.signals[#out.signals + 1] = sig end
  end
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
local experimental = { lens = false, night = false, button = false }   -- the GUI settings, read before any plugin sets a weather
-- nights that come and go: from one night to the next (+every), how long the dark lasts (+length)
-- and how long dusk and dawn take, at the day's end and start (+turn), in seconds at normal speed;
-- +strength how dark it gets (0..1). +button: the match's night button
experimental.cycle, experimental.every, experimental.length, experimental.strength = true, 1200, 240, 1
experimental.turn = 80
-- how much darker the minimap is at night (0..0.6)
experimental.mini = 0.3
-- one in so many soldiers and workers carries a torch
experimental.torches = 5
local NIGHT = {}           -- night (experimental): its functions and state, set up below
local A = {}            -- game addresses
local V                 -- the map picture's binding (Map Render)
local D                 -- data block
local PARTS
local SHEETS            -- the sheets' data (templates.SHEET_SIZE each)
local LIVE = {}         -- the sheets whose texture loaded, in their slots' order
local updateFields, dropFields  -- the terrain fields (defined with them below)
local FIELD_READY = {}  -- by slot: its terrain field for the orientation now is in place
local isPaused                  -- the game is paused or its pause menu is open (defined below)
local slantLayers              -- the rain masks' lean (defined with the masks below)
local stepDrops, clearDrops     -- the lens drops (defined with them below)
local stepLayers, stepTrees     -- the layers' shares and the game's wind (defined below)
local stepSounds, shadeSheets   -- the weather sounds and sheet shading (defined below)
local quietSounds               -- silences the weather sounds (defined below)
local THUNDER                   -- thunder's clips and samples: { clips, handles, last }
local stepThunder               -- plays a flash's thunder (defined with the sounds)
local coverSheets               -- the sheets' thickness (defined below)
local stepSmoke, clearSmoke     -- smoke from fires (defined below)
local smokeKit = { heatTime = 60, fullUntil = -1 }   -- fire puff numbers (fill), heat time, slots full until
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
local restoreWeather    -- a saved weather back (defined before restart)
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
  local p = { density = st.density, speed = st.speed, size = st.size, wind = st.wind, gust = st.gust,
    turbulence = st.turbulence, lift = st.lift, lens = st.lens, trees = st.trees, shade = st.shade,
    cover = st.cover, heat = st.heat, haze = st.haze }
  for k, v in ipairs(st.sheet) do p["s" .. k] = v end
  for k, v in ipairs(st.layer) do p["l" .. k] = v end
  for k, v in ipairs(st.sound) do p["a" .. k] = v end
  return p
end

-- the cross-faded values now, into c
local function current(t, c)
  local k = 1
  if S.fadeTime > 0 then k = smooth((t - S.fadeStart) / S.fadeTime) end
  -- (a value a save from an older version lacks starts where it is going)
  for key, v in pairs(S.to) do
    local from = S.from[key] or v
    c[key] = from + (v - from) * k
  end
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

-- A state's factor from the signals at their held levels (`pressure.states`): 1 without signals.
local function signalFactor(st)
  local f = 1
  if st.signal then
    for sig, factors in pairs(st.signal) do
      local level = S.held[sig].level
      if level > 0 then f = f * factors[math.min(level, #factors)] end
    end
  end
  return f
end

-- The bias stretches the dwell of the strongest state by bias and shrinks the calmest one's by
-- 1 / bias, the states between on a sliding scale; the signals stretch or shrink it by the
-- state's factor.
local function dwellFactor(st)
  if #W.states < 2 then return signalFactor(st) end
  return S.bias ^ ((st.order - 1) / (#W.states - 1) * 2 - 1) * signalFactor(st)
end

local function enterCalm(st, t)
  S.calm = st
  S.calmFactor = dwellFactor(st)
  S.calmEnd = t + between(st.dwellLo, st.dwellHi) * S.calmFactor
  S.entered[st] = t
end

-- Each next state's weight is multiplied by bias ^ (how many states stronger it is) and by its
-- signal factor.
local function pickNext(st, t)
  local total, choices = 0, {}
  for _, n in ipairs(st.next) do
    local last = S.entered[n.state]
    if n.state.cooldown <= 0 or last == nil or t - last >= n.state.cooldown then
      local weight = n.weight * S.bias ^ (n.state.order - st.order) * signalFactor(n.state)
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

-- The weather a loaded save carried (map-extensions), restored by the next restart.
local pendingSave

-- The running weather as text for a save: the states by name, the values shown now and where
-- their fade goes, what is left of each timer, the wind and the sheets' places.
local function saveWeather()
  if not W or not S.calm or not S.to then return nil end
  if A.gamemode and u32(A.gamemode) == 1 then return nil end
  local t = S.time or 0
  local out = { "v=1" }
  local function put(k, v) out[#out + 1] = k .. "=" .. tostring(v) end
  put("calm", S.calm.name)
  put("calmLeft", S.calmEnd - t)
  put("shown", (S.shown or S.calm).name)
  for k, v in pairs(current(t, {})) do put("c." .. k, v) end
  for k, v in pairs(S.to) do put("to." .. k, v) end
  put("fadeLeft", math.max(0, S.fadeStart + S.fadeTime - t))
  put("bias", S.bias)
  if NIGHT.clock then put("night", NIGHT.clock) end
  -- (only what the player chose with the button: else the setting counts, as it is then)
  if NIGHT.on ~= experimental.night then put("nightOn", NIGHT.on and 1 or 0) end
  if S.biasEnd then put("biasLeft", S.biasEnd - t) end
  for sig, h in pairs(S.held) do
    put("held." .. sig, h.level)
    if h.ends then put("heldLeft." .. sig, h.ends - t) end
  end
  for st, at in pairs(S.entered) do put("ago." .. st.name, t - at) end
  if S.flashNext then put("flashLeft", S.flashNext - t) end
  put("windFrom", S.windFrom)
  put("windTo", S.windTo)
  put("windFromY", S.windFromY)
  put("windToY", S.windToY)
  put("windAgo", t - S.windStart)
  put("windLeft", S.windNext - t)
  for slot, sh in ipairs(LIVE) do
    local at = SHEETS + (slot - 1) * templates.SHEET_SIZE
    put("u." .. sh.name, u32(at + 44))
    put("v." .. sh.name, u32(at + 48))
  end
  return table.concat(out, "\n")
end

-- Back to a saved weather: its states (when the preset still has them), the shown values fading
-- on to where they went in what was left of the fade, and its timers.
restoreWeather = function(text, t)
  local v = {}
  for k, x in text:gmatch("([^=\n]+)=([^\n]*)") do v[k] = x end
  if v.v ~= "1" then return end
  local byName = {}
  for _, st in ipairs(W.states) do byName[st.name] = st end
  local calm = byName[v.calm]
  if not calm then return end
  local function num(k, d) return tonumber(v[k]) or d end
  NIGHT.clock = math.max(0, num("night", experimental.turn)) % experimental.every
  if v.nightOn and experimental.button then NIGHT.on = v.nightOn == "1" end
  S.bias = num("bias", 1)
  S.biasEnd = v.biasLeft and t + num("biasLeft", 0) or nil
  for sig, h in pairs(S.held) do
    h.level = num("held." .. sig, 0)
    h.ends = v["heldLeft." .. sig] and t + num("heldLeft." .. sig, 0) or nil
  end
  S.calm = calm
  S.calmFactor = dwellFactor(calm)
  S.calmEnd = t + num("calmLeft", 0)
  S.shown = byName[v.shown] or calm
  S.to = params(S.shown)
  local from = {}
  for k, x in pairs(S.to) do
    S.to[k] = num("to." .. k, x)
    from[k] = num("c." .. k, S.to[k])
  end
  S.from = from
  S.fadeStart, S.fadeTime = t, num("fadeLeft", 0)
  S.entered = {}
  for name, st in pairs(byName) do
    if v["ago." .. name] then S.entered[st] = t - num("ago." .. name, 0) end
  end
  S.flashState = calm
  S.flashNext = v.flashLeft and t + num("flashLeft", 0) or nil
  S.windFrom, S.windTo = num("windFrom", 0), num("windTo", 0)
  S.windFromY, S.windToY = num("windFromY", 0), num("windToY", 0)
  S.windStart, S.windNext = t - num("windAgo", 0), t + num("windLeft", 0)
  for slot, sh in ipairs(LIVE) do
    local at = SHEETS + (slot - 1) * templates.SHEET_SIZE
    if v["u." .. sh.name] then w32(at + 44, num("u." .. sh.name, 0)) end
    if v["v." .. sh.name] then w32(at + 48, num("v." .. sh.name, 0)) end
  end
  log(INFO, "Map Weather: the saved weather is back (" .. calm.name .. ")")
end

local function restart(t)
  local saved = pendingSave
  pendingSave = nil
  if W.newGame == "fresh" then
    -- each game its own weather: the random numbers start from the clock
    rng = (rng ~ u32(D + OFF.NOW)) & 0xFFFFFFFF
    if rng == 0 then rng = 0x2545F491 end
  end
  S.entered = {}
  S.shown = nil
  S.held = {}
  for _, sig in ipairs(W.signals) do S.held[sig] = { level = 0 } end
  -- "fresh": the start state at once; "fade": it fades in from nothing (the layers' mix, the
  -- speed and the size as the start state has them)
  S.from = params(W.start)
  if W.newGame == "fade" then
    for k in pairs(S.from) do
      if k ~= "speed" and k ~= "size" and not k:match("^l%d") then S.from[k] = 0 end
    end
  end
  S.to = S.from
  S.flashState, S.flashNext = nil, nil
  dropFields()
  clearDrops()
  clearSmoke()
  S.fadeStart, S.fadeTime = t, 0
  S.bias, S.biasEnd = 1, nil
  S.windFrom, S.windTo, S.windStart, S.windNext = 0, 0, t, t
  S.windFromY, S.windToY = 0, 0
  S.waves, S.clock, S.waveLast = { 0, 0, 0 }, 0, 0
  enterCalm(W.start, t)
  show(W.start, t)
  -- a game starts in the morning, with the night on or off as the setting says
  NIGHT.clock, NIGHT.fought, NIGHT.held = experimental.turn, nil, nil
  NIGHT.on, NIGHT.sw = experimental.night, nil
  if saved then
    local ok, err = pcall(restoreWeather, saved, t)
    if not ok then log(WARNING, "Map Weather: the saved weather could not be restored: " .. tostring(err)) end
  end
  if NIGHT.ready then NIGHT.advance(0, 0) end
  S.now = {}
  w32(D + OFF.RESET, 1)
end

-- The number of AI lords attacking the local player: their army has set out (phase 3) and not
-- yet turned back (7 and later).
local function attackCount()
  if not A.players then return 0 end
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
  return count
end

-- The bias for the attacking lords (`pressure.attacks`).
local function attackBias(count)
  if count == 0 or #W.attacks == 0 then return 1 end
  return W.attacks[math.min(count, #W.attacks)]
end

-- The signals' levels now: attacking lords; battle music 1, for a large army 2; burning fires.
local LEVEL = {
  attacks = attackCount,
  battle = function()
    if u32(A.music + MUSIC_BATTLE) ~= 5 or u32(A.music + MUSIC_ENDING) ~= 0 then return 0 end
    return u32(A.music + MUSIC_LEVEL) == 1 and 2 or 1
  end,
  fires = function() return u32(A.fireCount) end,
}

-- The motion speed for the rate the game ticks at (1000 / the tick period in ms), or with Time
-- Provider for the game speed setting of the game mode; kept while the game is paused, real time
-- before the first tick and without the sites.
local lastSpeed, lastFactor = 0, 1
local function speedFactor()
  -- the map editor has no game speed (its multiplayer speed field holds anything): normal speed
  if A.gamemode and u32(A.gamemode) == 1 then
    lastSpeed, lastFactor = 50, 1
    return 1
  end
  if not A.paused or isPaused() then return lastFactor end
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

-- The game's own speed: its ticks a second / 50 (normal speed), 1 before the first tick and
-- without the sites.
local function gameRate()
  if lastSpeed > 0 then return math.max(0.1, math.min(10, lastSpeed / 50)) end
  return 1
end

local buildMasks

local turnSheets  -- moves the sheets with a map turn (defined with the map's orientations)

local function step()
  -- the map editor and the matches each have their own weather: T.frame swapped the data block and
  -- the particles, here the random numbers, the speed and S (A.other holds the one put aside)
  if u32(A.swaps) % 2 ~= (A.swapsSeen or 0) % 2 then
    local other = A.other or { rng = 0x2545F491, S = {}, speed = { 0, 1 } }
    rng, other.rng = other.rng, rng
    other.speed, lastSpeed, lastFactor = { lastSpeed, lastFactor }, other.speed[1], other.speed[2]
    local live = {}
    for k, v in pairs(S) do live[k] = v end
    for k in pairs(live) do S[k] = nil end
    for k, v in pairs(other.S) do S[k] = v end
    other.S, A.other = live, other
    -- what step writes into the data block only once is written again
    masksBuilt, NIGHT.set, NIGHT.rayO, NIGHT.q, NIGHT.miniQ = false, nil, nil, nil, nil
  end
  A.swapsSeen = u32(A.swaps)
  turnSheets()
  if not masksBuilt then buildMasks() end
  -- weather time: real time without gaps of more than 5 s
  local now = u32(D + OFF.NOW) / 1000
  local gap = S.last and now - S.last or 0
  if gap < 0 or gap > 5 then gap = 0 end
  local real = gap
  -- paused: with `pause = "wait"` the weather waits
  local paused = isPaused()
  local wait = W.pause == "wait"
  w32(D + OFF.MENU, (wait and paused and not (A.paused and u32(A.paused) ~= 0)) and 1 or 0)
  if wait and paused then gap = 0 end
  S.last = now
  -- weather time (how long states last, fade and wait, lightning): real time, or with `timing =
  -- "game"` real time sped up by the square root of the game speed (0.4..2.5 x), so at a high
  -- game speed a spell of weather is shorter but never only seconds long; real time (lens drops,
  -- thunder delays) beside it
  local f = speedFactor()
  local mix = 1
  if W.timing == "game" then mix = math.max(0.4, math.min(2.5, math.sqrt(gameRate()))) end
  S.real = (S.real or 0) + gap
  local t = (S.time or 0) + gap * mix
  S.time = t
  if NIGHT.ready then NIGHT.advance(paused and 0 or gap, real) end
  -- the smoke's time stops while the game is paused, as the game's smoke does
  S.smokeTime = (S.smokeTime or 0) + (paused and 0 or gap * mix)
  local loaded, ticks = u32(A.gamemode + LOADED), u32(A.gamemode + TICKS)
  if loaded ~= S.loaded or ticks < S.ticks then
    S.loaded = loaded
    -- the map editor signals this on a map turn too: there the weather goes on, and only the
    -- terrain sheets' fields are made anew when the ground changed (a sample of tile heights)
    local hash
    if A.heights then
      hash = 0
      for k = 0, 96 do
        hash = (hash * 31 + (core.readByte(A.heights + (k * 829) % 80400) & 0xFF)) % 0x7FFFFFFF
      end
    end
    if u32(A.gamemode) == 1 and S.calm then
      if hash ~= S.mapHash then dropFields() end
    else
      restart(t)
    end
    S.mapHash = hash
  end
  S.ticks = ticks

  -- the map editor: its test panel picks no weather, the match weather or one state held
  local inEditor = u32(A.gamemode) == 1
  -- the test panel is made on the first step in the map editor
  if A.editorLayer and inEditor ~= (A.editorLayerOn or false) then
    local render = modules["map-render"]
    if inEditor then render:addScreenLayer(A.editorLayer) else render:removeScreenLayer(A.editorLayer) end
    A.editorLayerOn = inEditor
  end
  if inEditor and A.panelMouse then
    local ok, panel, why = pcall(function()
      return require("editor").new({ core = core, D = D, OFF = OFF, u32 = u32, w32 = w32,
        s32 = s32, mouse = A.panelMouse, colorMode = V.colorMode, states = W.states, night = NIGHT.ready })
    end)
    A.panelMouse = nil
    if ok and panel then
      A.editor = panel
    else
      log(WARNING, "Map Weather: no weather test panel in the map editor: " .. tostring(ok and why or panel))
    end
  end
  if A.buttonShown and inEditor then
    A.button.hide()
    A.buttonShown = false
  end
  if A.editor then
    if inEditor then
      local mode = A.edMode or "off"
      local asked = A.editor.update(mode, NIGHT.ed)
      if asked == "night" then
        NIGHT.ed = not NIGHT.ed
        A.editor.update(mode, NIGHT.ed)
      elseif asked ~= nil then
        if asked == mode then
          A.edMode = "off"
        else
          if mode == "off" then restart(t) end
          A.edMode = asked
          if asked == "auto" then
            enterCalm(S.calm or W.start, t)
          else
            local st = W.states[asked]
            enterCalm(st, t)
            show(st, t)
            S.fadeTime = math.min(S.fadeTime, 2)
          end
        end
        A.editor.update(A.edMode, NIGHT.ed)
      end
    elseif A.edShown then
      A.editor.hide()
    end
    A.edShown = inEditor
  end
  if A.buttonMouse and not inEditor then NIGHT.button() end
  if inEditor then
    if (A.edMode or "off") == "off" then
      w32(D + OFF.EDPLAY, 0)
      if not A.edQuiet then
        pcall(quietSounds)
        A.edQuiet = true
      end
      -- no weather, but the smoke and the fires' shimmer (no weather heat), on game time
      w32(D + OFF.SPD, fix(f))
      w32(D + OFF.GSPD, paused and 0 or fix(gameRate()))
      if W.heat then w32(D + OFF.HEAT, 0) end
      if NIGHT.ready then NIGHT.step() end
      if A.fires then
        local ok, err = pcall(stepSmoke, S.smokeTime)
        if not ok then
          A.fires = nil
          log(ERROR, "Map Weather: the smoke stays off: " .. tostring(err))
        end
      end
      return
    end
    w32(D + OFF.EDPLAY, 1)
    A.edQuiet = false
    if type(A.edMode) == "number" then
      local st = W.states[A.edMode]
      if S.calm ~= st then
        enterCalm(st, t)
        show(st, t)
      end
      S.calmEnd = math.huge
    end
  end

  w32(D + OFF.SPD, fix(f))
  -- game time (smoke): the game's rate / 50 ticks a second
  w32(D + OFF.GSPD, paused and 0 or fix(gameRate()))
  -- storm motion runs on motion time
  S.clock = S.clock + gap * f

  -- the bias and each signal's level rise at once and fall after the linger time; the current
  -- state's remaining dwell follows them
  local count = attackCount()
  local b = attackBias(count)
  local bias = S.bias
  if b >= S.bias then
    bias, S.biasEnd = b, nil
  else
    if S.biasEnd == nil then S.biasEnd = t + between(W.lingerLo, W.lingerHi) end
    if t >= S.biasEnd then bias, S.biasEnd = b, nil end
  end
  local held = false
  for _, sig in ipairs(W.signals) do
    local h = S.held[sig]
    local v = sig == "attacks" and count or LEVEL[sig]()
    local level = h.level
    if v >= level then
      level, h.ends = v, nil
    else
      if h.ends == nil then h.ends = t + between(W.lingerLo, W.lingerHi) end
      if t >= h.ends then level, h.ends = v, nil end
    end
    if level ~= h.level then
      h.level = level
      held = true
    end
  end
  if bias ~= S.bias or held then
    S.bias = bias
    local f = dwellFactor(S.calm)
    -- a zero factor ended the dwell at once
    S.calmEnd = S.calmFactor > 0 and t + (S.calmEnd - t) * f / S.calmFactor or t
    S.calmFactor = f
  end

  if t >= S.calmEnd then enterCalm(pickNext(S.calm, t), t) end
  show(S.calm, t)

  -- `windTurn = "flip"`: the wind blows across the screen; a change keeps its side or (one in
  -- four) turns to the other, and it changes strength. "round": it blows any way over the map,
  -- across the screen and up or down it (seen at a slant, up and down counts 0.6); a change turns
  -- it by up to about 70 degrees (now and then up to 150), so it swings round through the
  -- diagonals, and it changes strength.
  local function windNow()
    local k = smooth((t - S.windStart) / W.windEase)
    return S.windFrom + (S.windTo - S.windFrom) * k, (S.windFromY or 0) + ((S.windToY or 0) - (S.windFromY or 0)) * k
  end
  if t >= S.windNext then
    local fx, fy = windNow()
    if W.windTurn == "round" then
      local ang
      if (S.windTo or 0) == 0 and (S.windToY or 0) == 0 then
        ang = rand() < 0.5 and 0 or math.pi
      else
        ang = math.atan(S.windToY or 0, S.windTo)
      end
      ang = ang + between(-1, 1) * (rand() < 0.15 and 2.6 or 1.2)
      local m = between(0.25, 1)
      S.windFrom, S.windFromY = fx, fy
      S.windTo, S.windToY = m * math.cos(ang), m * math.sin(ang)
    else
      local sign = (S.windTo < 0) and -1 or 1
      if rand() < 0.25 then sign = -sign end
      S.windFrom = fx
      S.windTo = sign * between(0.25, 1)
    end
    S.windStart = t
    S.windNext = t + between(W.windChangeLo, W.windChangeHi)
  end
  local dir, dirY = windNow()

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
  -- bigger particles are fewer, so they cover as much of the screen at every zoom. Drawn on the map
  -- they grow with it, on the screen hardly at all (T.view)
  local size = u32(V.zoom) / 65536
  if W.draw ~= "map" then size = 0.9 + size / 10 end
  if size < 1 then size = 1 end
  -- layers with depth show fewer particles lower on the screen: more are spawned to keep the mean
  local active = math.min(count, math.floor(c.density * vary * count * (W.depthBoost or 1) / (size * size) + 0.5))
  w32(D + OFF.AEND, u32(A.pbase) + active * templates.PART_SIZE)
  w32(D + OFF.SPEED, fix(c.speed))
  w32(D + OFF.SIZE, fix(c.size))
  local wind = c.wind * (dir + shift)
  local windY = c.wind * dirY
  if W.storm then
    -- storm motion grows from 0 at motionStart to full at density 1
    local m = 1
    if W.motionStart > 0 then m = smooth((c.density - W.motionStart) / (1 - W.motionStart)) end
    local gust, turbulence, lift = c.gust * m, c.turbulence * m * turbDrift(S.clock), c.lift * m
    local g = gustDrift(S.clock)
    -- gusts blow in the wind's direction, easing through zero when it turns
    wind = wind + gust * math.max(-1, math.min(1, 4 * dir)) * g
    windY = windY + gust * math.max(-1, math.min(1, 4 * dirY)) * g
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
  w32(D + OFF.WINDY, fix(windY * 0.6 * 0.06))
  if W.slant then slantLayers(wind, c.speed) end
  if W.lens then stepDrops(S.real, c.lens) end
  if W.heat then w32(D + OFF.HEAT, math.floor((c.heat or 0) * 1024 + 0.5)) end
  if W.haze then w32(D + OFF.HAZE, math.floor((c.haze or 0) * 1024 + 0.5)) end
  stepLayers(c)
  if A.wind then stepTrees(c.trees) end
  if A.sound then stepSounds(c) end
  if NIGHT.ready then NIGHT.step() end
  if A.fires then
    local ok, err = pcall(stepSmoke, S.smokeTime)
    if not ok then
      A.fires = nil
      log(ERROR, "Map Weather: the smoke stays off: " .. tostring(err))
    end
  end

  if A.logic then
    local ok, err = pcall(updateFields)
    if not ok then
      A.logic = nil
      log(ERROR, "Map Weather: the sheets ignore the terrain: " .. tostring(err))
    end
  end
  shadeSheets(c.shade)
  coverSheets(c.cover)
  for slot, sh in ipairs(LIVE) do
    local s = c["s" .. sh.index] * sh.alpha
    -- a terrain sheet waits for its field, then fades in over a second
    if sh.terrain and A.logic then
      if FIELD_READY[slot] then
        sh.ready = math.min(1, (sh.ready or 0) + 0.05)
      else
        sh.ready = 0
      end
      s = s * sh.ready
    end
    w32(SHEETS + (slot - 1) * templates.SHEET_SIZE + 12, math.floor(s * 1024 + 0.5))
  end
  -- lightning: a flash after the current state's interval, again and again while it lasts
  if W.flash then
    local st = S.calm
    if S.flashState ~= st then
      S.flashState = st
      S.flashNext = st.lightLo and t + between(st.lightLo, st.lightHi) or nil
    end
    if S.flashNext and t >= S.flashNext then
      local start = (u32(D + OFF.NOW) - 1) & 0xFFFFFFFF
      if start == 0 then start = 0xFFFFFFFF end
      w32(D + OFF.FLP, W.lightning.alpha * between(0.6, 1) * 1024 + 0.5)
      w32(D + OFF.FLS, start)
      S.flashNext = t + between(st.lightLo, st.lightHi)
      if W.thunder then
        -- the farther (later), the quieter
        local th = W.thunder
        local k = rand()
        S.thunderAt = S.real + th.delayLo + (th.delayHi - th.delayLo) * k
        S.thunderLoud = 1 - 0.5 * k
      end
    end
  end
end

local function safeStep()
  local ok, err = pcall(step)
  if ok and THUNDER then ok, err = pcall(stepThunder, S.real or 0) end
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
local function maskShape(size, soft, stretch)
  local w = math.ceil(size)
  local h = math.max(1, math.ceil(size * stretch))
  local rx, ry = size / 2, size * stretch / 2
  local cx, cy = w / 2, h / 2
  local bytes, peak = {}, 0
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
      bytes[#bytes + 1] = 32 * sum / 16
      peak = math.max(peak, 32 * sum / 16)
    end
  end
  -- a thin soft streak nowhere fills a pixel: made as strong as a wide one
  local gain = (stretch >= templates.STREAK.from and peak > 0) and 32 / peak or 1
  for i, v in ipairs(bytes) do bytes[i] = math.floor(v * gain + 0.5) end
  return w, h, bytes
end

-- A mask in memory; `shift` = the columns its shape was moved right.
local function storeMask(w, h, bytes, shift)
  local peak, at = 0, 1
  for i, b in ipairs(bytes) do
    if b > peak then peak, at = b, i end
  end
  -- 8 bytes more: the blend reads coverage eight bytes at a time
  local m = core.allocate(24 + #bytes + 8, true)
  w32(m, w)
  w32(m + 4, h)
  w32(m + 8, peak)
  w32(m + 12, (at - 1) % w)
  w32(m + 16, (at - 1) // w)
  w32(m + 20, shift)
  core.writeBytes(m + 24, bytes)
  return m
end

-- A shape slanted along its fall: row y moves lean x (y - middle row) columns across, split
-- between the two columns it lands between.
local function slantShape(w, h, bytes, lean)
  local mid = (h - 1) / 2
  local shift = math.ceil(math.abs(lean) * mid)
  local nw = w + 2 * shift + 1
  local out = {}
  for i = 1, nw * h do out[i] = 0 end
  for y = 0, h - 1 do
    local s = shift + lean * (y - mid)
    local k = math.floor(s)
    local f = s - k
    for x = 0, w - 1 do
      local v = bytes[y * w + x + 1]
      local at = y * nw + x + k + 1
      out[at] = out[at] + v * (1 - f)
      out[at + 1] = out[at + 1] + v * f
    end
  end
  for i = 1, nw * h do out[i] = math.min(32, math.floor(out[i] + 0.5)) end
  return nw, h, out, shift
end

local SLANTS = 8        -- lean steps per 1 column per row
local shapes = {}       -- [soft/stretch] = { [k] = { w, h, bytes } }
local tables = {}       -- [soft/stretch][lean step] = mask table

local function maskTable(l, step)
  local key = l.soft .. "/" .. l.stretch
  local byStep = tables[key]
  if not byStep then
    byStep = {}
    tables[key] = byStep
  end
  if byStep[step] then return byStep[step] end
  local t = core.allocate(4 * templates.MASK_STEPS, true)
  local list = shapes[key]
  if not list then
    list = {}
    for k = 0, templates.MASK_STEPS - 1 do list[k] = { maskShape(1 + k / 4, l.soft, l.stretch) } end
    shapes[key] = list
  end
  for k = 0, templates.MASK_STEPS - 1 do
    local w, h, bytes = table.unpack(list[k])
    local shift = 0
    if step ~= 0 then w, h, bytes, shift = slantShape(w, h, bytes, step / SLANTS) end
    w32(t + 4 * k, storeMask(w, h, bytes, shift))
  end
  byStep[step] = t
  return t
end

-- The mask tables, one per shape, made on the first step in a game rather than at startup.
buildMasks = function()
  for i, l in ipairs(W.layers) do
    w32(D + OFF.LAYERS + (i - 1) * templates.LAYER_SIZE + 28, maskTable(l, 0))
  end
  masksBuilt = true
end

-- A slanted layer's streaks lean along its motion: slant x (wind x the layer's wind) / its mean
-- fall, in steps of 1 / SLANTS column per row, at most one column per row.
slantLayers = function(wind, speed)
  for i, l in ipairs(W.layers) do
    if l.slant > 0 then
      local fall = (l.speedLo + l.speedHi) / 2 * math.max(speed, 0.05)
      local lean = fall > 0 and l.slant * wind * l.wind / fall or 0
      local step = math.max(-SLANTS, math.min(SLANTS, math.floor(lean * SLANTS + 0.5)))
      if l.step ~= step then
        l.step = step
        w32(D + OFF.LAYERS + (i - 1) * templates.LAYER_SIZE + 28, maskTable(l, step))
      end
    end
  end
end

-- The pause flag and the tick scheduler's hook site, or with Time Provider (it runs the ticks
-- itself and ends the scheduler before the site) the game speed settings and the game mode.
local pauseSite
local function bindSpeed(timeProvider)
  pauseSite = scan("pause")
  local paused = u32(pauseSite + 2)
  if timeProvider then
    local range = scan("speedRange")
    A.mode, A.mpSpeed, A.speed = u32(range + 1), u32(range + 39), u32(scan("speed") + 9)
  else
    A.tick = scan("tick")
  end
  A.paused = paused
  local ok, site = pcall(scan, "modal")
  if ok then
    A.modal = u32(site + 2)
  else
    log(WARNING, "Map Weather: the weather goes on while the pause menu is open (its dialog was not found)")
  end
end

-- The pause menu and the dialogs opened from it (options, load, save, quit, a yes / no question)
local MENU_IDS = { [5] = true, [6] = true, [7] = true, [8] = true, [9] = true, [10] = true,
  [11] = true, [12] = true, [13] = true, [29] = true }

-- the game is paused, or its pause menu (or a dialog from it) is open
isPaused = function()
  if A.paused and u32(A.paused) ~= 0 then return true end
  return A.modal ~= nil and MENU_IDS[u32(A.modal)] == true
end

-- The players' data and the local player, bound only for a weather with attack pressure or the
-- attacks signal.
local function bindAttacks()
  local site = scan("attacks")
  local players = u32(site + 30) - AI_TYPE
  if u32(site + 70) - ATTACK_TARGET ~= players then fail("the players' data is not where expected") end
  A.me = u32(site + 45)
  A.players = players
end

-- The battle music state, bound only for a weather with the battle signal.
local function bindBattle(music)
  local battle = scan("battle")
  local state = u32(music + 33)
  if u32(battle + 2) ~= state or u32(battle + 42) ~= state + MUSIC_BATTLE
    or u32(battle + 52) ~= state + MUSIC_ENDING or u32(battle + 58) ~= state + MUSIC_LEVEL then
    fail("the battle music fields are not where expected")
  end
  A.music = state
end

-- The SSE2 blend's constants for a colour {r, g, b}, per colour mode (565, then 555 at +0x100),
-- eight words each, 16-byte aligned: the full strength (256 for T.row, 32 for the particles'
-- plain blend), the blue, green and red masks, blue, green, red, the kept top bit, the red shift,
-- masks of 1 to 7 lanes.
local function writeBlend(xk, color, full)
  local r, g, b = math.floor(color[1]), math.floor(color[2]), math.floor(color[3])
  local function words(at, v)
    for k = 0, 3 do w32(at + 4 * k, v | (v << 16)) end
  end
  local function block(at, gMask, rShift, top, cr, cg, cb)
    for k, v in ipairs({ full or 256, 31, gMask, 31, cb, cg, cr, top }) do words(at + 16 * (k - 1), v) end
    w32(at + 128, rShift)
    for n = 1, 7 do
      for k = 0, n - 1 do core.writeSmallInteger(at + 128 + 16 * n + 2 * k, 0xFFFF) end
    end
  end
  block(xk, 63, 11, 0, r >> 3, g >> 2, b >> 3)
  block(xk + 0x100, 31, 10, 0x8000, r >> 3, g >> 3, b >> 3)
end

local function blendConstants(color, full)
  local xk = core.allocate(2 * 0x100 + 16, true)
  xk = (xk + 15) & ~15
  writeBlend(xk, color, full)
  return xk
end

-- A sheet's texture from an uncompressed TGA file: 8-bit grey (the grey is the coverage) or
-- 32-bit (the alpha is), square, 16 to MAX_TEXTURE pixels and a power of two. Returns the
-- coverage bytes (0..32, rows top-down), the size and log2 of the size.
local function loadTexture(path)
  local f = io.open(path, "rb")
  if not f then fail("cannot open " .. path) end
  local data = f:read("a")
  f:close()
  if #data < 18 then fail(path .. " is not a TGA file") end
  local idLength, colorMap, kind = data:byte(1, 3)
  local w, h, bpp, desc = string.unpack("<I2I2BB", data, 13)
  if colorMap ~= 0 or not ((kind == 3 and bpp == 8) or (kind == 2 and bpp == 32)) then
    fail(path .. " must be an uncompressed TGA, 8-bit grey or 32-bit")
  end
  if w ~= h or w < 16 or w > templates.MAX_TEXTURE or w & (w - 1) ~= 0 then
    fail(path .. " must be square, 16 to " .. templates.MAX_TEXTURE .. " pixels and a power of two")
  end
  local step = bpp // 8
  local first = 19 + idLength + step - 1
  if #data < first + w * h * step - step then fail(path .. " is cut short") end
  local level = {}
  for v = 0, 255 do level[v] = (v * 32 + 127) // 255 end
  local tex = core.allocate(w * h, false)
  local row = {}
  local topDown = desc & 0x20 ~= 0
  for y = 0, h - 1 do
    local at = first + (topDown and y or h - 1 - y) * w * step
    for x = 0, w - 1 do row[x + 1] = level[data:byte(at + x * step)] end
    core.writeBytes(tex + y * w, row)
  end
  local log2 = 0
  while (1 << log2) < w do log2 = log2 + 1 end
  return tex, w, log2
end

-- A flash's strength over its 16 ms steps (0..1024): a stroke, a short dark gap, a second
-- stroke and its afterglow.
local FLASH_SHAPE = { 1024, 720, 300, 100, 0, 600, 920, 700, 520, 390, 290, 215, 160, 120, 90, 66,
  48, 35, 25, 18, 12, 8, 5, 3, 2, 1, 0, 0, 0, 0, 0, 0 }

---------------------------------------------------------------------------------------
-- terrain fields
---------------------------------------------------------------------------------------

-- A map's 80400 tiles lie as a diamond in a 400 x 400 square: row y holds 2 (y + 1) tiles from
-- x = 199 - y (2 (400 - y) from x = y - 200 below the middle), in the order of the tile layers.
local TILES, SIDE = 80400, 400
-- Where renderMap draws the tile at d = x - y, s = x + y, per map orientation, in pixels of the
-- game's normal view on the axes of the view's scroll position: x + xd d + xs s, y + yd d + ys s.
local ORIENT = {
  [0] = { x = 3350, xd = 16, xs = 0, y = -1584, yd = 0, ys = 8 },
  [6] = { x = 9750, xd = 0, xs = -16, y = 1616, yd = 8, ys = 0 },
  [4] = { x = 3350, xd = -16, xs = 0, y = 4816, yd = 0, ys = -8 },
  [2] = { x = -3050, xd = 0, xs = 16, y = 1616, yd = -8, ys = 0 },
}
-- The map turned: each sheet's offset moved so the map spot in the screen's middle keeps the
-- texel it had (the pattern itself is not turned: turned true to the ground it would stretch 4:1
-- in the slanted view). The middle is taken from the last frame, still drawn the old way.
local lastOrient
turnSheets = function()
  if not A.orientation or #LIVE == 0 then return end
  local o = u32(A.orientation)
  local old = lastOrient
  lastOrient = o
  if not old or old == o then return end
  local O, N = ORIENT[old], ORIENT[o]
  local ze = u32(D + OFF.ZE)
  if not O or not N or ze < 0x1000 then return end
  local cx = s32(D + OFF.VWX) + u32(D + OFF.PW) / 2 * 65536 / ze
  local cy = s32(D + OFF.VWY) + u32(D + OFF.PH) / 2 * 65536 / ze
  -- its tile (d, s) the old way, placed the new way
  local det = O.xd * O.ys - O.xs * O.yd
  if det == 0 then return end
  local px, py = cx - O.x, cy - O.y
  local d = (px * O.ys - O.xs * py) / det
  local sq = (O.xd * py - O.yd * px) / det
  local nx, ny = N.x + N.xd * d + N.xs * sq, N.y + N.yd * d + N.ys * sq
  local dx, dy = nx - cx, ny - cy
  for slot = 1, #LIVE do
    local at = SHEETS + (slot - 1) * templates.SHEET_SIZE
    local depth = u32(at + 72) ~= 0 and s32(at + 28) or s32(at + 24)
    w32(at + 44, s32(at + 44) + math.floor(dx * depth + 0.5))
    w32(at + 48, s32(at + 48) + math.floor(dy * depth + 0.5))
  end
end

-- logic layer flags of water: sea, river, ford, marsh, dug moat
local WET = 0x60300001
local MARSH = 0x20000000
-- the second logic layer (a byte per tile) after the logic layer, its value for dunes ("driven
-- sand") and how far round a tile its dune share is counted
local LOGIC2, DUNE, DUNE_REACH = 0x4EE80, 0x40, 8
local tileX, tileY      -- each tile's place in the square
local F = {}            -- per sheet: .factor (by square place) and .grid[orientation] (fields)
local BASE              -- per map: each square place's height, distance to water and dune share
local CELLS = {}        -- per orientation: each field cell's square place (or nil: off the map)
-- The fields are built a slice at a time in a coroutine, FIELD_SLICE steps a frame, so the game
-- never waits for them.
local FIELD_SLICE = 40000
local fieldTicks = 0
local function tick(n)
  fieldTicks = fieldTicks + (n or 1)
  if fieldTicks >= FIELD_SLICE and coroutine.isyieldable() then
    fieldTicks = 0
    coroutine.yield()
  end
end

local function squarePlaces()
  if tileX then return end
  tileX, tileY = {}, {}
  local t = 0
  for y = 0, SIDE - 1 do
    local n = y < SIDE // 2 and 2 * (y + 1) or 2 * (SIDE - y)
    local x0 = y < SIDE // 2 and SIDE // 2 - 1 - y or y - SIDE // 2
    for k = 0, n - 1 do
      tileX[t], tileY[t] = x0 + k, y
      t = t + 1
    end
  end
end

-- Each tile's strength factor for a sheet's terrain: 1 - smooth((height - high[1]) / (high[2] -
-- high[1])) times 1 + (wet - 1) x nearness to water (1 on water, 0 `near` tiles away and more),
-- then averaged with its eight neighbours.
local function baseLayers()
  squarePlaces()
  local height, dist = {}, {}
  local far = SIDE * 2
  for i = 0, SIDE * SIDE - 1 do dist[i] = far end
  for t = 0, TILES - 1 do
    local i = tileY[t] * SIDE + tileX[t]
    if u32(A.logic + 4 * t) & WET ~= 0 then dist[i] = 0 end
    tick(6)
    height[i] = core.readByte(A.heights + t) & 0xFF
    tick(6)
  end
  -- distance to water in tiles (chamfer: 1 straight, 1.4 diagonal)
  for y = 0, SIDE - 1 do
    for x = 0, SIDE - 1 do
      local i = y * SIDE + x
      local d = dist[i]
      if x > 0 and dist[i - 1] + 1 < d then d = dist[i - 1] + 1 end
      if y > 0 then
        if dist[i - SIDE] + 1 < d then d = dist[i - SIDE] + 1 end
        if x > 0 and dist[i - SIDE - 1] + 1.4 < d then d = dist[i - SIDE - 1] + 1.4 end
        if x < SIDE - 1 and dist[i - SIDE + 1] + 1.4 < d then d = dist[i - SIDE + 1] + 1.4 end
      end
      dist[i] = d
      tick()
    end
  end
  for y = SIDE - 1, 0, -1 do
    for x = SIDE - 1, 0, -1 do
      local i = y * SIDE + x
      local d = dist[i]
      if x < SIDE - 1 and dist[i + 1] + 1 < d then d = dist[i + 1] + 1 end
      if y < SIDE - 1 then
        if dist[i + SIDE] + 1 < d then d = dist[i + SIDE] + 1 end
        if x < SIDE - 1 and dist[i + SIDE + 1] + 1.4 < d then d = dist[i + SIDE + 1] + 1.4 end
        if x > 0 and dist[i + SIDE - 1] + 1.4 < d then d = dist[i + SIDE - 1] + 1.4 end
      end
      dist[i] = d
      tick()
    end
  end
  -- dunes (logic2 "driven sand"): each tile's share of dune ground within DUNE_REACH tiles, so a
  -- large dune field counts fully and a few dune tiles little
  local dunes
  do
    local is = {}
    for i = 0, SIDE * SIDE - 1 do is[i] = 0 end
    for t = 0, TILES - 1 do
      if core.readByte(A.logic + LOGIC2 + t) & 0xFF == DUNE then is[tileY[t] * SIDE + tileX[t]] = 1 end
      tick(6)
    end
    -- sums over the rows, then over the columns (a box of 2 x reach + 1)
    local r, rows = DUNE_REACH, {}
    for y = 0, SIDE - 1 do
      local sum = 0
      for x = 0, math.min(r, SIDE - 1) do sum = sum + is[y * SIDE + x] end
      for x = 0, SIDE - 1 do
        rows[y * SIDE + x] = sum
        tick()
        if x + r + 1 < SIDE then sum = sum + is[y * SIDE + x + r + 1] end
        if x - r >= 0 then sum = sum - is[y * SIDE + x - r] end
      end
    end
    dunes = {}
    local box = (2 * r + 1) * (2 * r + 1)
    for x = 0, SIDE - 1 do
      local sum = 0
      for y = 0, math.min(r, SIDE - 1) do sum = sum + rows[y * SIDE + x] end
      for y = 0, SIDE - 1 do
        dunes[y * SIDE + x] = sum / box
        tick()
        if y + r + 1 < SIDE then sum = sum + rows[(y + r + 1) * SIDE + x] end
        if y - r >= 0 then sum = sum - rows[(y - r) * SIDE + x] end
      end
    end
  end
  return { height = height, dist = dist, dunes = dunes }
end

local function tileFactors(tr)
  if not BASE then BASE = baseLayers() end
  local height, dist, dunes = BASE.height, BASE.dist, BASE.dunes
  if tr.dunes == 1 then dunes = nil end
  local raw = {}
  local span = tr.highHi - tr.highLo
  for i, h in pairs(height) do
    local near = tr.near > 0 and smooth(1 - dist[i] / tr.near) or (dist[i] == 0 and 1 or 0)
    raw[i] = (1 - smooth((h - tr.highLo) / span)) * (1 + (tr.wet - 1) * near)
    if dunes then raw[i] = raw[i] * (1 + (tr.dunes - 1) * math.min(1, dunes[i] * 1.5)) end
    tick()
  end
  local factor = {}
  local around = { -1, 1, -SIDE, SIDE, -SIDE - 1, -SIDE + 1, SIDE - 1, SIDE + 1 }
  for i, v in pairs(raw) do
    local sum, n = v, 1
    for _, o in ipairs(around) do
      local w = raw[i + o]
      if w then sum, n = sum + w, n + 1 end
    end
    factor[i] = sum / n
    tick(2)
  end
  return factor
end

-- The field for one orientation: every tile's factor (x 64) on the world cells it is drawn over,
-- lifted by the game's table for its height, in drawing order (front tiles over back ones); a
-- cell no tile covers takes the one above it (a cliff's face belongs to the ground above), and
-- cells off the map (above or below every tile of their column) are 0; then it is blurred.
local function cellPlaces(orientation)
  local O = ORIENT[orientation] or ORIENT[0]
  local W, H = templates.FIELD_W, templates.FIELD_H
  local sx, sy, top = templates.FIELD_SHIFT_X, templates.FIELD_SHIFT_Y, templates.FIELD_TOP
  local lift = {}
  for h = 0, 255 do lift[h] = s32(A.lift + 4 * h) end
  -- tiles by the row they are drawn in
  local rows = {}
  for t = 0, TILES - 1 do
    local x, y = tileX[t], tileY[t]
    local row = O.yd * (x - y) + O.ys * (x + y)
    local list = rows[row]
    if not list then
      list = {}
      rows[row] = list
    end
    list[#list + 1] = t
    tick()
  end
  local order = {}
  for row in pairs(rows) do order[#order + 1] = row end
  table.sort(order)
  local cells = {}
  for _, row in ipairs(order) do
    for _, t in ipairs(rows[row]) do
      local x, y = tileX[t], tileY[t]
      local wx = O.x + O.xd * (x - y) + O.xs * (x + y)
      local wy = O.y + row - lift[core.readByte(A.heights + t) & 0xFF] - top
      local v = y * SIDE + x
      for cy = (wy - 8) >> sy, (wy + 7) >> sy do
        if cy >= 0 and cy < H then
          for cx = (wx - 16) >> sx, (wx + 15) >> sx do
            if cx >= 0 and cx < W then cells[cy * W + cx] = v end
            tick()
          end
        end
      end
    end
  end
  -- each column's last row with a tile: below it (off the map) the field is 0
  local last = {}
  for i in pairs(cells) do
    local cx, cy = i % W, i // W
    if not last[cx] or cy > last[cx] then last[cx] = cy end
    tick()
  end
  -- a cell no tile covers takes the one above it; off the map (below every tile of its column,
  -- or above all of them) it is false
  local places = {}
  local above = {}
  for cy = 0, H - 1 do
    for cx = 0, W - 1 do
      local v = cells[cy * W + cx] or above[cx] or false
      if last[cx] == nil or cy > last[cx] then v = false end
      above[cx] = v or nil
      places[cy * W + cx] = v
      tick()
    end
  end
  return places
end

local function buildField(factor, orientation)
  local W, H = templates.FIELD_W, templates.FIELD_H
  local places = CELLS[orientation]
  local field = {}
  for i = 0, W * H - 1 do
    local p = places[i]
    field[i] = p and math.min(255, math.floor(factor[p] * 64 + 0.5)) or 0
    tick()
  end
  -- softened twice (box blur 5 cells across, 9 down: 80 x 72 world pixels), so the strength
  -- changes gently between tile rows on slopes and fades out at the map's edge instead of
  -- stepping in lines
  local function blur(src, step, count, len, stride, r)
    local out = {}
    for line = 0, count - 1 do
      local base = line * stride
      local sum, n = 0, 0
      for k = 0, math.min(r, len - 1) do
        sum, n = sum + src[base + k * step], n + 1
      end
      tick(len)
      for k = 0, len - 1 do
        out[base + k * step] = sum / n
        local add, drop = k + r + 1, k - r
        if add < len then sum, n = sum + src[base + add * step], n + 1 end
        if drop >= 0 then sum, n = sum - src[base + drop * step], n - 1 end
      end
    end
    return out
  end
  for _ = 1, 2 do
    field = blur(field, 1, H, W, W, 2)
    field = blur(field, W, W, H, 1, 4)
  end
  -- (8 spare bytes: a row's last blend reads past its end)
  local grid = core.allocate(W * H + 16, true)
  for cy = 0, H - 1 do
    local line = {}
    for cx = 0, W - 1 do line[cx + 1] = math.min(255, math.floor(field[cy * W + cx] + 0.5)) end
    core.writeBytes(grid + cy * W, line)
    tick(W * 3)
  end
  return grid
end

-- Each terrain sheet's field for the map's orientation, built in the background (a slice a
-- frame) after a map start (a new game or a load drops them): the orientation shown first, then
-- the other three, so turning the map finds them ready. Sheets with the same terrain share one;
-- a sheet whose field is not ready yet stays hidden (FIELD_READY).
local fieldJob          -- the coroutine building what is missing
local function fieldKey(tr)
  return table.concat({ tr.wet, tr.near, tr.highLo or "", tr.highHi or "", tr.dunes or 1 }, "/")
end
local function buildMissing()
  local order = { u32(A.orientation), 0, 6, 4, 2 }
  for _, o in ipairs(order) do
    if ORIENT[o] then
      for _, sh in ipairs(LIVE) do
        local f = sh.terrain and F[sh]
        if f and not f.grid[o] then
          if not f.factor then f.factor = tileFactors(sh.terrain) end
          if not CELLS[o] then CELLS[o] = cellPlaces(o) end
          f.grid[o] = buildField(f.factor, o)
        end
      end
    end
  end
end

updateFields = function()
  if not A.logic then return end
  local orientation = u32(A.orientation)
  local missing = false
  for slot, sh in ipairs(LIVE) do
    if sh.terrain then
      local f = F[sh]
      if not f then
        local key = fieldKey(sh.terrain)
        for _, o in pairs(F) do
          if o.key == key then f = o end
        end
        f = f or { key = key, grid = {} }
        F[sh] = f
      end
      local grid = f.grid[orientation]
      FIELD_READY[slot] = grid ~= nil
      if grid then
        w32(SHEETS + (slot - 1) * templates.SHEET_SIZE + 64, grid)
      else
        missing = true
      end
      if not f.grid[0] or not f.grid[2] or not f.grid[4] or not f.grid[6] then missing = true end
    end
  end
  if missing then
    if not fieldJob or coroutine.status(fieldJob) == "dead" then fieldJob = coroutine.create(buildMissing) end
    fieldTicks = 0
    local ok, err = coroutine.resume(fieldJob)
    if not ok then
      fieldJob = nil
      error(err)
    end
  end
end

dropFields = function()
  local freed = {}
  for slot, sh in ipairs(LIVE) do
    local f = F[sh]
    if f then
      w32(SHEETS + (slot - 1) * templates.SHEET_SIZE + 64, 0)
      if not freed[f] then
        freed[f] = true
        for _, grid in pairs(f.grid) do core.deallocate(grid) end
      end
      F[sh] = nil
    end
    FIELD_READY[slot] = nil
  end
  BASE, CELLS, fieldJob = nil, {}, nil
end

-- The tiles' logic layer, heights, the height lift table and the map orientation, bound only
-- for a weather with terrain sheets.
local function bindTerrain()
  local layers, lift, orientation = scan("layers"), scan("lift"), scan("orientation")
  A.heights, A.lift = u32(lift + 10), u32(lift + 17)
  A.orientation = u32(orientation + 1)
  A.logic = u32(layers + 3)
end

---------------------------------------------------------------------------------------
-- layer shares, trees
---------------------------------------------------------------------------------------

-- Each layer's share of new particles and its opacity follow the state's layer weights, so a
-- state can turn rain into hail: old particles fade with their layer, new ones take the new mix.
-- Without differing layer weights they are set once.
local layerKey = {}
stepLayers = function(c)
  if not W.layerMix and layerKey[1] then return end
  local total, weights = 0, {}
  for i, l in ipairs(W.layers) do
    weights[i] = c["l" .. i] or 1
    total = total + l.share * weights[i]
  end
  local cum = 0
  for i, l in ipairs(W.layers) do
    local L = D + OFF.LAYERS + (i - 1) * templates.LAYER_SIZE
    cum = cum + l.share * weights[i]
    local bound
    if total <= 0 then
      bound = math.floor(i / #W.layers * 0x10000)
    else
      bound = math.floor(cum / total * 0x10000)
    end
    if i == #W.layers then bound = 0x10000 end
    local alpha = math.floor(l.alpha * weights[i] * 1024 + 0.5)
    if layerKey[i] ~= bound * 2048 + alpha then
      layerKey[i] = bound * 2048 + alpha
      w32(L + 0, bound)
      w32(L + 24, alpha)
    end
  end
end

-- The game's wind: trees and flags sway by a table of 40 strengths the game steps through.
-- At `trees` above 0 more and more of them become strong (2), and still ones sway (1) from 0.5;
-- at 0 the game's own table is back. Only animations and the wind sound read it.
local WIND_STEPS = 40
local windOriginal, windLevel
stepTrees = function(level)
  local n = math.floor(level * WIND_STEPS + 0.5)
  if n == windLevel then return end
  windLevel = n
  for i = 0, WIND_STEPS - 1 do
    local v = windOriginal[i + 1]
    -- the steps turn strong in a spread-out order (golden-ratio steps)
    local rank = math.floor(((i * 0.6180339887) % 1) * WIND_STEPS)
    if rank < n then v = 2 elseif n >= WIND_STEPS / 2 and v < 1 then v = 1 end
    w32(A.wind + 4 * i, v)
  end
end

local function bindWind()
  local site = scan("wind")
  local tbl = u32(site + 0x43)
  windOriginal = {}
  for i = 0, WIND_STEPS - 1 do
    local v = u32(tbl + 4 * i)
    if v > 3 then fail("the wind table is not where expected") end
    windOriginal[i + 1] = v
  end
  A.wind = tbl
end

---------------------------------------------------------------------------------------
-- smoke
---------------------------------------------------------------------------------------

-- Fires are entities of type 9 in state 2; every half second they are gathered into fires of
-- neighbouring burning tiles (within 3 tiles). Each fire sends up puffs: more of them, bigger,
-- rising faster and living longer the more tiles burn, so a large fire has a thick, tall column.
local SMOKE             -- the puffs' slots
local FIRES             -- the fires that shimmer (templates.FIRE_MAX x 16 bytes; heat.fire)
local ENTITY_SIZE, ENTITY_FIRE, ENTITY_ACTIVE = 0xE8, 9, 2
local smokeFires = {}   -- { x, y (world px), n (burning tiles), carry (puffs owed) }
local smokeScan = nil   -- when the fires were last gathered
local smokeSlot = 0

local function bindFires()
  -- burning buildings smoke twice as much: the tiles' building layer, read from the tunneller
  -- update, else 0x9D850 after the logic layer (OpenSHC's TileMapState: BuildingLayer +0x2029B0,
  -- LogicLayer +0x165160; the same in both exes; Improved Tunnelers patches the tunneller update)
  local ok, site = pcall(scan, "buildings")
  if ok and u32(site + 0x8E3) & 0xFFFFFFFF == 0x450CB70F then
    A.buildings = u32(site + 0x8E7)
  else
    local ok2, layers = pcall(scan, "layers")
    if ok2 then
      A.buildings = u32(layers + 3) + 0x9D850
    else
      log(WARNING, "Map Weather: burning buildings smoke like other fires (their tile layer was not found)")
    end
  end
  local counter = u32(scan("fires") + 11)
  A.fires = counter - 0x10
  -- the entity array's length (3000, 6000 in Extreme)
  A.entityMax = u32(scan("entityMax") + 12)
  if A.entityMax < 3000 or A.entityMax > 20000 then fail("the entity array's length is not where expected") end
  local count = u32(A.fires + 4)
  if count > A.entityMax then
    A.fires = nil
    fail("the entities are not where expected")
  end
end

-- the world place (pixels of the normal view, on the view's axes) of a tile's top; kept per tile
-- until the next look for fires or a turn of the map (tilePlaces: x and y by tile, emptied again then)
local tilePlaces = { {}, {} }
local function tileWorld(t)
  local wx = tilePlaces[1][t]
  if wx then return wx, tilePlaces[2][t] end
  local O = ORIENT[u32(A.orientation)] or ORIENT[0]
  local x, y = tileX[t], tileY[t]
  local h = core.readByte(A.heights + t) & 0xFF
  wx = O.x + O.xd * (x - y) + O.xs * (x + y)
  local wy = O.y + O.yd * (x - y) + O.ys * (x + y) - s32(A.lift + 4 * h)
  tilePlaces[1][t], tilePlaces[2][t] = wx, wy
  return wx, wy
end

-- Does a fire on tile t still have something to burn: a building or a pitch ditch (tile flag 8)
-- on it or next to it? Flames left over once the building is gone die down without new smoke.
local function fueled(t)
  local b, logic = A.buildings, A.logic
  for dy = -400, 400, 400 do
    for dx = -1, 1 do
      local n = t + dy + dx
      if n >= 0 and n < TILES then
        if b and core.readSmallInteger(b + 2 * n) ~= 0 then return true end
        if logic and u32(logic + 4 * n) & 0x8 ~= 0 then return true end
      end
    end
  end
  return false
end

local function gatherFires()
  squarePlaces()
  tilePlaces = { {}, {} }
  local cells, list = {}, {}
  local count = math.min(A.entityMax, u32(A.fires + 4))
  -- in the map editor a fire entity may sit in another state than in a match (a save opened
  -- there): any but an empty one counts
  local editor = u32(A.gamemode) == 1
  for i = 1, count - 1 do
    local e = A.fires + 0x14 + i * ENTITY_SIZE
    local st = core.readInteger(e + 0x28)
    local kind, state = (st >> 16) & 0xFFFF, st & 0xFFFF
    if kind == ENTITY_FIRE and (state == ENTITY_ACTIVE or (editor and state ~= 0)) then
      local t = u32(e + 0x4C)
      if t < TILES and fueled(t) then
        local key = (tileY[t] // 3) * 200 + tileX[t] // 3
        local cell = cells[key]
        if not cell then
          cell = { key = key, tiles = {} }
          cells[key] = cell
          list[#list + 1] = cell
        end
        cell.tiles[#cell.tiles + 1] = t
      end
    end
  end
  -- neighbouring cells make one fire
  local seen, fires = {}, {}
  for _, cell in ipairs(list) do
    if not seen[cell] then
      local fire = { n = 0, x = 0, y = 0, tiles = {} }
      local stack = { cell }
      seen[cell] = true
      while #stack > 0 do
        local c = table.remove(stack)
        for _, t in ipairs(c.tiles) do
          local wx, wy = tileWorld(t)
          -- a burning building's tile counts twice
          local weight = 1
          if A.buildings and core.readSmallInteger(A.buildings + 2 * t) ~= 0 then weight = 2 end
          fire.x, fire.y, fire.n = fire.x + wx * weight, fire.y + wy * weight, fire.n + weight
          fire.tiles[#fire.tiles + 1] = t
          fire.weights = fire.weights or {}
          fire.weights[#fire.tiles] = weight
        end
        local cx, cy = c.key % 200, c.key // 200
        for dy = -1, 1 do
          for dx = -1, 1 do
            local o = cells[(cy + dy) * 200 + cx + dx]
            if o and not seen[o] then
              seen[o] = true
              stack[#stack + 1] = o
            end
          end
        end
      end
      fire.x, fire.y = fire.x / fire.n, fire.y / fire.n
      fire.whole = fire.n
      -- a fire wider than about 10 tiles smokes from each 8 x 8 tile patch of it on its own (the
      -- puffs where it burns, near the screen or not), with the whole fire's big, tall puffs
      local x0, x1, y0, y1 = 400, -1, 400, -1
      for _, t in ipairs(fire.tiles) do
        x0, x1 = math.min(x0, tileX[t]), math.max(x1, tileX[t])
        y0, y1 = math.min(y0, tileY[t]), math.max(y1, tileY[t])
      end
      if x1 - x0 > 9 or y1 - y0 > 9 then
        local patches, order = {}, {}
        for k, t in ipairs(fire.tiles) do
          local key = (tileY[t] // 8) * 100 + tileX[t] // 8
          local p = patches[key]
          if not p then
            p = { n = 0, x = 0, y = 0, tiles = {}, weights = {}, whole = fire.n }
            patches[key] = p
            order[#order + 1] = p
          end
          local w = fire.weights[k]
          local wx, wy = tileWorld(t)
          p.x, p.y, p.n = p.x + wx * w, p.y + wy * w, p.n + w
          p.tiles[#p.tiles + 1] = t
          p.weights[#p.tiles] = w
        end
        for _, p in ipairs(order) do
          p.x, p.y = p.x / p.n, p.y / p.n
          fires[#fires + 1] = p
        end
      else
        fires[#fires + 1] = fire
      end
    end
  end
  -- keep each fire's owed puffs and how long it has burnt from where it was before (the one
  -- that burnt longest when fires merge)
  -- (the old fires by 96 px cells, so each new one only looks at the old ones around it)
  local grid = {}
  for _, o in ipairs(smokeFires) do
    local key = (o.y // 96) * 100000 + o.x // 96
    local bucket = grid[key]
    if not bucket then
      bucket = {}
      grid[key] = bucket
    end
    bucket[#bucket + 1] = o
  end
  for _, f in ipairs(fires) do
    local cx, cy = f.x // 96, f.y // 96
    for dy = -1, 1 do
      for dx = -1, 1 do
        local bucket = grid[(cy + dy) * 100000 + cx + dx]
        if bucket then
          for _, o in ipairs(bucket) do
            if math.abs(o.x - f.x) < 96 and math.abs(o.y - f.y) < 96 and (not f.age or o.age > f.age) then
              f.carry, f.age, f.wasInView, f.known = o.carry, o.age, o.inView, true
            end
          end
        end
      end
    end
    f.carry = f.carry or rand()
    f.age = f.age or 0
    -- the running sum of the tiles' weights, to pick a puff's tile by halving
    local cum, sum = {}, 0
    for i = 1, #f.tiles do
      sum = sum + f.weights[i]
      cum[i] = sum
    end
    f.cum = cum
  end
  smokeFires = fires
end

-- A new puff of fire f; with age (0..1) one that has already lived that share of its life, risen,
-- drifted and grown as far (a column that was there before the map loaded).
-- A fire's smoke builds up while it burns: its heat rises from 0 to 1 over its first 60 s (game
-- time), and puffs then live longer (a taller column) and are thicker, so a short fire stays thin.
local function heat(f) return smooth(math.min(1, f.age / smokeKit.heatTime)) end

-- a fire's puffs: their life in seconds, start radius and rise (world px a second)
local function puffLife(f)
  return (5 + 2.5 * math.min(math.sqrt(f.whole or f.n), 6)) * W.smoke.height * (0.6 + 0.4 * heat(f))
end
local function puffRadius(f)
  local whole = math.sqrt(f.whole or f.n)
  return math.min(128, 9 + 3.5 * math.min(whole, 8) + 7 * math.max(0, whole - 8))
end
local function puffRise(f) return 16 + 4 * math.min(math.sqrt(f.whole or f.n), 6) end

-- How thick a fire's smoke is: the puffs it keeps alive cover its column (as wide as the fire and
-- its puffs, as tall as they rise in their life) as thickly as a one-tile fire's puffs cover its
-- own, and a bigger fire's up to 30 % thicker. So a burning building does not take all the
-- puffs: big fires get bigger puffs, not many more. Returns puffs a second, before its share.
local function columnArea(n, life, r0, rise)
  local width = 2 * r0 + 2 * (12 + 0.3 * r0) + 20 * (math.sqrt(n) - 1)
  return width * life * rise / (r0 * r0)
end
local function puffRate(f)
  local one = { n = 1, age = f.age }
  local life = puffLife(f)
  local k = columnArea(f.n, life, puffRadius(f), puffRise(f))
    / columnArea(1, puffLife(one), puffRadius(one), puffRise(one))
  local thicker = 1 + 0.3 * math.max(0, math.min(1, (math.sqrt(f.whole or f.n) - 1) / 6))
  -- (a huge fire's puffs are so big that it would need only a few: at least 0.3 x the square root
  -- of its tiles x a one-tile fire's, so it stays evenly covered)
  local base = W.smoke.rate * 1.35 * puffLife(one)
  return math.max(base * k * thicker, base * 0.3 * math.sqrt(f.n)) / life
end

-- A puff's opacity, so the column stays see-through: its puffs overlap about k deep (the puffs
-- alive x their mean area, 2.25 x the start radius as they grow, over the column), and each is
-- as opaque as makes k of them, at half cover on average (soft edges), add up to the column's
-- thickness: 1.3 x `alpha` (how opaque a big fire's column is at most; 0.45 at 0.35), 15 % less for small fires, times
-- the fire's build-up (15 % when it catches, full after 60 s);
-- at most 0.6 a puff.
local function puffAlpha(f)
  local r0, life = puffRadius(f), puffLife(f)
  local mean = 2.25 * r0
  local width = 2 * mean + 2 * (12 + 0.3 * r0) + 20 * (math.sqrt(f.n) - 1)
  local height = life * puffRise(f) + mean
  local alive = puffRate(f) * (f.share or 1) * life
  local k = alive * math.pi * mean * mean / (width * height)
  local dense = math.max(0, math.min(1, (math.sqrt(f.whole or f.n) - 1) / 6))
  local thick = math.min(0.85, 1.3 * W.smoke.alpha) * (0.85 + 0.15 * dense) * (0.15 + 0.85 * heat(f))
  return math.min(0.6, 2 * (1 - (1 - thick) ^ (1 / math.max(k, 1))))
end

-- each live puff's tile and that tile's world place when it rose (so it can follow a turn)
local puffBase = {}

-- A fire's puff numbers, worked out once per look for fires (they change only with its age and
-- share, slowly): life, start radius, rise, puffs a second and opacity.
smokeKit.fill = function(f)
  local c = { life = puffLife(f), radius = puffRadius(f), rise = puffRise(f), rate = puffRate(f),
    alpha = puffAlpha(f) }
  f.numbers = c
  return c
end

-- A fire's puffs rise from its burning tiles at random (a building's tile twice as often), so
-- smoke covers the whole fire; the more tiles burn, the bigger they are.
local function newPuff(f, age, t)
  local S2 = W.smoke
  local max = S2.max
  if t and t < smokeKit.fullUntil then return false end
  for _ = 1, max do
    smokeSlot = smokeSlot % max + 1
    local at = SMOKE + (smokeSlot - 1) * templates.SMOKE_SIZE
    if u32(at + 24) == 0 then
      local tile, weight = f.tiles[#f.tiles], f.weights[#f.tiles]
      local cum = f.cum
      if cum then
        local pick = rand() * cum[#cum]
        local lo, hi = 1, #cum
        while lo < hi do
          local mid = (lo + hi) // 2
          if cum[mid] > pick then hi = mid else lo = mid + 1 end
        end
        tile, weight = f.tiles[lo], f.weights[lo]
      else
        local pick = rand() * f.n
        for i, t2 in ipairs(f.tiles) do
          pick = pick - f.weights[i]
          if pick < 0 then
            tile, weight = t2, f.weights[i]
            break
          end
        end
      end
      local bx, by = tileWorld(tile)
      puffBase[smokeSlot] = { tile = tile, x = bx, y = by }
      -- a building burns from its roof
      if weight > 1 then by = by - 24 end
      -- a large fire's puffs are bigger (up to about 20 tiles across when grown) and denser, so
      -- the same number of puffs covers it
      local whole = math.sqrt(f.whole or f.n)
      local size = math.min(whole, 8)
      local big = math.max(0, math.min(1, (whole - 4) / 12))
      local c = f.numbers or smokeKit.fill(f)
      local r0 = c.radius
      local spread = 12 + r0 * 0.3
      local life = c.life * between(0.8, 1.2) * 1000
      local ms = (age or 0) * life
      local r = r0 * between(0.8, 1.2)
      local grow = r0 * between(2, 3) / life
      local rise = c.rise * between(0.8, 1.2) / 1000
      local drift = between(0.6, 1)
      local wind = s32(D + OFF.WIND) / 65536 * drift
      w32(at, fix(bx + between(-spread, spread) + wind * ms))
      w32(at + 4, fix(by - 12 + between(-spread, spread) * 0.5 - rise * ms))
      w32(at + 8, fix(r + grow * ms))
      -- grows to 3 to 4 times its start over its life
      w32(at + 12, fix(grow))
      w32(at + 16, fix(rise))
      w32(at + 20, math.floor(ms))
      w32(at + 32, fix(drift))
      -- so the column stays see-through (see puffAlpha)
      w32(at + 28, math.floor(c.alpha * 1024 + 0.5))
      w32(at + 24, math.floor(life))
      return true
    end
  end
  if t then smokeKit.fullUntil = t + 0.25 end
  return false
end

-- The map turned: every fire's place for the new orientation, and each puff moved with the tile
-- it rose from, keeping its offset (rise and drift stay up and sideways on the screen).
local smokeOrient
local function turnSmoke()
  tilePlaces = { {}, {} }
  for _, f in ipairs(smokeFires) do
    local x, y = 0, 0
    for i, t in ipairs(f.tiles) do
      local wx, wy = tileWorld(t)
      local weight = f.weights[i]
      x, y = x + wx * weight, y + wy * weight
    end
    f.x, f.y = x / f.n, y / f.n
  end
  for k = 1, W.smoke.max do
    local at = SMOKE + (k - 1) * templates.SMOKE_SIZE
    local base = puffBase[k]
    if u32(at + 24) ~= 0 then
      if base then
        local nx, ny = tileWorld(base.tile)
        w32(at, s32(at) + fix(nx - base.x))
        w32(at + 4, s32(at + 4) + fix(ny - base.y))
        base.x, base.y = nx, ny
      else
        w32(at + 24, 0)
      end
    end
  end
end

stepSmoke = function(t)
  local orient = u32(A.orientation)
  if smokeOrient and orient ~= smokeOrient then turnSmoke() end
  smokeOrient = orient
  if not smokeScan or t - smokeScan >= 0.5 or t < smokeScan then
    local first = smokeScan == nil
    smokeScan = t
    gatherFires()
    A.heatBlobs = nil
    -- each fire's share of the slots: what it wants (puffs a second x their life), scaled down
    -- together when all of them want more than there are; a fire that gets less makes up for
    -- it with thicker puffs
    -- only fires on or near the screen share the puffs (a column rises up to some 800 px above
    -- its fire, so fires below the screen count too); the rest get none, so a map full of fires
    -- does not spread the puffs where nobody looks
    local ze = u32(D + OFF.ZE) / 65536
    if ze < 0.05 then ze = 1 end
    local vx, vy = s32(D + OFF.VWX), s32(D + OFF.VWY)
    local vw, vh = u32(D + OFF.PW) / ze, u32(D + OFF.PH) / ze
    local want = 0
    for _, f in ipairs(smokeFires) do
      if first then f.age = smokeKit.heatTime end
      local reach = puffRadius(f) * 3 + 150
      f.inView = f.x > vx - reach and f.x < vx + vw + reach and f.y > vy - 200 and f.y < vy + vh + 900
      f.want = f.inView and puffRate(f) * puffLife(f) * 1.2 or 0
      want = want + f.want
    end
    local k = want > W.smoke.max * 0.9 and W.smoke.max * 0.9 / want or 1
    for _, f in ipairs(smokeFires) do
      f.share = f.inView and k or 0
      f.boost = math.min(2.5, 1 / k)
      smokeKit.fill(f)
    end
    smokeKit.fullUntil = -1
    -- the first look after a start or a load, or a fire that came into view: its column as it
    -- would be by now
    for _, f in ipairs(smokeFires) do
      if f.inView and (first or (f.known and not f.wasInView)) then
        for _ = 1, math.floor(f.numbers.rate * f.share * f.numbers.life) do
          if not newPuff(f, rand(), t) then break end
        end
      end
    end
  end
  if FIRES then
    -- the hot air over the fires: a small fire's centred above it, wider and stronger the more it
    -- burns; a larger one's over each 4 x 4 tile patch of its burning tiles, so all of a big fire
    -- shimmers; the biggest patches first when there are more than FIRE_MAX
    if not A.heatBlobs then
      local blobs = {}
      for _, f in ipairs(smokeFires) do
        if f.n <= 8 then
          blobs[#blobs + 1] = { f = f, x = f.x, y = f.y, n = f.n }
        else
          local patches, order = {}, {}
          for k, t in ipairs(f.tiles) do
            local key = (tileY[t] // 4) * 100 + tileX[t] // 4
            local p = patches[key]
            if not p then
              p = { f = f, x = 0, y = 0, n = 0 }
              patches[key] = p
              order[#order + 1] = p
            end
            local w = f.weights and f.weights[k] or 1
            local wx, wy = tileWorld(t)
            p.x, p.y, p.n = p.x + wx * w, p.y + wy * w, p.n + w
          end
          for _, p in ipairs(order) do
            p.x, p.y = p.x / p.n, p.y / p.n
            blobs[#blobs + 1] = p
          end
        end
      end
      table.sort(blobs, function(a, b) return a.n > b.n end)
      A.heatBlobs = blobs
    end
    local n = 0
    for _, b in ipairs(A.heatBlobs) do
      if n >= templates.FIRE_MAX then break end
      local size = math.min(math.sqrt(b.n), 8)
      local at = FIRES + n * 16
      w32(at, fix(b.x))
      w32(at + 4, fix(b.y - 20 - 6 * size))
      w32(at + 8, fix(math.min(220, 40 + 18 * size)))
      w32(at + 12, math.floor(255 * W.heat.fire * math.min(1, 0.4 + 0.6 * heat(b.f)) + 0.5))
      n = n + 1
    end
    w32(D + OFF.NFIRE, n)
  end
  local dt = S.smokeT and t - S.smokeT or 0
  S.smokeT = t
  if dt <= 0 or dt > 1 then return end
  -- in game time
  dt = dt * gameRate()
  for _, f in ipairs(smokeFires) do
    f.age = f.age + dt
    -- puffs a second: rate x (1 + 0.35 per tile), at most 12, times its share of the slots
    local c = f.numbers or smokeKit.fill(f)
    f.carry = f.carry + c.rate * (f.share or 1) * dt
    while f.carry >= 1 do
      f.carry = f.carry - 1
      if f.share == 0 or not newPuff(f, nil, t) then
        f.carry = f.carry % 1
        break
      end
    end
  end
end

clearSmoke = function()
  smokeFires, smokeScan, S.smokeT = {}, nil, nil
  A.heatBlobs = nil
  if FIRES then w32(D + OFF.NFIRE, 0) end
  puffBase = {}
  if SMOKE then
    for k = 1, W.smoke.max do w32(SMOKE + (k - 1) * templates.SMOKE_SIZE + 24, 0) end
  end
end

-- A smoke sprite as RGBA rows, at most 128 pixels a side (box-shrunk): PNG, or a 32-bit
-- uncompressed TGA. Returns w, h, and r, g, b, a tables indexed y * w + x.
local function loadSprite(path)
  local f = io.open(path, "rb")
  if not f then fail("cannot open " .. path) end
  local data = f:read("a")
  f:close()
  local w, h, px
  if data:sub(1, 8) == "\137PNG\r\n\26\n" then
    local png = require("png")
    local img = png.decodeBytes(data)
    w, h, px = img.width, img.height, png.pixels(img)
  else
    if #data < 18 then fail(path .. " is not a PNG or TGA file") end
    local idLength, colorMap, kind = data:byte(1, 3)
    local tw, th, bpp, desc = string.unpack("<I2I2BB", data, 13)
    if colorMap ~= 0 or kind ~= 2 or bpp ~= 32 then fail(path .. " must be a PNG or a 32-bit uncompressed TGA") end
    local first = 19 + idLength
    if #data < first + tw * th * 4 - 1 then fail(path .. " is cut short") end
    local topDown = desc & 0x20 ~= 0
    w, h = tw, th
    px = function(x, y)
      local at = first + ((topDown and y or th - 1 - y) * tw + x) * 4
      local b, g, r, a = data:byte(at, at + 3)
      return r, g, b, a
    end
  end
  -- shrink to at most 128 a side, averaging colour by alpha
  local k = math.max(1, math.ceil(math.max(w, h) / 128))
  local sw, sh = w // k, h // k
  if sw < 1 or sh < 1 then fail(path .. " is too small") end
  local R, G, B, A2 = {}, {}, {}, {}
  for y = 0, sh - 1 do
    for x = 0, sw - 1 do
      local sr, sg, sb, sa = 0, 0, 0, 0
      for yy = y * k, y * k + k - 1 do
        for xx = x * k, x * k + k - 1 do
          local r, g, b, a = px(xx, yy)
          sr, sg, sb, sa = sr + r * a, sg + g * a, sb + b * a, sa + a
        end
      end
      local i = y * sw + x
      if sa > 0 then R[i], G[i], B[i] = sr / sa, sg / sa, sb / sa else R[i], G[i], B[i] = 0, 0, 0 end
      A2[i] = sa / (k * k)
    end
  end
  return sw, sh, R, G, B, A2
end

-- The puffs' slots and their pictures at radius 1 to SMOKE_MAXR (2 r + 1 pixels a side): the
-- sprite shrunk to that size (each pixel averages the sprite pixels it covers, colour weighted
-- by alpha), or without one a soft disc of the smoke colour, coverage (1 - d^2)^2. One picture:
-- +0 coverage bytes (0..255), +4 its 565 colour words, +8 its 555 colour words.
local function installSmoke(values)
  SMOKE = core.allocate(W.smoke.max * templates.SMOKE_SIZE, true)
  local c = W.smoke.color
  local sw, sh, R, G, B, A2
  if W.smoke.sprite then
    local ok, a1, a2, a3, a4, a5, a6 = pcall(loadSprite, W.smoke.sprite)
    if ok then
      sw, sh, R, G, B, A2 = a1, a2, a3, a4, a5, a6
    else
      log(ERROR, "Map Weather: the smoke sprite is not used: " .. tostring(a1))
    end
  end
  local masks = core.allocate(4 * (templates.SMOKE_MAXR + 1), true)
  for r = 1, templates.SMOKE_MAXR do
    local n = 2 * r + 1
    local cover = core.allocate(n * n + 16, true)
    local c565 = core.allocate(2 * n * n + 32, true)
    local c555 = core.allocate(2 * n * n + 32, true)
    for y = 0, n - 1 do
      local arow, w1, w2 = {}, {}, {}
      for x = 0, n - 1 do
        local cr, cg, cb, ca
        if sw then
          -- the sprite pixels under this one
          local x0, x1 = x * sw // n, math.max(x * sw // n + 1, (x + 1) * sw // n)
          local y0, y1 = y * sh // n, math.max(y * sh // n + 1, (y + 1) * sh // n)
          local sr, sg, sb, sa, cnt = 0, 0, 0, 0, 0
          for yy = y0, y1 - 1 do
            for xx = x0, x1 - 1 do
              local i = yy * sw + xx
              local a = A2[i]
              sr, sg, sb, sa, cnt = sr + R[i] * a, sg + G[i] * a, sb + B[i] * a, sa + a, cnt + 1
            end
          end
          if sa > 0 then cr, cg, cb = sr / sa, sg / sa, sb / sa else cr, cg, cb = 0, 0, 0 end
          ca = sa / cnt
        else
          local dx, dy = (x - r) / (r + 0.5), (y - r) / (r + 0.5)
          local d2 = dx * dx + dy * dy
          cr, cg, cb = c[1], c[2], c[3]
          ca = d2 < 1 and 255 * (1 - d2) ^ 2 or 0
        end
        local ri, gi, bi = math.floor(cr + 0.5), math.floor(cg + 0.5), math.floor(cb + 0.5)
        arow[x + 1] = math.max(0, math.min(255, math.floor(ca + 0.5)))
        local v1 = ((ri >> 3) << 11) | ((gi >> 2) << 5) | (bi >> 3)
        local v2 = ((ri >> 3) << 10) | ((gi >> 3) << 5) | (bi >> 3)
        w1[2 * x + 1], w1[2 * x + 2] = v1 & 0xFF, v1 >> 8
        w2[2 * x + 1], w2[2 * x + 2] = v2 & 0xFF, v2 >> 8
      end
      core.writeBytes(cover + y * n, arow)
      core.writeBytes(c565 + 2 * y * n, w1)
      core.writeBytes(c555 + 2 * y * n, w2)
    end
    local m = core.allocate(12, true)
    w32(m, cover)
    w32(m + 4, c565)
    w32(m + 8, c555)
    w32(masks + 4 * r, m)
  end
  w32(masks, u32(masks + 4))
  values.SMOKE, values.NSMOKE, values.SMOKE_SIZE = SMOKE, W.smoke.max, templates.SMOKE_SIZE
  values.SMASKS, values.SMOKE_MAXR = masks, templates.SMOKE_MAXR
  values.SMOKE_BIGR = templates.SMOKE_BIGR
  values.SBUFC = core.allocate(SURF_W + 32, true)
  values.SBUFK = core.allocate(2 * SURF_W + 64, true)
  values.SMOKE_XK = blendConstants(c)
end

---------------------------------------------------------------------------------------
-- sounds
---------------------------------------------------------------------------------------

-- Each sound is one Miles sample of the game's own digital driver, looping its WAV file. Its
-- volume: the state's strength x `volume` x the zoom (`far` zoomed out to `near` zoomed in, between
-- the two `zoom` values) x the game's effects volume. While it is heard its loop count is kept
-- at 2 every step, so when the map is no longer drawn (the main menu) it stops within two loops.
local SAMPLE_PLAYING = 4
local SOUNDS = {}       -- by index: { image, size, handle, volume }
local miles             -- calls a Miles import: miles(import, a, b, c, d, e)
local soundSuffix

local function bindSound()
  local manager = u32(scan("soundManager") + 3)
  local volume, file = scan("soundVolume"), scan("soundFile")
  local status, alloc = scan("soundStatus"), scan("soundAlloc")
  scan("soundDriver")
  A.sound = {
    manager = manager, master = u32(volume + 0x30),
    setVolume = u32(volume + 0x5A), setLoops = u32(volume + 0x8B),
    setFile = u32(file + 0x3F), start = u32(file + 0x59),
    status = u32(status + 0x29), allocate = u32(alloc + 0x0F),
  }
  if A.sound.master > 0x10000 then fail("the effects volume is not where expected") end
  -- calls a stdcall import with up to five arguments: [ebp+8] the import slot, then the
  -- arguments; extra pushed arguments are dropped by restoring esp
  local stub = core.allocateCode({
    0x55, 0x8B, 0xEC,                   -- push ebp; mov ebp, esp
    0xFF, 0x75, 0x1C, 0xFF, 0x75, 0x18, 0xFF, 0x75, 0x14, 0xFF, 0x75, 0x10, 0xFF, 0x75, 0x0C,
    0x8B, 0x45, 0x08, 0xFF, 0x10,       -- mov eax, [ebp+8]; call [eax]
    0x8B, 0xE5, 0x5D, 0xC3,             -- mov esp, ebp; pop ebp; ret
  })
  miles = core.exposeCode(stub, 6, 0)
  soundSuffix = core.allocate(8, true)
  core.writeBytes(soundSuffix, { 0x2E, 0x77, 0x61, 0x76, 0 })    -- ".wav"
end

-- One of a sound's files, read into memory once; nil with one ERROR when it does not load.
local function loadSound(so, file)
  local f = io.open(file, "rb")
  if not f then
    log(ERROR, "Map Weather: sound " .. so.name .. " skips " .. file .. ": cannot open it")
    return nil
  end
  local data = f:read("a")
  f:close()
  if #data < 44 or data:sub(1, 4) ~= "RIFF" or data:sub(9, 12) ~= "WAVE" then
    log(ERROR, "Map Weather: sound " .. so.name .. " skips " .. file .. ": not a WAV file")
    return nil
  end
  -- its length in seconds: the data chunk over the byte rate
  local seconds, at = nil, 13
  local rate
  while at + 7 <= #data do
    local id, size = data:sub(at, at + 3), string.unpack("<I4", data, at + 4)
    if id == "fmt " then rate = string.unpack("<I4", data, at + 16) end
    if id == "data" then
      if rate and rate > 0 then seconds = size / rate end
      break
    end
    at = at + 8 + size + (size & 1)
  end
  local image = core.allocate(#data, true)
  local chunk = 4096
  for at2 = 1, #data, chunk do
    core.writeBytes(image + at2 - 1, { data:byte(at2, math.min(#data, at2 + chunk - 1)) })
  end
  return { image = image, size = #data, seconds = seconds or 5 }
end

-- How fast the day goes by: with the square root of the game speed (0.4 .. 2.5 x), so a night comes
-- sooner in a fast game but never flickers past.
function NIGHT.rate()
  return math.max(0.4, math.min(2.5, math.sqrt(gameRate())))
end

-- How far the night has fallen (NIGHT.level, 0 day .. 1 night), `gap` real seconds on. The clock runs
-- from the end of a night: dawn (+turn), daylight, dusk (+turn) up to the day's end, then the dark
-- (+length). Dusk waits while an army is on its way to the local player and a minute longer, but never
-- more than HOLD: in a match full of AI wars it would never come otherwise (nor by the battle music,
-- which in a skirmish follows the fighting on the whole map). NIGHT.sw (0 .. 1): the night switched on or off,
-- by the match's button or the editor's check box, eased over 1.5 seconds (`real`, paused or not).
NIGHT.HOLD = 180
function NIGHT.advance(gap, real)
  local e = experimental
  local inEditor = u32(A.gamemode) == 1
  local on = NIGHT.on
  if inEditor then on = NIGHT.ed end
  local to, sw = on and 1 or 0, NIGHT.sw
  if not sw then
    sw = to
  elseif sw < to then
    sw = math.min(to, sw + real / 1.5)
  else
    sw = math.max(to, sw - real / 1.5)
  end
  NIGHT.sw = sw
  if not e.cycle or inEditor then
    NIGHT.level = 1
    return
  end
  gap = gap * NIGHT.rate()
  local day = e.every - e.length
  local clock, dusk = NIGHT.clock or e.turn, day - e.turn
  if clock <= dusk then
    if A.players and attackCount() > 0 then
      NIGHT.fought = 60
    elseif NIGHT.fought then
      NIGHT.fought = NIGHT.fought - gap
      if NIGHT.fought <= 0 then NIGHT.fought = nil end
    end
  end
  to = clock + gap
  if clock <= dusk and to > dusk then
    local held = (NIGHT.held or 0) + gap
    if NIGHT.fought and held <= NIGHT.HOLD then
      NIGHT.held, to = held, dusk
    else
      NIGHT.held, NIGHT.fought = nil, nil
    end
  end
  if to >= e.every then to = to - e.every end
  NIGHT.clock = to
  NIGHT.level = to >= day and 1 or smooth(math.max(e.turn - to, to - dusk) / e.turn)
end

-- What the night button says under the mouse: on or off, and when the next change comes (in real
-- minutes at the game's speed now).
function NIGHT.words()
  local e = experimental
  if not NIGHT.on then return "Night off" end
  if not e.cycle then return "Night on" end
  local clock, day = NIGHT.clock or e.turn, e.every - e.length
  local function minutes(seconds)
    return string.format("%d min", math.max(1, math.ceil(seconds / NIGHT.rate() / 60)))
  end
  if clock >= day then return "Night on, dawn in " .. minutes(e.every - clock) end
  if clock > day - e.turn then return "Night on, it gets dark" end
  if NIGHT.fought and clock >= day - e.turn then return "Night on, dusk after the attack" end
  return "Night on, dusk in " .. minutes(day - e.turn - clock)
end

-- The night button of a match (editor.lua), once a step: made on the first one, a click turns the
-- night on or off for this match (a save keeps it, with Map Extensions).
function NIGHT.button()
  if not A.button then
    local ok, button, why = pcall(function()
      return require("editor").button({ core = core, D = D, OFF = OFF, u32 = u32, w32 = w32, s32 = s32,
        mouse = A.buttonMouse, colorMode = V.colorMode })
    end)
    if not ok or not button then
      A.buttonMouse = nil
      log(ERROR, "Map Weather: no night button in a match: " .. tostring(ok and why or button))
      return
    end
    A.button = button
  end
  A.buttonShown = true
  if A.button.update(NIGHT.on, NIGHT.words()) then
    NIGHT.on = not NIGHT.on
    A.button.update(NIGHT.on, NIGHT.words())
  end
end

-- The tints and the greying for the night's level now: all a share `q` / 256 of the way from the
-- picture as it is.
function NIGHT.tint(q)
  local n = W.night
  NIGHT.q = q
  local s = q / 256
  w32(D + OFF.NLEV, q)
  local function words(at, v)
    v = v & 0xFFFF
    for k = 0, 3 do w32(NIGHT.k + at + 4 * k, v | (v << 16)) end
  end
  words(256, math.floor(n.desaturate * 256 * s + 0.5))
  -- rounding: to the nearest shade near daylight, down at full night
  words(448, math.floor(128 * (1 - s) + 0.5))
  -- how much of a warm light water throws back red
  words(528, math.floor(32 * s + 0.5))
  -- blue, green, red: light - dark (at most 255, so (light - dark) x 128 fits a word), dark
  for ch, k in ipairs({ 3, 2, 1 }) do
    local dk = math.floor((1 + (n.dark[k] - 1) * s) * 256 + 0.5)
    local lt = math.floor((1 + (n.light[k] - 1) * s) * 256 + 0.5)
    words(16 * ch, math.max(-255, math.min(255, lt - dk)))
    words(16 * (ch + 3), dk)
  end
end

-- The minimap's darkening for the night's level `q` (0..256): a mask, a factor (0..65535) and half a
-- step of each colour, for the screen's pixel format. Blue goes down least.
function NIGHT.mini(q)
  local mode = u32(V.colorMode)
  if q == NIGHT.miniQ and mode == NIGHT.miniMode then return end
  NIGHT.miniQ, NIGHT.miniMode = q, mode
  local at, dark = NIGHT.map, experimental.mini * q / 256
  local function words(k, v)
    for lane = 0, 3 do w32(at + 16 * k + 4 * lane, v | (v << 16)) end
  end
  local masks = mode == 0x565 and { 0xF800, 0x07E0, 0x001F } or { 0x7C00, 0x03E0, 0x001F }
  local half = mode == 0x565 and { 0x0400, 0x0010, 0x0080 } or { 0x0200, 0x0010, 0x0080 }
  for k, share in ipairs({ 1.15, 1, 0.6 }) do
    words(k - 1, masks[k])
    words(k + 2, math.floor(65535 * math.max(0, 1 - share * dark) + 0.5))
    words(k + 5, half[k])
  end
  w32(at + 144, dark > 0 and 1 or 0)
end

-- Night (experimental): its constants each frame, and how much marsh lies round the view (for
-- sounds with terrain = "marsh"; looked at once a second). NIGHT.ready once it is installed.
function NIGHT.step()
  local n = W.night
  local O = ORIENT[A.orientation and u32(A.orientation) or 0] or ORIENT[0]
  w32(D + OFF.NCX, O.x)
  w32(D + OFF.NCY, O.y)
  w32(D + OFF.NKXD, O.xd // 8)
  w32(D + OFF.NKXS, O.xs // 8)
  w32(D + OFF.NKYD, O.yd // 8)
  w32(D + OFF.NKYS, O.ys // 8)
  local q = math.floor((NIGHT.level or 1) * (NIGHT.sw or 0) * experimental.strength * 256 + 0.5)
  w32(D + OFF.NON, q > 0 and 1 or 0)
  if q > 0 and q ~= NIGHT.q then NIGHT.tint(q) end
  if NIGHT.map then NIGHT.mini(q) end
  if q > 0 and NIGHT.list then NIGHT.pictures() end
  -- the shadow rays' steps (8 world px across the flat ground in 16 directions) in micro units x 256
  local o = A.orientation and u32(A.orientation) or 0
  if NIGHT.rayO ~= o then
    NIGHT.rayO = o
    local kxd, kxs, kyd, kys = O.xd / 8, O.xs / 8, O.yd / 8, O.ys / 8
    local det = kxd * kys - kxs * kyd
    -- an offset on the screen (world px) in the map's micro units, as the map is turned now
    local function micro(wx, wy)
      if det == 0 then return 0, 0 end
      local d = (kys * wx - kxs * wy) / det
      local sm = (kxd * wy - kyd * wx) / det
      return (d + sm) / 2, (sm - d) / 2
    end
    -- the mapped buildings' own lights: their places from the building's middle (tiles)
    for _, l in ipairs(NIGHT.own or {}) do
      local mx, my = micro(16 * (l.a - l.b), 8 * (l.a + l.b))
      w32(l.to, math.floor(mx + 0.5) & 0xFFFFFFFF)
      w32(l.to + 4, math.floor(my + 0.5) & 0xFFFFFFFF)
    end
    for k = 0, 15 do
      local a = k * math.pi / 8
      local mx, my = micro(8 * math.cos(a), 4 * math.sin(a))
      w32(D + OFF.NRAY + 8 * k, math.floor(mx * 256 + 0.5) & 0xFFFFFFFF)
      w32(D + OFF.NRAY + 8 * k + 4, math.floor(my * 256 + 0.5) & 0xFFFFFFFF)
    end
  end
  if NIGHT.set then return end
  NIGHT.set = true
  local function float(at, v) w32(at, string.unpack("<I4", string.pack("<f", v))) end
  -- the walls' Lambert: 0.7071 x 256 / (1 + wrap) and 256 x wrap / (1 + wrap), wrap 0.12
  -- (what stands upright faces a torch beside it better than the ground does: 1.4 x)
  float(D + OFF.NLK, 1.4 * 0.7071 * 256 / 1.12)
  float(D + OFF.NLWR, 256 * 0.12 / 1.12)
  float(D + OFF.NLK2, math.sqrt(2))
  w32(D + OFF.NRIM, math.floor(n.rim * 256 + 0.5))
  local function light(r, s, l)
    w32(D + r, math.floor(l.radius + 0.5))
    w32(D + s, math.floor(l.strength * 256 + 0.5))
  end
  light(OFF.NRU, OFF.NSU, n.torch)
  light(OFF.NRF, OFF.NSF, n.fire)
  light(OFF.NRB, OFF.NSB, n.brazier)
  light(OFF.NRG, OFF.NSA, n.arrow)
  light(OFF.NRS, OFF.NSS2, n.slave)
  light(OFF.NRE, OFF.NSE, n.engine)
  light(OFF.NRX, OFF.NSXS, n.burning)
  -- a burning arrow's light on the ground is gone 24 height units up
  w32(D + OFF.NKA, 11)
end

-- The files of buildings with a height map (night.models), each copied to memory as it is; only the
-- models' places in it are made addresses, and the models chained by building type. Returns how many.
function NIGHT.models(values)
  local function float(at, v) w32(at, string.unpack("<I4", string.pack("<f", v))) end
  local function block(n) return (core.allocate(n + 16, true) + 15) & ~15 end
  local SIZE, HEAD = templates.MODEL_SIZE, templates.MODEL_HEAD
  local types, last, count, most = nil, {}, 0, 0
  NIGHT.own = {}
  for _, path in ipairs(W.night.models) do
    local ok, err = pcall(function()
      local f = io.open(path, "rb")
      if not f then fail("cannot open it") end
      local data = f:read("a")
      f:close()
      if data:sub(1, 4) ~= "MWDM" or #data < HEAD then fail("not a file of models") end
      local version, n, size, rects = string.unpack("<I4I4I4I4", data, 5)
      if version ~= 2 then fail("made for another version of this module") end
      if size ~= #data or HEAD + n * SIZE > size then fail("cut short") end
      types = types or core.allocate(4 * 512, true)
      values.OVRECT = values.OVRECT or block(16 * 256)
      local at = block(size)
      core.writeString(at, data)
      -- where the game's animations over each building can draw
      for o = 0, 16 * 256 - 4, 4 do
        local v = string.unpack("<I4", data, rects + o + 1)
        if v ~= 0 then w32(values.OVRECT + o, v) end
      end
      for k = 0, n - 1 do
        local r = HEAD + k * SIZE
        local function field(o) return (string.unpack("<I4", data, r + o + 1)) end
        local kind = field(0)
        if kind < 1 or kind > 511 then fail("model " .. k + 1 .. " has no building") end
        for _, o in ipairs(templates.MODEL_PLACES) do
          local v = field(o)
          if v > 0 then w32(at + r + o, at + v) end
        end
        for l = 0, field(48) - 1 do
          local o = field(32) + 32 * l
          local a, b = string.unpack("<ff", data, o + 25)
          NIGHT.own[#NIGHT.own + 1] = { to = at + o, a = a, b = b }
        end
        w32(last[kind] and last[kind] + 40 or types + 4 * kind, at + r)
        last[kind] = at + r
        if field(16) & 128 ~= 0 and kind < 256 then
          core.writeByte(values.MANT + kind, (kind >= 40 and kind <= 44) and 2 or 1)
        end
        most = math.max(most, field(20))
        count = count + 1
      end
    end)
    if not ok then log(ERROR, "Map Weather: no height maps from " .. path .. ": " .. tostring(err)) end
  end
  if count == 0 then return 0 end
  local M = block(templates.DEPTH_SIZE)
  for name, o in pairs(templates.DEPTH) do values["M_" .. name] = M + o end
  local DO = templates.DEPTH
  -- each building's memory, then its worker's
  values.TYPEMOD, values.BREC = types, block(32 * 4000)
  -- a byte a building: its picture with the roof closed is shown
  values.BRF = block(2048)
  values.OVMAX, values.OVBUF = 8192, block(16 * 8192)
  values.INST_MAX, values.INSTS = templates.INST_MAX, block(32 * templates.INST_MAX)
  values.LIGHT_MAX, values.LIGHTS = templates.LIGHT_MAX, block(32 * templates.LIGHT_MAX)
  values.GLOW_MAX, values.GLIST = templates.GLOW_MAX, block(8 * templates.GLOW_MAX)
  values.POOL, values.POOLMEM = templates.POOL, block(templates.POOL)
  values.ACC, values.LITB = block(16 * most), block(4 * most)
  values.IXM, values.IYM = core.allocate(4 * SURF_W, true), core.allocate(4 * SURF_ROWS, true)
  values.DHOOK = core.allocate(16 * 2000, true)
  -- light summed (in 256ths) -> its share of the full light (0..128), softly full
  values.LITLUT = core.allocate(1024, true)
  local lut = {}
  for v = 0, 1023 do lut[v + 1] = math.floor(128 * (1 - math.exp(-2.6 * v / 256)) + 0.5) end
  core.writeBytes(values.LITLUT, lut)
  float(M + DO.KB, 1.5 / 255 / 65536)
  float(M + DO.KS, 1 / 1280)
  float(M + DO.K32, 1 / 32)
  float(M + DO.K16, 1 / 16)
  -- true lengths: a tile's side 22.63 px, a px of height 1.155
  float(M + DO.KT, 22.627)
  float(M + DO.KZ, 1.155)
  for k, v in ipairs({ 1, 1.15, 0.85, 0.15, 0.02, 12, 0.125, 256, 1023, 0.1 }) do
    for lane = 0, 3 do float(M + DO.C + 16 * (k - 1) + 4 * lane, v) end
  end
  return count
end

-- The files of small pictures with a height map (night.sprites; the first that can be read), copied to
-- memory as it is; NIGHT.pictures finds the pictures. Returns how many.
function NIGHT.sprites(values)
  local got = 0
  for _, path in ipairs(W.night.sprites) do
    local ok, err = pcall(function()
      if got > 0 then fail("only one such file is used") end
      local f = io.open(path, "rb")
      if not f then fail("cannot open it") end
      local data = f:read("a")
      f:close()
      if data:sub(1, 4) ~= "MWSP" or #data < 32 then fail("not a file of small pictures") end
      local version, n, size = string.unpack("<I4I4I4", data, 5)
      if version ~= 1 then fail("made for another version of this module") end
      if size ~= #data or 32 + 24 * n > size then fail("cut short") end
      if n > 6000 then fail("too many pictures") end
      values.SPRM = (core.allocate(size + 32, true) + 15) & ~15
      core.writeString(values.SPRM, data)
      values.SPRH = core.allocate(8 * 8192, true)
      values.SPK = (core.allocate(208, true) + 15) & ~15
      for k, v in pairs({ [0] = 1, [1] = 0xFC, [2] = 3, [3] = 4, [9] = 0xF8, [10] = 7, [11] = 4 }) do
        core.setMemory(values.SPK + 16 * k, v, 16)
      end
      local list = {}
      for k = 0, n - 1 do
        local gm, i, flags = string.unpack("<I2I2I2", data, 33 + 24 * k)
        list[k + 1] = { gm, i, flags & 1 ~= 0 and 0x200 or 0, values.SPRM + 32 + 24 * k }
      end
      NIGHT.list, NIGHT.hash = list, values.SPRH
      got = n
    end)
    if not ok then log(ERROR, "Map Weather: no small pictures from " .. path .. ": " .. tostring(err)) end
  end
  return got
end

-- the small pictures by the address of their data, once the game has loaded its pictures (and again
-- when it moved them)
function NIGHT.pictures()
  local list, P = NIGHT.list, A.pics
  local base = u32(P.PICBASE)
  if base == 0 then return end
  local one = list[1]
  local key = base + u32(P.PICOFF + 4 * (u32(A.firstpic + 4 * one[1]) + one[2]))
  if NIGHT.key == key then return end
  NIGHT.key = key
  core.setMemory(NIGHT.hash, 0, 8 * 8192)
  local used = {}
  for _, r in ipairs(list) do
    local first = u32(A.firstpic + 4 * r[1])
    if first > 0 then
      local at = (base + u32(P.PICOFF + 4 * (first + r[2])) + r[3]) & 0xFFFFFFFF
      local h = (at * 0x9E3779B1 & 0xFFFFFFFF) >> 19
      while used[h] and used[h] ~= at do h = (h + 1) & 8191 end
      if not used[h] then
        used[h] = at
        w32(NIGHT.hash + 8 * h, at)
        w32(NIGHT.hash + 8 * h + 4, r[4])
      end
    end
  end
end

function NIGHT.marsh(now)
  if NIGHT.marshAt and now - NIGHT.marshAt < 1 and now >= NIGHT.marshAt then return NIGHT.marshShare end
  NIGHT.marshAt = now
  NIGHT.marshShare = 0
  if not A.logic or not A.orientation then return 0 end
  local ze = u32(D + OFF.ZE)
  if ze < 0x1000 then return 0 end
  local O = ORIENT[u32(A.orientation)] or ORIENT[0]
  local wx = s32(D + OFF.VWX) + u32(D + OFF.PW) / 2 * 65536 / ze - O.x
  local wy = s32(D + OFF.VWY) + u32(D + OFF.PH) / 2 * 65536 / ze - O.y
  local det = O.xd * O.ys - O.xs * O.yd
  if det == 0 then return 0 end
  local d = (wx * O.ys - O.xs * wy) / det
  local sm = (O.xd * wy - O.yd * wx) / det
  local cx, cy = math.floor((sm + d) / 2), math.floor((sm - d) / 2)
  if not NIGHT.rows then
    NIGHT.rows = {}
    local t = 0
    for y = 0, SIDE - 1 do
      local n = y < SIDE // 2 and 2 * (y + 1) or 2 * (SIDE - y)
      local x0 = y < SIDE // 2 and SIDE // 2 - 1 - y or y - SIDE // 2
      NIGHT.rows[y] = { t, x0, n }
      t = t + n
    end
  end
  local hit, all = 0, 0
  for y = cy - 16, cy + 16, 2 do
    local row = NIGHT.rows[y]
    if row then
      for x = cx - 16, cx + 16, 2 do
        local k = x - row[2]
        if k >= 0 and k < row[3] then
          all = all + 1
          if u32(A.logic + 4 * (row[1] + k)) & MARSH ~= 0 then hit = hit + 1 end
        end
      end
    end
  end
  -- a fifth of the ground round the view in marsh is enough for the full sound
  if all > 0 then NIGHT.marshShare = math.min(1, 5 * hit / all) end
  return NIGHT.marshShare
end

local function soundZoom(so)
  local z = u32(V.zoom) / 65536
  if V.zoomedOut and u32(V.zoomedOut) ~= 0 and z >= 1 and u32(V.scale) == 0x10000 then z = z / 2 end
  if so.zoomHi <= so.zoomLo then return z >= so.zoomHi and so.near or so.far end
  local k = smooth((z - so.zoomLo) / (so.zoomHi - so.zoomLo))
  return so.far + (so.near - so.far) * k
end

-- Silent while the game is paused; QUIET (the main loop, once the map is not drawn) silences
-- them at once. A sound of one file loops it; of several, each run plays one file once and the
-- next run picks another at random.
local function setSampleVolume(d, v)
  if d.handle and d.volume ~= v then
    miles(A.sound.setVolume, d.handle, v, 0, 0, 0)
    d.volume = v
  end
end

quietSounds = function()
  if not A.sound then return end
  for _, d in pairs(SOUNDS) do
    for _, h in pairs(d.handles) do setSampleVolume(h, 0) end
  end
  if THUNDER then
    for _, h in pairs(THUNDER.handles) do setSampleVolume(h, 0) end
  end
end

stepSounds = function(c)
  local snd = A.sound
  local on = u32(snd.manager + 8) ~= 0 and not isPaused()
  local driver = u32(snd.manager + 4)
  local master = on and math.max(0, math.min(100, u32(snd.manager + snd.master))) / 100 or 0
  local now = u32(D + OFF.NOW) / 1000
  for k, so in ipairs(W.sounds) do
    local d = SOUNDS[k]
    if d then
      local v = c["a" .. k] * so.volume * soundZoom(so) * master * 127
      -- day sounds go quiet at night, night sounds only play then; marsh sounds near marsh
      local isNight = (NIGHT.level or 1) * (NIGHT.sw or 0)
      if so.time == "day" then v = v * (1 - isNight) elseif so.time == "night" then v = v * isNight end
      if so.terrain == "marsh" and v > 0 then v = v * NIGHT.marsh(now) end
      v = math.floor(v + 0.5)
      local multi = #d.clips > 1
      for slot = 1, multi and 2 or 1 do
        local h = d.handles[slot]
        if h and h.driver ~= driver then d.handles[slot] = nil end
      end
      if v > 0 and driver ~= 0 then
        local h = d.handles[d.cur]
        if not h then
          local handle = miles(snd.allocate, driver, 0, 0, 0, 0)
          if handle ~= 0 then
            h = { handle = handle, driver = driver }
            d.handles[d.cur] = h
          elseif multi and d.handles[3 - d.cur] then
            d.cur = 3 - d.cur
            h = d.handles[d.cur]
          elseif not d.warnedFirst then
            d.warnedFirst = true
            log(WARNING, "Map Weather: sound " .. so.name .. " found no free sample; it waits for one")
          end
        end
        if h then
          local playing = miles(snd.status, h.handle, 0, 0, 0, 0) == SAMPLE_PLAYING
          if not multi then
            -- one file: it loops
            if not playing then
              local clip = d.clips[1]
              miles(snd.setFile, h.handle, soundSuffix, clip.image, clip.size, 0)
              miles(snd.setVolume, h.handle, v, 0, 0, 0)
              miles(snd.setLoops, h.handle, 2, 0, 0, 0)
              miles(snd.start, h.handle, 0, 0, 0, 0)
              h.volume = v
            else
              miles(snd.setLoops, h.handle, 2, 0, 0, 0)
            end
          elseif not playing or now >= (d.ends or 0) - 0.3 or now < (d.started or 0) then
            -- several: the next file starts on the other sample 0.3 s before this one ends, so
            -- their soft ends overlap
            if playing then
              -- the other sample; without a free one the next file waits for this one to end
              local other = 3 - d.cur
              local h2 = d.handles[other]
              if not h2 then
                local handle = miles(snd.allocate, driver, 0, 0, 0, 0)
                if handle ~= 0 then
                  h2 = { handle = handle, driver = driver }
                  d.handles[other] = h2
                elseif not d.warned then
                  d.warned = true
                  log(WARNING, "Map Weather: sound " .. so.name .. " has no free sample for its second file; files play one after another")
                end
              end
              if h2 then d.cur = other end
              h = h2
            end
            if h then
              local n = #d.clips
              local pick = math.floor(rand() * n) + 1
              if pick == d.last then pick = pick % n + 1 end
              d.last = pick
              local clip = d.clips[pick]
              miles(snd.setFile, h.handle, soundSuffix, clip.image, clip.size, 0)
              miles(snd.setVolume, h.handle, v, 0, 0, 0)
              miles(snd.setLoops, h.handle, 1, 0, 0, 0)
              miles(snd.start, h.handle, 0, 0, 0, 0)
              h.volume = v
              d.started, d.ends = now, now + clip.seconds
            end
          end
        end
      end
      for slot = 1, 2 do
        if d.handles[slot] then setSampleVolume(d.handles[slot], v) end
      end
    end
  end
end

-- thunder: a flash's clap once its delay is over (one of up to two samples)
stepThunder = function(t)
  if not (S.thunderAt and t >= S.thunderAt) then return end
  S.thunderAt = nil
  -- no clap while the game is paused
  if isPaused() then return end
  local d, snd = THUNDER, A.sound
  if not (d and snd) or u32(snd.manager + 8) == 0 then return end
  local driver = u32(snd.manager + 4)
  if driver == 0 then return end
  local master = math.max(0, math.min(100, u32(snd.manager + snd.master))) / 100
  local v = math.floor(W.thunder.volume * S.thunderLoud * master * 127 + 0.5)
  if v <= 0 then return end
  for slot = 1, 2 do
    local h = d.handles[slot]
    if h and h.driver ~= driver then h = nil end
    if not h then
      local handle = miles(snd.allocate, driver, 0, 0, 0, 0)
      if handle ~= 0 then
        h = { handle = handle, driver = driver }
        d.handles[slot] = h
      end
    end
    if h and miles(snd.status, h.handle, 0, 0, 0, 0) ~= SAMPLE_PLAYING then
      local n = #d.clips
      local pick = n == 1 and 1 or math.floor(rand() * n) + 1
      if n > 1 and pick == d.last then pick = pick % n + 1 end
      d.last = pick
      local clip = d.clips[pick]
      miles(snd.setFile, h.handle, soundSuffix, clip.image, clip.size, 0)
      miles(snd.setVolume, h.handle, v, 0, 0, 0)
      miles(snd.setLoops, h.handle, 1, 0, 0, 0)
      miles(snd.start, h.handle, 0, 0, 0, 0)
      h.volume = v
      return
    end
  end
end

local function installSounds()
  local ok, err = pcall(bindSound)
  if ok and W.thunder then
    local clips = {}
    for _, file in ipairs(W.thunder.files) do clips[#clips + 1] = loadSound(W.thunder, file) end
    if #clips > 0 then THUNDER = { clips = clips, handles = {} } end
  end
  if not ok then
    A.sound = nil
    log(ERROR, "Map Weather: the sounds stay off: " .. tostring(err))
    return
  end
  for k, so in ipairs(W.sounds) do
    local clips = {}
    for _, file in ipairs(so.files) do clips[#clips + 1] = loadSound(so, file) end
    if #clips > 0 then
      SOUNDS[k] = { clips = clips, handles = {}, cur = 1 }
    else
      log(ERROR, "Map Weather: sound " .. so.name .. " stays off: none of its files loaded")
    end
  end
end

---------------------------------------------------------------------------------------
-- lens drops
---------------------------------------------------------------------------------------

local DROPS             -- the drops' slots (templates.DROP_SIZE each)
local BEADS, RUNS, TRAILS = {}, {}, {}  -- lens shapes: sitting and running drops by size, trails
local drops = {}        -- by slot: { kind = "bead" | "run" | "trail", r, ends, ... }

-- Packs a water shape: its pixels' heights (0..255) and places, each a dword: the height in the
-- top byte, the place in the low 24 bits (signed, in bytes of the height map from the middle:
-- dy x PITCH / 2 + dx), after the count and the box's half side.
local function packWater(list, box)
  local hp = V.pitch // 2
  local m = core.allocate(8 + 4 * #list, true)
  w32(m, #list)
  w32(m + 4, box)
  for k, e in ipairs(list) do
    w32(m + 8 + 4 * (k - 1), (e[3] << 24) | ((e[2] * hp + e[1]) & 0xFFFFFF))
  end
  return m
end

-- The water's height across a drop or a line, Heartfelt's smoothstep(.4, 0, d): 1 in the middle,
-- .3 at the rim (u = 1), nothing at u = 1.5625. Every drop, droplet and line adds its heights into
-- one height map; where the sum passes .3 there is water (smoothstep(.3, 1, sum)), so water that
-- touches merges into one body instead of being drawn twice.
local function waterAt(u) return smooth(1 - 0.64 * u) end

-- A water drop of size r on the lens: round, its top drawn out by `stretch` radii (a little for a
-- sitting drop, more for a running one), like the drops of BigWings' "Heartfelt" rain shader.
local function dropShape(r, stretch)
  local R = math.max(1, r * 0.75)
  local top = R * (1 + stretch)
  local taper = stretch / (1 + stretch) * 0.6
  local wi, up = math.ceil(R * 1.6) + 1, math.ceil(top * 1.6) + 1
  local box = math.min(templates.LENS_TW // 2 - 1, math.max(wi, up))
  local list = {}
  for dy = -up, wi do
    for dx = -wi, wi do
      local ny, wide
      if dy >= 0 then
        ny, wide = dy / R, 1
      else
        ny = dy / top
        wide = 1 - taper * math.min(1, -ny)
      end
      local v = math.floor(waterAt(math.sqrt((dx / wide / R) ^ 2 + ny * ny)) * 255 + 0.5)
      if v > 0 then list[#list + 1] = { dx, dy, v } end
    end
  end
  return packWater(list, box)
end

-- A piece of the line of water a running drop leaves, `width` pixels wide, 15 high around its
-- place and slanted by `shear` pixels across a pixel up. Pieces sit 8 pixels apart and fade up
-- and down in a triangle, so neighbours add up to one even line.
local TRAIL_SHEARS = 6  -- shears -1 .. 1 in steps of 1/6
local TRAIL_WIDE = 14   -- widest line piece
local function trailShape(width, shear)
  local half = width * 0.5 + 0.5
  local reach = math.ceil(math.abs(shear) * 8) + 1
  local side = math.ceil(half * 1.6) + reach
  local box = math.min(templates.LENS_TW // 2 - 1, math.max(side, 8))
  local list = {}
  for dy = -7, 7 do
    local cx = shear * -dy
    local weight = 1 - math.abs(dy) / 8
    for dx = -side, side do
      local v = math.floor(waterAt(math.abs(dx - cx) / half) * weight * 255 + 0.5)
      if v > 0 then list[#list + 1] = { dx, dy, v } end
    end
  end
  return packWater(list, box)
end

local function slotAt(slot) return DROPS + (slot - 1) * templates.DROP_SIZE end

-- strength change per ms that fades a drop in or out over `ms`
local function fadeRate(ms) return math.floor(0x100000 / ms + 0.5) end

-- A place for a new drop on a w x h area, preferring the edges: the middle of the screen stays
-- mostly clear, like a lens that the rain hits from the sides.
local function edgeSpot(x0, x1, y0, y1, w, h)
  local x, y
  for _ = 1, 6 do
    x, y = between(x0, x1), between(y0, y1)
    local nx, ny = (x / w - 0.5) * 2, (y / h - 0.5) * 2
    local e = math.max(math.abs(nx), math.abs(ny) * 0.9, math.sqrt(nx * nx + ny * ny) * 0.75)
    if rand() < 0.08 + 0.92 * smooth((e - 0.35) / 0.5) then break end
  end
  return x, y
end

local lastFree = 0
local function freeSlot()
  local max = W.lens.max
  for k = 1, max do
    local slot = (lastFree + k - 1) % max + 1
    if u32(slotAt(slot) + 12) == 0 then
      drops[slot] = nil
      lastFree = slot
      return slot
    end
  end
end

local function newDrop(slot, x, y, shape, fadeIn, d)
  local at = slotAt(slot)
  w32(at, fix(x))
  w32(at + 4, fix(y))
  w32(at + 8, 0)
  w32(at + 16, 0)
  w32(at + 20, fadeRate(fadeIn))
  w32(at + 12, shape)
  drops[slot] = d
end

-- a drop's radius in pixels
local function radius(d) return math.max(1, d.r * 0.75) end

-- A running drop: changes its pace and slant now and then (and sometimes stops for a moment),
-- meandering down, leaves a stream of water behind (now and then a small drop on it), wipes up
-- the drops it runs into (growing from the big ones), and loses a size every 50 pixels; too
-- small, it stops and dries up.
local function stepRunner(slot, d, at, t, spawns)
  local L = W.lens
  if t >= d.paceEnds then
    -- like Heartfelt's drops: a slow creep, then a quick dart down
    d.dart = not d.dart
    if d.dart then
      d.pace, d.paceEnds = between(2.2, 3.2), t + between(0.15, 0.35)
    else
      d.pace, d.paceEnds = between(0.15, 0.35), t + between(0.25, 0.7)
    end
    -- a new slant to drift along, mostly slight, now and then a sharper one
    d.veer = rand() < 0.2 and between(-0.25, 0.25) or between(-0.08, 0.08)
    local size = 0.6 + 0.4 * d.r / math.max(1, L.sizeHi)
    w32(at + 8, fix(d.speed * d.pace * size / 1000))
  end
  local x, y = s32(at) / 65536, s32(at + 4) / 65536
  -- it meanders: a wave across its path (a few pixels wide, every 15 to 35 pixels down) on a
  -- slowly drifting line
  if y - d.wobbleY >= 2 then
    d.baseX = (d.baseX or x) + (d.veer or 0) * (y - d.wobbleY)
    d.waveP = (d.waveP or rand() * 6.28) + (y - d.wobbleY) / d.wave * 6.283
    x = d.baseX + d.amp * math.sin(d.waveP + math.sin(d.waveP))
    w32(at, fix(x))
    d.wobbleY = y
  end
  local R = radius(d)
  for s2, o in pairs(drops) do
    if o.kind == "bead" then
      local bat = slotAt(s2)
      local bx, by = s32(bat) / 65536, s32(bat + 4) / 65536
      local rb = radius(o)
      if math.abs(bx - x) < R + rb * 0.7 and by - y > -rb and by - y < R * 1.2 + rb then
        w32(bat + 12, 0)
        drops[s2] = nil
        -- it gathers the drops in its path: their water adds up (a size once it has gathered
        -- as much as its own radius) and keeps it running farther
        d.soak = (d.soak or 0) + (o.fine and o.r * 0.6 or o.r)
        d.travel = math.max(0, d.travel - 20)
        if d.soak >= d.r * 0.75 and d.r < math.min(templates.LENS_MAX, L.sizeHi + 4) then
          d.soak = 0
          d.r = d.r + 1
          w32(at + 12, RUNS[d.r])
        end
      end
    end
  end
  -- a line of water behind it, like Heartfelt's trail: starting at the drop's middle, about as
  -- wide as its radius there, then narrowing steadily to nothing (in five to seven seconds) as
  -- the drop moves on; its pieces sit every 8 pixels down its path
  if not d.lineY then d.lineY, d.lineDry = y - 8, between(5, 7) end
  while y - d.lineY >= 8 do
    d.lineY = d.lineY + 8
    local ty = d.lineY - R * 0.3
    local wide = math.max(1, math.min(TRAIL_WIDE, math.floor(R * 0.95 + 0.5)))
    local px, py = d.pieceX or x, d.pieceY or ty - 8
    local sh = math.floor((px - x) / math.max(1, ty - py) * TRAIL_SHEARS + 0.5)
    sh = math.max(-TRAIL_SHEARS, math.min(TRAIL_SHEARS, sh))
    d.pieceX, d.pieceY = x, ty
    spawns[#spawns + 1] = { x, ty, TRAILS[wide][sh], 150,
      { kind = "trail", w = wide, sh = sh, ends = t + 0.35, dryStep = d.lineDry / wide } }
  end
  -- like Heartfelt: it leaves a line of droplets behind, about three radii apart and up to three
  -- quarters of its size, which shrink as they dry
  if y - d.trailY >= d.gap then
    local step = y - d.trailY
    d.trailY = y
    d.gap = math.max(5, R * between(2.5, 3.5))
    local r = math.max(2, math.min(templates.LENS_MAX, math.floor(d.r * between(0.5, 0.75) + 0.5)))
    spawns[#spawns + 1] = { x + between(-0.7, 0.7), y - R * 1.3 - r, BEADS[r], 120,
      { kind = "bead", fine = true, r = r, ends = t + between(0.3, 0.8), dryStep = between(4, 7) / r } }
    d.travel = d.travel + step
    if d.travel >= 120 then
      d.travel = 0
      d.r = d.r - 1
      if d.r < L.sizeLo * 0.6 then
        d.r = math.max(1, d.r)
        d.kind, d.ends = "bead", t + between(1, 3)
        w32(at + 8, 0)
        w32(at + 12, BEADS[d.r])
      else
        w32(at + 12, RUNS[d.r])
      end
    end
  end
end

-- New drops come at `rate` x strength a second, anywhere on the map area, mostly small; one that
-- lands on a sitting drop joins it (that one grows). A drop sits for its life, then a big one
-- (the upper half of the sizes) runs down at `slide` odds and the rest dry up; trails dry up
-- after their own short life.
stepDrops = function(t, strength)
  local L = W.lens
  local w, h = V.mapArea()
  local dt = S.dropT and t - S.dropT or 0
  S.dropT = t
  if dt <= 0 or dt > 1 then return end
  local spawns = {}
  local big = L.sizeLo + (L.sizeHi - L.sizeLo) * 0.5
  for slot, d in pairs(drops) do
    local at = slotAt(slot)
    if u32(at + 12) == 0 then
      drops[slot] = nil
    elseif d.kind == "run" then
      stepRunner(slot, d, at, t, spawns)
    elseif d.ends > 0 and t >= d.ends then
      if d.kind == "bead" and not d.fine and d.r >= big and rand() < L.slide then
        local y = s32(at + 4) / 65536
        d.kind, d.speed, d.paceEnds, d.wobbleY, d.trailY, d.travel = "run",
          between(L.speedLo, L.speedHi), t, y, y, 0
        d.baseX, d.amp, d.wave = s32(at) / 65536, between(-5, 5), between(180, 260)
        d.gap = 4
        w32(at + 12, RUNS[d.r])
      elseif d.fine and d.r > 2 then
        -- a small drop dries by shrinking a size at a time
        d.r = d.r - 1
        d.ends = t + (d.dryStep or 0.5)
        w32(at + 12, BEADS[d.r])
      elseif d.kind == "trail" and d.w and d.w > 1 then
        -- a line narrows as it dries
        d.w = d.w - 1
        d.ends = t + (d.dryStep or 1)
        w32(at + 12, TRAILS[d.w][d.sh or 0])
      elseif d.kind == "trail" and rand() < 0.15 then
        -- the old stream breaks into a bead here
        local r = math.max(2, math.min(6, (d.w or 2) // 2 + 1))
        d.kind, d.fine, d.r, d.ends = "bead", true, r, t + between(2, 5)
        w32(at + 12, BEADS[r])
      else
        d.ends = 0
        w32(at + 20, -fadeRate(d.kind == "trail" and 2500 or 1200))
      end
    end
  end
  for _, sp in ipairs(spawns) do
    local slot = freeSlot()
    if not slot then break end
    newDrop(slot, sp[1], sp[2], sp[3], sp[4], sp[5])
  end
  -- static droplets (Heartfelt's static layer): tiny ones (sizes 3..6) that pop up, sit, shrink
  -- as they dry and never run; they
  -- take at most two thirds of the slots, so the big drops always find room
  local nf = L.fine * strength * dt
  if nf > 0 then
    local fine = 0
    for _, d in pairs(drops) do if d.fine then fine = fine + 1 end end
    while nf > 0 and fine < L.max * 3 // 4 do
      if rand() < nf and w > 20 and h > 20 then
        local slot = freeSlot()
        if not slot then break end
        local r = 3 + math.floor(rand() ^ 2 * 3.99)
        local fx, fy = edgeSpot(8, w - 8, 8, h - 8, w, h)
        newDrop(slot, fx, fy, BEADS[r], 100,
          { kind = "bead", fine = true, r = r, ends = t + between(L.lifeHi, L.lifeHi * 3) })
        fine = fine + 1
      end
      nf = nf - 1
    end
  end
  local n = L.rate * strength * dt
  while n > 0 do
    if rand() < n then
      local r = math.floor(L.sizeLo + (L.sizeHi - L.sizeLo) * rand() ^ 1.6 + 0.5)
      local box = math.ceil(r * 0.75 * 1.8) + 3
      if w > 2 * box + 2 and h > 2 * box + 2 then
        local x, y = edgeSpot(box + 1, w - box - 1, box + 1, h * 0.85, w, h)
        local joined = false
        for s2, o in pairs(drops) do
          if o.kind == "bead" and o.ends > 0 and not o.fine then
            local bat = slotAt(s2)
            local dx, dy = s32(bat) / 65536 - x, s32(bat + 4) / 65536 - y
            local reach = radius(o) + r * 0.75
            if dx * dx + dy * dy < reach * reach then
              if o.r < L.sizeHi + 2 and o.r < templates.LENS_MAX then
                o.r = o.r + 1
                w32(bat + 12, BEADS[o.r])
              end
              o.ends = math.max(o.ends, t + between(L.lifeLo, L.lifeHi) * 0.5)
              joined = true
              break
            end
          end
        end
        if not joined then
          local slot = freeSlot()
          if not slot then break end
          if rand() < 0.15 then
            -- one already running in from above the screen's top edge, mostly near its sides
            x = edgeSpot(box + 1, w - box - 1, 0, 0, w, 1)
            r = math.floor(between(big, L.sizeHi) + 0.5)
            local rr = r * 0.75
            newDrop(slot, x, -rr * 2, RUNS[r], 200, { kind = "run", r = r, ends = 0, speed = between(L.speedLo, L.speedHi),
              paceEnds = t, wobbleY = -rr * 2, trailY = -rr * 2, travel = 0, baseX = x, amp = between(-5, 5),
              wave = between(180, 260), gap = 4 })
          else
            newDrop(slot, x, y, BEADS[r], 300, { kind = "bead", r = r, ends = t + between(L.lifeLo, L.lifeHi) })
          end
        end
      end
    end
    n = n - 1
  end
end

clearDrops = function()
  drops = {}
  S.dropT = nil
  if DROPS then
    for slot = 1, W.lens.max do w32(slotAt(slot) + 12, 0) end
  end
end

-- The heat shimmer's noise map: 256 x 256 entries of two signed bytes (sideways, up-down), each
-- smooth value noise that wraps at the map's edges: a lattice every 16 texels plus one every 8
-- at half weight, smoothstep between the lattice points, stretched to -127..127.
local function heatMap()
  local N = 256
  local function channel(seed)
    local state = seed
    local function r()
      state = (state * 1103515245 + 12345) % 2147483648
      return state / 2147483648 * 2 - 1
    end
    local out, lo, hi = {}, math.huge, -math.huge
    for _, oct in ipairs({ { 16, 1 }, { 8, 0.5 } }) do
      local step, w = oct[1], oct[2]
      local n = N // step
      local grid = {}
      for k = 0, n * n - 1 do grid[k] = r() end
      for y = 0, N - 1 do
        local gy, fy = y // step, smooth((y % step) / step)
        local y0, y1 = gy % n, (gy + 1) % n
        for x = 0, N - 1 do
          local gx, fx = x // step, smooth((x % step) / step)
          local x0, x1 = gx % n, (gx + 1) % n
          local top = grid[y0 * n + x0] + (grid[y0 * n + x1] - grid[y0 * n + x0]) * fx
          local bot = grid[y1 * n + x0] + (grid[y1 * n + x1] - grid[y1 * n + x0]) * fx
          local i = y * N + x
          out[i] = (out[i] or 0) + (top + (bot - top) * fy) * w
        end
      end
    end
    for i = 0, N * N - 1 do
      if out[i] < lo then lo = out[i] end
      if out[i] > hi then hi = out[i] end
    end
    local mid, half = (lo + hi) / 2, math.max(1e-6, (hi - lo) / 2)
    for i = 0, N * N - 1 do out[i] = math.floor((out[i] - mid) / half * 127 + 0.5) end
    return out
  end
  local dx, dy = channel(1234567), channel(7654321)
  local m = core.allocate(N * N * 2, true)
  local bytes = {}
  for i = 0, N * N - 1 do
    bytes[2 * i + 1] = dx[i] & 0xFF
    bytes[2 * i + 2] = dy[i] & 0xFF
  end
  core.writeBytes(m, bytes)
  return m
end

-- The drops' slots and lens shapes.
local function installLens()
  DROPS = core.allocate(W.lens.max * templates.DROP_SIZE, true)
  for r = 1, templates.LENS_MAX do
    BEADS[r] = dropShape(r, 0.15)
    RUNS[r] = dropShape(r, 0.45)
  end
  for w = 1, TRAIL_WIDE do
    TRAILS[w] = {}
    for k = -TRAIL_SHEARS, TRAIL_SHEARS do TRAILS[w][k] = trailShape(w, k / TRAIL_SHEARS) end
  end
end

-- The sheets' data; a sheet whose texture does not load is left out with one ERROR.
local function installSheets()
  for _, sh in ipairs(W.sheets) do
    local ok, tex, size, log2 = pcall(loadTexture, sh.image)
    if ok then
      sh.tex, sh.size, sh.log2 = tex, size, log2
      LIVE[#LIVE + 1] = sh
    else
      log(ERROR, "Map Weather: sheet " .. sh.name .. " is off: " .. tostring(tex))
    end
  end
  if #LIVE == 0 then return end
  SHEETS = core.allocate(#LIVE * templates.SHEET_SIZE, true)
  for slot, sh in ipairs(LIVE) do
    local at = SHEETS + (slot - 1) * templates.SHEET_SIZE
    w32(at, sh.tex)
    w32(at + 4, sh.size - 1)
    w32(at + 8, sh.log2)
    if sh.zoomFull then
      w32(at + 16, fix(sh.zoomNone))
      w32(at + 20, fix(1 / (sh.zoomFull - sh.zoomNone)))
    end
    w32(at + 24, fix(sh.depth / sh.texel))
    w32(at + 28, fix(1 / sh.texel))
    w32(at + 32, fix(sh.wind / sh.texel))
    -- px per 1/60 s to texels per ms
    w32(at + 36, fix(sh.driftX * 0.06 / sh.texel))
    w32(at + 40, fix(sh.driftY * 0.06 / sh.texel))
    local r, g, b = math.floor(sh.color[1]), math.floor(sh.color[2]), math.floor(sh.color[3])
    w32(at + 52, spread565(r, g, b))
    w32(at + 56, spread555(r, g, b))
    sh.xk = blendConstants(sh.color)
    w32(at + 60, sh.xk)
    sh.curve = core.allocate(64, true)
    local plain = {}
    for k = 0, 32 do plain[k + 1] = k end
    core.writeBytes(sh.curve, plain)
    w32(at + 68, sh.curve)
    -- a sheet that fades out zooming in is a layer the view sinks through just past that zoom
    if sh.zoomFull and sh.zoomNone > sh.zoomFull then
      w32(at + 72, fix(1 / (sh.zoomNone * 1.1 * sh.texel)))
    end
  end
end

-- A sheet with `cover` thickens by the state's `cover`: its thin parts come up toward full
-- (coverage^(1 / (1 + cover x state cover))) while its thickest stay as they are.
coverSheets = function(cover)
  for _, sh in ipairs(LIVE) do
    if sh.cover > 0 then
      local e = 1 / (1 + sh.cover * cover)
      local key = math.floor(e * 64 + 0.5)
      if sh.coverKey ~= key then
        sh.coverKey = key
        local curve = {}
        for k = 0, 32 do curve[k + 1] = math.floor(32 * (k / 32) ^ (key / 64) + 0.5) end
        core.writeBytes(sh.curve, curve)
      end
    end
  end
end

-- A sheet with `dark` takes the colour between `color` and `dark` by the state's `shade`.
shadeSheets = function(shade)
  for slot, sh in ipairs(LIVE) do
    if sh.dark then
      local col = {}
      for k = 1, 3 do col[k] = sh.color[k] + (sh.dark[k] - sh.color[k]) * shade end
      local r, g, b = math.floor(col[1]), math.floor(col[2]), math.floor(col[3])
      local key = (r >> 3) * 4096 + (g >> 2) * 32 + (b >> 3)
      if sh.shadeKey ~= key then
        sh.shadeKey = key
        local at = SHEETS + (slot - 1) * templates.SHEET_SIZE
        writeBlend(sh.xk, col)
        w32(at + 52, spread565(r, g, b))
        w32(at + 56, spread555(r, g, b))
      end
    end
  end
end

local function install()
  -- find everything first; nothing is patched before all of it was found
  local render = modules["map-render"]
  local music = scan("music")
  A.gamemode = u32(music + 1)
  local timeProvider = modules.timeprovider ~= nil
  if timeProvider then log(INFO, "Map Weather: Time Provider runs the game ticks; the particles follow the game speed setting") end
  local found, err = pcall(bindSpeed, timeProvider)
  if not found then log(ERROR, "Map Weather: the particles ignore the game speed: " .. tostring(err)) end
  -- the signals a weather uses; one that is not found stays at level 0
  local uses = {}
  for _, sig in ipairs(W.signals) do uses[sig] = true end
  if #W.attacks > 0 or uses.attacks then
    local ok, err = pcall(bindAttacks)
    if not ok then log(ERROR, "Map Weather: attack pressure is off: " .. tostring(err)) end
  end
  if uses.battle then
    local ok, err = pcall(bindBattle, music)
    if not ok then
      LEVEL.battle = function() return 0 end
      log(ERROR, "Map Weather: the battle music signal is off: " .. tostring(err))
    end
  end
  if uses.fires then
    local ok, at = pcall(scan, "fires")
    if ok then
      A.fireCount = u32(at + 11)
    else
      LEVEL.fires = function() return 0 end
      log(ERROR, "Map Weather: the fires signal is off: " .. tostring(at))
    end
  end

  -- memory
  D = core.allocate(templates.DATA_SIZE, true)
  core.writeInteger(D + templates.OFF.EPK, 0x02000200)   -- the mark of what is drawn on a building with a height map
  PARTS = core.allocate(W.max * templates.PART_SIZE, true)
  local sine = core.allocate(256 * 4, true)
  for k = 0, 255 do w32(sine + 4 * k, fix(math.sin(2 * math.pi * k / 256))) end

  -- the particles' blend: T.row's 256 steps (`blend = "dither"`) or 32 (`blend = "plain"`)
  local full = W.blend == "dither" and 256 or 32
  local lcolor, depth, steady = false, false, false
  for _, l in ipairs(W.layers) do
    if l.color then lcolor = true end
    if l.depth > 0 then depth = true end
    if l.steady then steady = true end
  end
  local xk = blendConstants(W.color, full)
  local r, g, b = math.floor(W.color[1]), math.floor(W.color[2]), math.floor(W.color[3])
  w32(D + OFF.C565, spread565(r, g, b))
  w32(D + OFF.C555, spread555(r, g, b))
  w32(D + OFF.NLAYERS, #W.layers)
  w32(D + OFF.RNG, 0x9E3779B9)
  w32(D + OFF.SPD, 0x10000)
  w32(D + OFF.GSPD, 0x10000)
  -- the blend's dither: an ordered 4 x 4 pattern, four rows of eight words (0..255)
  local bayer = { { 0, 8, 2, 10 }, { 12, 4, 14, 6 }, { 3, 11, 1, 9 }, { 15, 7, 13, 5 } }
  for row = 0, 3 do
    for lane = 0, 7 do
      core.writeSmallInteger(D + OFF.DITH + 16 * row + 2 * lane, bayer[row + 1][lane % 4 + 1] * 16 + 8)
    end
  end
  local total = 0
  for _, l in ipairs(W.layers) do total = total + l.share end
  local cum, cover = 0, 0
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
    local wide, strong = 1, 1
    if l.stretch >= templates.STREAK.from and W.draw ~= "map" then wide, strong = templates.STREAK.size, templates.STREAK.alpha end
    w32(L + 24, math.floor(math.min(1, l.alpha * strong) * 1024 + 0.5))
    w32(L + 32, fix(l.sizeLo * wide))
    w32(L + 36, fix((l.sizeHi - l.sizeLo) * wide))
    cover = cover + (total > 0 and l.share / total or 1 / #W.layers) * wide * wide
    -- its colour's blend constants and spread (the particles' colour unless it has its own)
    local c = l.color or W.color
    w32(L + 40, l.color and blendConstants(l.color, full) or xk)
    w32(L + 44, spread565(math.floor(c[1]), math.floor(c[2]), math.floor(c[3])))
    w32(L + 48, spread555(math.floor(c[1]), math.floor(c[2]), math.floor(c[3])))
    -- depth: the share of its particles hidden at the bottom of the screen (none at the top)
    w32(L + 52, math.floor(l.depth * 65536 + 0.5))
    w32(L + 56, l.steady and 1 or 0)
  end
  -- the mean share depth hides: more particles make up for it
  local hidden = 0
  for _, l in ipairs(W.layers) do hidden = hidden + (total > 0 and l.share / total or 0) * l.depth / 2 end
  -- (and wider streaks are fewer)
  W.depthBoost = 1 / (1 - hidden) / cover
  -- haze: faint fog over the top of the screen in states that set it
  for _, st in ipairs(W.states) do if st.haze > 0 then W.haze = true end end

  local pad = utils.createLuaFunctionWrapper(function(registers)
    safeStep()
    return registers
  end)
  -- one fully covered pixel (the core of a particle drawn smaller than at 100 %)
  local corePixel = core.allocate(33, true)
  w32(corePixel, 1)
  w32(corePixel + 4, 1)
  w32(corePixel + 8, 32)
  core.writeBytes(corePixel + 24, { 32 })
  -- an older Map Render has no zoom anchor: the middle
  local noAnchor = core.allocate(4, true)
  w32(noAnchor, 0xFFFFFFFF)
  -- without the pause site the weather never pauses
  local noPause = core.allocate(4, true)
  local quiet = utils.createLuaFunctionWrapper(function(registers)
    pcall(quietSounds)
    return registers
  end)
  local map = W.draw == "map"
  local values = {
    MAPDRAW = map and 1 or 0, DITHER = W.blend == "dither" and 1 or 0, FLY = map and 0 or 1,
    FREEZE = W.pause == "wait" and 1 or 0, WINDY = W.windTurn == "round" and 1 or 0,
    LCOLOR = lcolor and 1 or 0, SLANT = W.slant and 1 or 0, DEPTH = depth and 1 or 0, STEADY = steady and 1 or 0,
    GAMEMODE = A.gamemode, TIMEGET = V.timeGetTime, RESX = V.resX, RESY = V.resY,
    HUDFLAG = V.menuBar, SURFPTR = V.surface, CAMX = V.camX, CAMY = V.camY,
    VIEWX = V.viewX, VIEWY = V.viewY, ZOOMOUT = V.zoomedOut,
    COLORMODE = V.colorMode, PITCH = V.pitch, SCALE = V.scale, ZOOM = V.zoom, SMOOTH = V.smooth,
    ANCHORX = V.anchorX or noAnchor, ANCHORY = V.anchorY or noAnchor,
    PAUSED = A.paused or noPause, QUIET = quiet,
    SURF_W = SURF_W, SURF_ROWS = SURF_ROWS,
    PARTS = PARTS, PARTS_DW = W.max * templates.PART_SIZE // 4, SINE = sine, PAD = pad,
    WDATA = D, DATA_DW = templates.DATA_SIZE // 4, SAVE_D = core.allocate(templates.DATA_SIZE, true),
    SAVE_PARTS = core.allocate(W.max * templates.PART_SIZE, true), SWAPS = core.allocate(4, true),
    SWAP_D = core.allocate(templates.DATA_SIZE, true), PBASE = core.allocate(4, true),
    LAYER_SIZE = templates.LAYER_SIZE, MASK_MAX = templates.MASK_MAX, LIFE = templates.LIFE,
    CORE = corePixel, STORM = W.storm and 1 or 0, X565 = xk, X555 = xk + 0x100,
    NSHEETS = 0, LIGHTNING = W.flash and 1 or 0, DRAW_SHEETS = 0, DRAW_FLASH = 0,
    SHEET_SIZE = templates.SHEET_SIZE, SHEET_BAND = templates.SHEET_BAND, FLASH_STEPS = templates.FLASH_STEPS, ZEROROW = 0, FROW = 0,
    FIELD_W = templates.FIELD_W, FIELD_H = templates.FIELD_H, FIELD_DOWN = -templates.FIELD_TOP,
    FIELD_SHIFT_X = templates.FIELD_SHIFT_X, FIELD_SHIFT_Y = templates.FIELD_SHIFT_Y,
    NDROPS = 0, DRAW_LENS = 0, HEAT_ON = W.heat and 1 or 0, DRAW_HEAT = 0, DROP_SIZE = templates.DROP_SIZE, LENS_TW = templates.LENS_TW,
  }
  installSheets()
  -- the map's orientation, so the frame a turn shows gets a step at once (sheets follow turns)
  if #LIVE > 0 and not A.orientation then
    local okO, at = pcall(scan, "orientation")
    if okO and at then A.orientation = u32(at + 1) end
  end
  values.ORIENTATION = A.orientation or 0
  values.TURN = (#LIVE > 0 and A.orientation) and 1 or 0
  if #W.sounds > 0 or W.thunder then installSounds() end
  values.NSMOKE, values.DRAW_SMOKE = 0, 0
  if W.smoke then
    local ok, err = pcall(function()
      bindFires()
      if not A.heights then bindTerrain() end
    end)
    if ok then
      installSmoke(values)
    else
      A.fires = nil
      log(ERROR, "Map Weather: the smoke stays off: " .. tostring(err))
    end
  end
  if W.trees then
    local ok, err = pcall(bindWind)
    if not ok then log(ERROR, "Map Weather: the trees keep the game's wind: " .. tostring(err)) end
  end
  if W.terrain and #LIVE > 0 then
    local ok, err = pcall(bindTerrain)
    if not ok then log(ERROR, "Map Weather: the sheets ignore the terrain: " .. tostring(err)) end
    values.ZEROROW = core.allocate(templates.FIELD_W + 16, true)
    -- the field row blended for the screen row, a zero on each side
    values.FROW = core.allocate(templates.FIELD_W + 32, true)
  end
  -- night (experimental): needs the entities, the terrain heights and the units; drawn in a match
  -- with the setting on, and in the map editor while its test panel's check box is on
  values.NIGHT_ON, values.DRAW_NIGHT = 0, 0
  if experimental.night or experimental.button then
    local ok, err = pcall(function()
      local had = A.fires
      if not had then bindFires() end
      NIGHT.ents = A.fires
      -- without smoke the fires stay unwatched
      if not had and not W.smoke then A.fires = nil end
      if not A.heights then bindTerrain() end
      A.units = u32(scan("units") + 6)
      A.unitMax = u32(scan("unitMax") + 2)
      if A.unitMax < 2500 or A.unitMax > 20000 then fail("the unit array's length is not where expected") end
      A.blit = scan("blit")
      A.bldArray = u32(scan("bldArray") + 3) - 0xD2
      local flat = scan("flat")
      A.flat1, A.flat2 = u32(flat + 2), u32(flat + 10)
      A.liveh = u32(scan("liveh") + 9)
      A.bidmap = u32(scan("bidmap") + 4)
      A.tilecall = scan("tilecall") + 5
      if A.tilecall + core.readInteger(A.tilecall - 4) ~= A.blit then fail("renderMap's tile call is not where expected") end
      if core.readInteger(A.blit + 0x1A) ~= 0x00147D83 or core.readSmallInteger(A.blit + 0x1E) & 0xFFFF ~= 0x057F then
        fail("the picture routine is already changed")
      end
      -- the tiles' tops and sides, drawn by routines of their own
      -- (another module may have put a jump in place of the call for the tops, to code that makes the
      -- call itself: Improved Tunnelers' marks; then that call is the one to take)
      local top, side = scan("walltop") - 5, scan("wallside")
      local topcall = top
      if core.readByte(top) & 0xFF == 0xE9 then topcall = (top + 5 + core.readInteger(top + 1)) & 0xFFFFFFFF end
      local function target(a)
        if core.readByte(a) & 0xFF ~= 0xE8 then fail("a call for the tiles' tops or sides is not where expected") end
        return (a + 5 + core.readInteger(a + 1)) & 0xFFFFFFFF
      end
      A.walls = { G_Y = u32(top + 10), G_LIFT = u32(top + 16), G_X = u32(top + 22), G_DY = u32(top + 28),
        G_COLS = u32(side + 25), G_SIDE = u32(scan("wallrows") + 22), TOPDRAW = target(topcall),
        SIDEDRAW1 = target(side + 0x40), SIDEDRAW2 = target(side + 0xD3), SIDEDRAWF = target(side + 0xEE) }
      A.wallcalls = { { topcall, 0 }, { side + 0x40, 5 }, { side + 0xEE, 20 }, { side + 0xD3, 10 }, { side + 0xE7, 10 } }
      -- (the one under a building may already go through another module's code outside the game's:
      -- Interface and Visual Fixes' tower doors; the night calls that then)
      if target(side + 0xE7) ~= A.walls.SIDEDRAW2 then
        fail("the calls for the tiles' sides differ")
      end
      -- the picture being drawn, the pictures' places from the pictures' memory, each .gm1's first
      local td, tree = A.walls.TOPDRAW, scan("treecall")
      if core.readByte(td + 0x32) & 0xFF ~= 0xA1 or core.readInteger(td + 0x37) & 0xFFFFFF ~= 0x850C8B
        or core.readSmallInteger(td + 0x3E) & 0xFFFF ~= 0x0D03 or core.readInteger(tree + 0x15) & 0xFFFFFF ~= 0x850C8B then
        fail("the pictures' tables are not where expected")
      end
      A.pics = { GMPIC = u32(td + 0x33), PICOFF = u32(td + 0x3A), PICBASE = u32(td + 0x40) }
      A.firstpic, A.tree, A.pics.ANIMBLIT = u32(tree + 0x18), tree + 0xA4, target(tree + 0xA4)
    end)
    if ok then
      NIGHT.ready, NIGHT.on, NIGHT.ed = true, experimental.night, experimental.night
      -- the armies on their way to the player hold back the dusk
      if experimental.cycle and (experimental.night or experimental.button) then
        local fine, why = pcall(function()
          if not A.players then bindAttacks() end
        end)
        if not fine then log(ERROR, "Map Weather: a night may fall during an attack: " .. tostring(why)) end
      end
      -- the light map (a word a cell of 8 x 8 pixels), one blended row of it, the falloff by
      -- (distance / radius)^2 in 64ths (0..256), and the tints (16-byte aligned)
      values.LMAP = core.allocate(2 * (SURF_W // 8 + 16) * (SURF_ROWS // 8 + 72) + 64, true)
      values.LROW = core.allocate(2 * (SURF_W // 8 + 16) + 64, true)
      values.FMAP = core.allocate(2 * (SURF_W // 8 + 16) * (SURF_ROWS // 8 + 72) + 64, true)
      values.FLYMAP = core.allocate(2 * (SURF_W // 8 + 16) * (SURF_ROWS // 8 + 72) + 64, true)
      -- the wall maps (left facing, right facing, round, facing the view), one block, then those of
      -- the lights standing up on a structure
      values.NMSZ = 2 * (SURF_W // 8 + 16) * (SURF_ROWS // 8 + 72) + 64
      values.LMAPL = core.allocate(12 * values.NMSZ, true)
      -- the light heights (a word a cell, screen px): the top map's (over the map's zero), the wall
      -- maps' (over the light's ground), the ground map's (over the map's zero), at + 5 the wall maps'
      -- of the lights up on a structure, at + 9 those of the lights on other ground and + 10 that ground
      values.HMAP = core.allocate(11 * values.NMSZ, true)
      -- the top map: lights up on a structure, for what lies flat about as high
      values.TOPMAP = core.allocate(values.NMSZ, true)
      -- each tile's piece height (px over its tile, 0..255) as the game drew it: written this
      -- frame, read by the rays (the last drawn frame's), swapped when the map is drawn
      local toh = core.allocate(2 * TILES + 64, true)
      w32(D + templates.OFF.TOHW, toh)
      w32(D + templates.OFF.TOHR, toh + TILES + 32)
      -- the direction (0..15) of an offset (x, y) scaled to -16..16 each, 33 x 33
      values.ANG = core.allocate(33 * 33, true)
      for iy = 0, 32 do
        local row = {}
        for ix = 0, 32 do
          -- the ray before it << 4 | how far toward the next, in 16ths
          row[ix + 1] = math.floor(math.atan(iy - 16, ix - 16) / (math.pi / 8) * 16) % 256
        end
        core.writeBytes(values.ANG + 33 * iy, row)
      end
      -- the tile rows: index - x, first x, last x (the 80400 tiles' diamond)
      values.ROWT = core.allocate(400 * 12, true)
      do
        local first = 0
        for y = 0, 399 do
          local x0, x1 = 199 - y, 200 + y
          if y >= 200 then x0, x1 = y - 200, 599 - y end
          w32(values.ROWT + 12 * y, (first - x0) & 0xFFFFFFFF)
          w32(values.ROWT + 12 * y + 4, x0)
          w32(values.ROWT + 12 * y + 8, x1)
          first = first + x1 - x0 + 1
        end
      end
      -- brightest right at the light, half at 0.42 of the radius, then a long soft end
      values.FALL = core.allocate(4 * 65, true)
      for q = 0, 64 do
        local f = (1 - q / 64) ^ 2 / (1 + 2 * q / 64)
        w32(values.FALL + 4 * q, math.floor(256 * f + 0.5))
      end
      -- the tags (a word a map picture pixel), what of them holds (a byte each), the picture column
      -- under each screen column
      values.TAGS = core.allocate(2 * SURF_W * SURF_ROWS + 64, true)
      values.OBJ = core.allocate(SURF_W * SURF_ROWS + 80, true) + 16
      values.XMAP = core.allocate(4 * (SURF_W + 16), true)
      -- what every colour (16 bits) becomes at night without any light
      values.NLUT = core.allocate(2 * 0x10000, true)
      -- where the wall maps have light (T.nightMath)
      values.NV = (core.allocate(448 + 16, true) + 15) & ~15
      values.NCNT = core.allocate(values.NMSZ + 4 * (SURF_W // 8 + 64), true)
      -- a byte a picture pixel: the light of a building with a height map, or the height / 2 of what
      -- lies flat up high (from the view's corner; a tile may begin left of it)
      values.MLIT = core.allocate(SURF_W * SURF_ROWS + 4096 + 96, true) + 4096
      -- the units' lights by type (T.night's nt_carry): 0 now and then a torch; 1 none: animals,
      -- riders (knights, horse archers), assassins, siege tents, the ghost; 2 slaves, 3 fire throwers
      -- and fire eaters; 4 siege engines, while manned; 5 burning people and animals
      values.NTYPES = core.allocate(80, true)
      for kind, list in pairs({ { 9, 28, 43, 44, 45, 46, 47, 48, 49, 50, 51, 52, 54, 62, 67, 73, 74 },
        { 71 }, { 66, 76 }, { 39, 40, 41, 58, 59, 60, 61, 77 }, { 2, 68, 69 } }) do
        for _, t in ipairs(list) do core.writeByte(values.NTYPES + t, kind) end
      end
      -- each unit: a torch by its number (one in experimental.torches), or as the one of a group without
      -- any, how far it is lit; the cells of 8 x 8 tiles (with an edge): when a torch was there last, the
      -- number of one held for the group and when
      values.NTNAT, values.NTHOLD = core.allocate(A.unitMax + 1, true), core.allocate(A.unitMax + 1, true)
      values.NTLEV, values.NTCELL = core.allocate(A.unitMax + 1, true), core.allocate(16 * 64 * 53, true)
      do
        local nat = {}
        for u = 0, A.unitMax do
          nat[u + 1] = ((u * 0x9E3779B1 & 0xFFFFFFFF) >> 16) * experimental.torches >> 16 == 0 and 1 or 0
        end
        for at = 0, A.unitMax, 4096 do
          core.writeBytes(values.NTNAT + at, { table.unpack(nat, at + 1, math.min(#nat, at + 4096)) })
        end
      end
      -- people, flags and flames marked one by one (T.nightUnit, T.nightSlots): each slot's unit and
      -- foot, its light; each unit's light on itself (| the frame << 8); a frame's fires (T.nightEnts)
      values.SLU, values.SLT = core.allocate(8 * 768, true), core.allocate(4 * 768, true)
      values.NCAR, values.FCL = core.allocate(4 * (A.unitMax + 1), true), core.allocate(48 * 48, true)
      -- how two lights (0..128 each) meet: the brighter and a share of the other, less the brighter it
      -- is already, so a crowd of torches stays a soft glow
      values.BLEND = core.allocate(129 * 129, true)
      for a = 0, 128 do
        local row = {}
        for c = 0, 128 do
          local m = math.max(a, c)
          row[c + 1] = math.floor(m + (math.sqrt(a * a + c * c) - m) * math.max(0, 1 - m / 118) + 0.5)
        end
        core.writeBytes(values.BLEND + 129 * a, row)
      end
      NIGHT.k = (core.allocate(41 * 16 + 16, true) + 15) & ~15
      for lane = 0, 7 do
        core.writeSmallInteger(NIGHT.k + 2 * lane, lane)
        core.writeSmallInteger(NIGHT.k + 112 + 2 * lane, 0xFF)
        core.writeSmallInteger(NIGHT.k + 128 + 2 * lane, 0x80)
        core.writeSmallInteger(NIGHT.k + 144 + 2 * lane, 1)
        core.writeSmallInteger(NIGHT.k + 208 + 2 * lane, 5)
        core.writeSmallInteger(NIGHT.k + 224 + 2 * lane, 3)
        core.writeSmallInteger(NIGHT.k + 240 + 2 * lane, 27)
        core.writeSmallInteger(NIGHT.k + 192 + 2 * lane, 24)
        core.writeSmallInteger(NIGHT.k + 272 + 2 * lane, 0xC0)
        core.writeSmallInteger(NIGHT.k + 480 + 2 * lane, 0xBFBF)
        core.writeSmallInteger(NIGHT.k + 496 + 2 * lane, 0xC1C1)
        core.writeSmallInteger(NIGHT.k + 512 + 2 * lane, 0xFFFF)
        core.writeSmallInteger(NIGHT.k + 544 + 2 * lane, 0x3F3F)
        core.writeSmallInteger(NIGHT.k + 560 + 2 * lane, 0xC0C0)
        for k, v in ipairs({ 256, 12, 25, 7, 8 }) do core.writeSmallInteger(NIGHT.k + 560 + 16 * k + 2 * lane, v) end
      end
      -- green to 5 bits: 1 for 565, 0 for 555 (shift counts)
      w32(NIGHT.k + 160, 1)
      values.NK, values.NXK = NIGHT.k, xk
      values.UNITS, values.UNIT_CAP = A.units, A.unitMax
      values.ENTS, values.ENT_MAX = NIGHT.ents, A.entityMax
      values.HEIGHTS, values.LIFT, values.NTILES = A.heights, A.lift, TILES
      -- the lift of the heights 0..767 (T.nightLayer)
      values.LIFTX = core.allocate(4 * 768, true)
      values.BUILDINGS, values.ISZOOM2 = A.bldArray, u32(A.blit + 0x27)
      values.FLAT1, values.FLAT2, values.LIVEH = A.flat1, A.flat2, A.liveh
      values.BIDMAP, values.TILECALL, values.DRAWX = A.bidmap, A.tilecall, u32(A.tilecall - 0x10)
      -- each building's light level while and after someone is inside (0..255)
      values.NWS = core.allocate(2048, true)
      -- buildings someone is inside this frame
      values.NOCC = core.allocate(2048, true)
      -- building types lit while troops are on them (1) or anyone is in them (2): NIGHT.models
      values.MANT, values.UPASS = core.allocate(256, true), 0x402
      for name, v in pairs(A.walls) do values[name] = v end
      for name, v in pairs(A.pics) do values[name] = v end
      values.TGXBLIT, values.BLIT_GO, values.BLIT_OUT = A.blit, A.blit + 0x25, A.blit + 0x20
      values.NIGHT_ON = 1
      values.NIGHT_MAPS = NIGHT.models(values)
      values.SPRITES = NIGHT.sprites(values)
      if values.SPRITES > 0 then log(INFO, "Map Weather: " .. values.SPRITES .. " small pictures with a height map") end
      if values.NIGHT_MAPS > 0 then log(INFO, "Map Weather: " .. values.NIGHT_MAPS .. " building model(s) with a height map") end
    else
      log(ERROR, "Map Weather: no night: " .. tostring(err))
    end
  end
  values.HAZE_ON, values.DRAW_HAZE = W.haze and 1 or 0, 0
  if #LIVE > 0 or W.flash or W.haze then
    -- one row of coverage: gathered from a sheet's texture, or full for a flash
    values.ROWBUF = core.allocate(SURF_W + 32, true)
    values.TEXBUF = core.allocate(SURF_W + 32, true)
    values.TEXLIN = core.allocate(SURF_W + 32, true)
    values.FSTRIP = core.allocate(SURF_W + 32, true)
  end
  if #LIVE > 0 then values.NSHEETS, values.SHEET_DATA = #LIVE, SHEETS end
  if W.flash or W.haze then
    values.FULLBUF = core.allocate(SURF_W + 16, true)
    core.setMemory(values.FULLBUF, 32, SURF_W + 16)
  end
  if W.haze then
    values.HZXK = blendConstants(W.color)
    values.HAZE_H = math.floor(0.45 * 65536)
  end
  if W.flash then
    values.ENV = core.allocate(4 * templates.FLASH_STEPS, true)
    for k, v in ipairs(FLASH_SHAPE) do w32(values.ENV + 4 * (k - 1), v) end
    values.FLXK = blendConstants(W.lightning.color)
    local c = W.lightning.color
    w32(D + OFF.FC565, spread565(math.floor(c[1]), math.floor(c[2]), math.floor(c[3])))
    w32(D + OFF.FC555, spread555(math.floor(c[1]), math.floor(c[2]), math.floor(c[3])))
  end
  if W.lens then
    installLens()
    values.NDROPS, values.DROPS = W.lens.max, DROPS
    -- the water's height map (a byte a pixel, half the screen's pitch a row), a clean copy of
    -- the map area, the 32 x 32 tiles that have water this frame, and the tables that turn a
    -- height into water (0..256) and into the water's strength (0..32)
    local rows = SURF_ROWS + 40
    values.HPITCH = V.pitch // 2
    values.WMAP = core.allocate(values.HPITCH * rows + 64, true)
    values.CLEAN = core.allocate(V.pitch * rows + 64, true)
    values.TCOLS = SURF_W // 32 + 2
    values.TILES = core.allocate(values.TCOLS * (rows // 32 + 2), true)
    values.LUTC = core.allocate(4 * 256, true)
    values.LUTA = core.allocate(256, true)
    local alpha = {}
    for h = 0, 255 do
      local c = math.floor(256 * smooth((h / 255 - 0.3) / 0.7) + 0.5)
      w32(values.LUTC + 4 * h, c)
      alpha[h + 1] = math.min(32, math.floor(math.min(1, c / 256 * 5) * 32 * W.lens.alpha + 0.5))
    end
    core.writeBytes(values.LUTA, alpha)
    -- how far the water bends the picture (pixels a 256th of its slope, across and up/down),
    -- at most MAXOFF pixels, and how strongly it is lit
    values.LKX, values.LKY, values.MAXOFF, values.LIGHTK = 128, 92, 16, 18
  end
  for name, o in pairs(OFF) do values["D_" .. name] = D + o end
  -- each script gets only the values it uses (every name takes some of FASM's fixed 64 KB)
  local function assemble(script, inline)
    -- without its comments (fasm's 64 KB holds the source too)
    script = script:gsub(";[^\n]*", ""):gsub("\n[ \t]*\n", "\n")
    if inline then
      -- a long script: the numbers in the names' places (each name fasm knows costs room)
      script = script:gsub("%f[%w_][%a_][%w_]*", function(name)
        local v = values[name] or templates.DEPTH_NAMES[name]
        return v and string.format("0x%X", v) or nil
      end)
      return core.allocateAssembly(script, {})
    end
    local used = {}
    for name, value in pairs(values) do
      if script:find("%f[%w_]" .. name .. "%f[^%w_]") then used[name] = value end
    end
    return core.allocateAssembly(script, used)
  end
  values.ROW = assemble(templates.row)
  values.ROWC = assemble(templates.rowc)
  if #LIVE > 0 then
    local rowAdd
    for slot, sh in ipairs(LIVE) do
      local at = SHEETS + (slot - 1) * templates.SHEET_SIZE
      if sh.brighten then
        if not rowAdd then rowAdd = assemble(templates.rowAdd) end
        -- its gains: eight words each of its blue, green and red (0..255)
        local gk = (core.allocate(48 + 16, true) + 15) & ~15
        for ch, c in ipairs({ sh.color[3], sh.color[2], sh.color[1] }) do
          for lane = 0, 7 do core.writeSmallInteger(gk + 16 * (ch - 1) + 2 * lane, math.floor(c)) end
        end
        w32(at + 80, gk)
      end
      w32(at + 76, sh.brighten and rowAdd or values.ROW)
    end
  end
  values.BLIT = assemble(templates.blit)
  values.SPAWN = assemble(templates.spawn)
  values.SHOW = assemble(templates.show)
  if not map then
    values.ZOOMFLY = assemble(templates.zoomFly)
    values.FLYPART = assemble(templates.fly)
  end
  values.PARTICLES = assemble(templates.particles)
  if #LIVE > 0 then values.DRAW_SHEETS = assemble(templates.sheets, true) end
  if W.flash then values.DRAW_FLASH = assemble(templates.flash) end
  if W.haze then values.DRAW_HAZE = assemble(templates.haze) end
  if values.NIGHT_ON > 0 then
    values.NIGHT_SPLAT = assemble(templates.nightSplat)
    values.NIGHT_MARK = assemble(templates.nightMark)
    values.NIGHT_WORLD = assemble(templates.nightWorld)
    values.NIGHT_SCREEN = assemble(templates.nightScreen)
    -- the buildings with a height map
    local maps = values.NIGHT_MAPS > 0
    if maps then values.NIGHT_DREC = assemble(templates.depthRec) end
    values.NIGHT_PUT = assemble(templates.nightPut, true)
    values.NIGHT_FLICK = assemble(templates.nightFlick)
    if maps then
      values.NIGHT_DLIT = assemble(templates.depthLight, true)
      values.NIGHT_GLOW = assemble(templates.depthGlow, true)
      values.NIGHT_DREF = assemble(templates.depthRefresh, true)
      values.NIGHT_DCOV = assemble(templates.depthCover, true)
      values.NIGHT_DLAY = assemble(templates.depthLayer, true)
    end
    values.NIGHT_MATH = assemble(templates.nightMath, true)
    values.NIGHT_FACE = assemble(templates.nightFace, true)
    values.NIGHT_APPLY = assemble(templates.nightApply, true)
    values.NIGHT_FLY = assemble(templates.nightFly)
    values.NIGHT_SLOTS = assemble(templates.nightSlots, true)
    values.NIGHT_ENTS = assemble(templates.nightEnts)
    values.NIGHT_SETUP = assemble(templates.nightSetup)
    values.DRAW_NIGHT = assemble(templates.night, true)
    values.NIGHT_LAYER = assemble(templates.nightLayer)
    values.NIGHT_SPR = assemble(templates.nightSprite, true)
    values.NIGHT_TAGH = assemble(templates.nightTagHelp)
    values.NIGHT_WALL = assemble(templates.nightWall, true)
    -- the tiles' tops and sides (walls, cliffs) are tagged as they are drawn
    for _, c in ipairs(A.wallcalls) do
      core.writeCode(c[1], { 0xE8, core.itob(core.getRelativeAddress(c[1], values.NIGHT_WALL + c[2], -5)) })
    end
    -- and the trees and bushes, by the game's other picture routine
    if values.SPRITES > 0 then
      core.writeCode(A.tree, { 0xE8, core.itob(core.getRelativeAddress(A.tree, values.NIGHT_SPR + 10, -5)) })
    end
    -- people: each marked as it is drawn
    values.UHMAX = 8192
    values.UHBUF = (core.allocate(16 * 8192 + 16, true) + 15) & ~15
    values.UNITPRE, values.UNITPOST = 0, 0
    do
      local ok, err = pcall(function()
        local pre, post = scan("unitPre"), scan("unitPost")
        if post - pre ~= 0x188 then error("a unit's drawing is not as expected") end
        values.UNITPRE, values.UNITPOST = pre, post
      end)
      -- Building Overlays draws what stands on a building again in strips and says whose they are
      local overlays = modules["building-overlays"]
      values.GOODSMARK = overlays and overlays.getGoodsMark and overlays:getGoodsMark() or 0
      values.GOODSLOT = core.allocate(512 * 8, true)
      values.NIGHT_UNIT = assemble(templates.nightUnit)
      if ok then
        for k, a in ipairs({ values.UNITPRE, values.UNITPOST }) do
          core.writeCode(a, { 0xE9, core.itob(core.getRelativeAddress(a, values.NIGHT_UNIT + 5 * (k - 1), -5)) })
        end
        -- those renderMap draws itself: its calls with 5 and with 6 arguments, past its loop's start
        -- (another module's own routine may be there already: it stays the one called)
        ok, err = pcall(function()
          local loop, sites, done = scan("unitLoop"), {}, {}
          for args, list in pairs({ [5] = { 0x24D, 0x4C1, 0x5A4, 0x61D, 0x9A5, 0xA3B, 0xAB4 },
            [6] = { 0x26C, 0x3D1, 0x44B, 0x50F, 0x832, 0x8AB, 0x90D } }) do
            for _, o in ipairs(list) do
              local a = loop + o
              if core.readByte(a) & 0xFF ~= 0xE8 then error("a call at " .. o .. " is not where expected") end
              sites[#sites + 1] = { a, (a + 5 + core.readInteger(a + 1)) & 0xFFFFFFFF, args }
            end
          end
          for _, c in ipairs(sites) do
            local key = c[2] * 8 + c[3]
            if not done[key] then
              values.TARGET, values.ARGS = c[2], c[3]
              done[key] = assemble(templates.unitCall)
            end
            core.writeCode(c[1], { 0xE8, core.itob(core.getRelativeAddress(c[1], done[key], -5)) })
          end
        end)
      end
      if not ok then
        log(ERROR, "Map Weather: people are lit as what is behind them: " .. tostring(err))
      end
    end
    -- the picture routine tags what it draws on the map (a jump past its frame, at +0x1A)
    values.FIRSTPIC = A.firstpic
    local tag = assemble(templates.nightTag, true)
    local at = A.blit + 0x1A
    core.writeCode(at, { 0xE9, core.itob(core.getRelativeAddress(at, tag, -5)), 0x90 })
    -- the minimap
    if experimental.mini > 0 then
      local ok, err = pcall(function()
        local at = scan("minimap")
        local mini = (core.allocate(160 + 16, true) + 15) & ~15
        values.MINI, values.MINIPITCH, values.ALTR, values.RESUME = mini, u32(at + 8), u32(at + 46), at + 51
        local code = assemble(templates.nightMini)
        core.writeCode(at + 44, { 0xE9, core.itob(core.getRelativeAddress(at + 44, code, -5)), 0x90, 0x90 })
        NIGHT.map = mini
      end)
      values.RESUME = nil
      if not ok then log(ERROR, "Map Weather: the minimap stays as bright at night: " .. tostring(err)) end
    end
    -- flags, smoke and what flies: each call that draws one of them (another module's own routine may
    -- be there already: it stays the one called)
    do
      local ok, err = pcall(function()
        local rg = scan("renderGM")
        values.GMFIRST, values.HDR = u32(rg + 0xC), u32(rg + 0x43)
        values.ISZOOM2 = values.ISZOOM2 or u32(A.blit + 0x27)
        values.EPMAX = 4096
        values.EPBUF = (core.allocate(16 * 4096 + 16, true) + 15) & ~15
        values.PICH = assemble(templates.pictureHook, true)
        if values.GOODSMARK ~= 0 then
          core.writeInteger(values.GOODSMARK + 16, values.PICH + 10)
          core.writeInteger(values.GOODSMARK + 20, values.PICH + 15)
        end
        local done = {}
        -- Building Overlays, installing later, tells its sites apart by the routine they call
        local overlays = modules["building-overlays"]
        local function wrap(a, args)
          if core.readByte(a) & 0xFF ~= 0xE8 then error("a picture's call is not where expected") end
          local to = (a + 5 + core.readInteger(a + 1)) & 0xFFFFFFFF
          if not done[to] then
            values.TARGET, values.ARGS = to, args
            done[to] = assemble(templates.pictureCall)
            if overlays and overlays.registerCallWrapper then overlays:registerCallWrapper(done[to], to) end
          end
          core.writeCode(a, { 0xE8, core.itob(core.getRelativeAddress(a, done[to], -5)) })
        end
        local pic = scan("entityPicture")
        wrap(pic + 0x19, 7)
        wrap(pic + 0x2F, 5)
        wrap(pic + 0x42, 4)
        -- the small flags (gm 0xBD) on buildings and siege engines: the calls on the same picture
        -- object as renderMap's (+0x15; one other call pushes 0xBD to another object)
        local flags, renderer = "68 BD 00 00 00 B9 ? ? ? ? E8", u32(pic + 0x15)
        local a = core.scanForAOB(flags)
        for _ = 1, 64 do
          if not a or a == 0 then break end
          if u32(a + 6) == renderer then wrap(a + 10, 4) end
          a = core.scanForAOB(flags, a + 15)
        end
      end)
      if not ok then log(ERROR, "Map Weather: flags and what flies are lit as the ground: " .. tostring(err)) end
    end
    -- the pictures drawn over a building with a height map, its worker's
    if maps then
      local ok, err = pcall(function()
        local one, two = scan("overlayCalls") + 0xE, scan("overlayCall2") + 0x23
        local sites = { { one, 0 }, { one + 0xA, 5 }, { two, 5 } }
        local function target(a)
          if core.readByte(a) & 0xFF ~= 0xE8 then error("a call of the overlays is not where expected") end
          return (a + 5 + core.readInteger(a + 1)) & 0xFFFFFFFF
        end
        values.OVONE, values.OVTWO = target(one), target(one + 0xA)
        if target(two) ~= values.OVTWO then error("the overlays' calls differ") end
        local code = assemble(templates.overlayHook, true)
        for _, c in ipairs(sites) do
          core.writeCode(c[1], { 0xE8, core.itob(core.getRelativeAddress(c[1], code + c[2], -5)) })
        end
      end)
      if not ok then log(ERROR, "Map Weather: workers in workshops are lit as the ground: " .. tostring(err)) end
    end
  end
  -- `flags = "wind"`: flags stream to the side the wind blows to (mirrored round their pole, wind
  -- from the right)
  if W.flags == "wind" then
    local ok, err = pcall(function()
      local rg = scan("renderGM")
      local function at(o, b)
        for i, v in ipairs(b) do
          if core.readByte(rg + o + i - 1) & 0xFF ~= v then error(string.format("renderGM +0x%X", o + i - 1)) end
        end
      end
      at(0x5C, { 0x83, 0xFE, 0x02, 0x75, 0x23, 0x52 })
      at(0x40, { 0x0F, 0xBF, 0x80 })
      at(0x7F, { 0xE8 })
      local anim = rg + 0x84 + core.readInteger(rg + 0x80)
      if core.readByte(anim + 0xD1) & 0xFF ~= 0x8B or core.readByte(anim + 0xD2) & 0xFF ~= 0x0D then
        error("animation routine")
      end
      values.RG_ANIM, values.RG_NOTANIM, values.ANIM = rg + 0x61, rg + 0x84, anim
      values.HDR, values.MAPSURF = u32(rg + 0x43), u32(anim + 0xD3)
      values.ISZOOM2 = values.ISZOOM2 or u32((A.blit or scan("blit")) + 0x27)
      values.FBUF, values.FROWB = core.allocate(240 * 160 * 2, true), core.allocate(240 * 2, true)
      local code = assemble(templates.flagFlip)
      core.writeCode(rg + 0x5C, { 0xE9, core.itob(core.getRelativeAddress(rg + 0x5C, code, -5)) })
    end)
    if not ok then log(ERROR, "Map Weather: flags keep their side: " .. tostring(err)) end
  end
  if W.lens then
    values.LENS_RESOLVE = assemble(templates.lensResolve)
    values.DRAW_LENS = assemble(templates.lens)
  end
  if W.heat then
    local H = W.heat
    local f, v = H.size / 24, H.speed
    -- layer 1: a quarter map texel a pixel across, half a texel a row (blobs about 32 x 16
    -- pixels at size 24), rising 40 pixels a second and drifting 8 right; layer 2 1.8 x finer,
    -- rising 70 and drifting 20 left
    values.HEAT_AMP, values.HEAT_DYT = H.amount, 70
    values.HEAT_SX1 = math.floor(8 * 0.25 / f * 65536)
    values.HEAT_SY1 = math.floor(0.5 / f * 65536)
    values.HEAT_VY1 = math.floor(40 * 0.5 / f / 1000 * 65536 * v)
    values.HEAT_VX1 = math.floor(8 * 0.25 / f / 1000 * 65536 * v)
    values.HEAT_SX2 = math.floor(8 * 0.45 / f * 65536)
    values.HEAT_SY2 = math.floor(0.9 / f * 65536)
    values.HEAT_VY2 = math.floor(70 * 0.9 / f / 1000 * 65536 * v)
    values.HEAT_VX2 = math.floor(20 * 0.45 / f / 1000 * 65536 * v)
    -- patches: about 320 blocks across and 140 rows down at size 24
    values.HEAT_EX = math.floor(65536 / (40 * f))
    values.HEAT_WE = math.floor(65536 * v / 9000)
    values.HEAT_EY = math.floor(65536 / (140 * f))
    values.HEAT_WE2 = math.floor(65536 * v / 2500)
    values.HBUF_ROW = (SURF_W + 16) * 2
    values.HBUF = core.allocate(3 * values.HBUF_ROW + 16, true)
    values.HMAP = heatMap()
    values.HTAB_N = SURF_W // 8 + 8
    values.HTAB = core.allocate(16 * values.HTAB_N, true)
    -- the fires' hot air (only with smoke: the fires are found for it)
    values.FMASK = core.allocate(values.HTAB_N * (SURF_ROWS // 8 + 2) + 16, true)
    if W.smoke and H.fire > 0 then FIRES = core.allocate(16 * templates.FIRE_MAX, true) end
    values.FIRES = FIRES or values.FMASK
    values.HEAT_FIRES = assemble(templates.heatFires)
    values.HEAT_TAB = assemble(templates.heatTab)
    values.DRAW_HEAT = assemble(templates.heat)
  end
  if values.NSMOKE > 0 then values.DRAW_SMOKE = assemble(templates.smoke) end
  values.VIEW = assemble(map and templates.mapView or templates.view)
  -- the screen layer draws in a game (else it only has the editor's test panel)
  values.SCREEN_GAME = (not map or #LIVE > 0 or W.flash or W.lens or W.heat or values.NSMOKE > 0
    or values.NIGHT_ON > 0) and 1 or 0
  -- the map editor's weather test panel; without winProcHandler its clicks reach the editor too
  -- and the match's night button, in the same place with the same code
  values.PANEL, values.DRAW_PANEL = 0, 0
  values.BUTTON, values.SCREENID, values.MODAL = 0, 0, 0
  if NIGHT.ready and experimental.button then
    local ok, err = pcall(function()
      values.SCREENID = u32(scan("matchScreen") + 2)
      values.MODAL = A.modal or u32(scan("modal") + 2)
    end)
    if ok then
      values.BUTTON = 1
    else
      log(ERROR, "Map Weather: no night button in a match: " .. tostring(err))
    end
  end
  local okEd, errEd = pcall(function()
    local at = scan("menuMouse")
    if core.readByte(at + 0x19) & 0xFF ~= 0xB9 then fail("the mouse is not where expected") end
    local mouse = u32(at + 0x1A)
    values.MOUSE = mouse
    values.NOPROC = 1
    local wph = modules.winProcHandler
    if wph then
      local ci = wph:cinterface()
      values.CALLNEXT = ci.CallNextProc
      local proc = assemble(templates.winproc)
      -- RegisterProc(proc, priority), stdcall, through a cdecl stub
      local slot = core.allocate(4, true)
      w32(slot, ci.RegisterProc)
      -- (allocateCode takes plain bytes only, no nested itob table)
      local code = { 0xFF, 0x74, 0x24, 0x08, 0xFF, 0x74, 0x24, 0x08,   -- push [esp+8]; push [esp+8]
        0xFF, 0x15 }                                                      -- call [slot]
      for k = 0, 3 do code[#code + 1] = (slot >> (8 * k)) & 0xFF end
      code[#code + 1] = 0xC3                                              -- ret
      local stub = core.allocateCode(code)
      local prio = core.exposeCode(stub, 2, 0)(proc, 20000)
      if prio == nil or prio == -2147483648 or prio == 0x80000000 then
        log(WARNING, "Map Weather: the editor panel's clicks reach the editor too (no place in the WindowProc chain)")
      else
        values.NOPROC = 0
      end
    else
      log(WARNING, "Map Weather: without winProcHandler the editor panel's clicks reach the editor too")
    end
    if values.BUTTON > 0 and values.NOPROC == 1 then
      values.BUTTON = 0
      log(ERROR, "Map Weather: no night button in a match: its clicks would reach the map too (needs winProcHandler)")
    end
    values.DRAW_PANEL = assemble(templates.panel)
    values.PANEL = 1
    A.panelMouse = mouse
    if values.BUTTON > 0 then A.buttonMouse = mouse end
  end)
  if not okEd then
    log(WARNING, "Map Weather: no weather test panel in the map editor: " .. tostring(errEd))
    if values.BUTTON > 0 then log(ERROR, "Map Weather: no night button in a match: " .. tostring(errEd)) end
    values.BUTTON = 0
  end
  local screen = (values.SCREEN_GAME > 0 or values.PANEL > 0) and assemble(templates.screen)
  local draw = assemble(templates.frame)
  -- the main loop's last check (both its paths meet there): the sounds' watch
  local site = A.sound and A.paused and pauseSite + 0xA7
  if site and core.readInteger(site) & 0xFFFF == 0x2D39 then
    local watch = assemble(templates.watch)
    local slot = core.allocate(4, true)
    w32(slot, watch)
    core.insertCode(site, 6, { 0xFF, 0x15, core.itob(slot) }, nil, "before")
  elseif A.sound then
    log(WARNING, "Map Weather: the sounds may play on for a while after leaving the map")
  end

  -- the tick scheduler stores its tick period
  if A.tick then core.insertCode(A.tick + 16, 6, { 0x89, 0x0D, core.itob(D + OFF.TICK) }, nil, "after") end
  -- the night reads the picture as the game drew it, before the weather is drawn on it
  if values.NIGHT_LAYER and values.NIGHT_LAYER ~= 0 then render:addLayer(values.NIGHT_LAYER) end
  render:addLayer(draw)
  -- (only the editor's test panel: added while in the map editor, so a match runs none of it)
  if screen and values.SCREEN_GAME > 0 then render:addScreenLayer(screen) else A.editorLayer = screen end
  w32(D + OFF.ON, 1)
  -- the map editor's data block starts as the match's does now (T.frame)
  A.swaps, A.pbase = values.SWAPS, values.PBASE
  w32(values.PBASE, PARTS)
  core.copyMemory(values.SAVE_D, D, templates.DATA_SIZE)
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
  -- lens drops are experimental: only with the setting on, whatever the weather asks for
  if out.lens and not experimental.lens then
    out.lens = nil
  end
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
  -- with Map Extensions, a save keeps the weather it was saved in
  local ext = modules["map-extensions"]
  if ext then
    local ok, err = pcall(function()
      ext:registerSection("map-weather", {
        initialize = function(_) pendingSave = nil end,
        serialize = function(_, handle)
          local text = saveWeather()
          if text then handle:put("weather.txt", text) end
        end,
        deserialize = function(_, handle)
          pendingSave = handle:exists("weather.txt") and handle:get("weather.txt") or nil
        end,
      })
    end)
    if not ok then log(WARNING, "Map Weather: saves will not keep the weather: " .. tostring(err)) end
  end
  return true
end

function M:enable(config)
  local e = type(config) == "table" and config.experimental or nil
  experimental.lens = type(e) == "table" and e.lens_drops == true
  experimental.night = type(e) == "table" and e.night == true
  local function number(k, lo, hi, d)
    return math.max(lo, math.min(hi, type(e) == "table" and tonumber(e[k]) or d))
  end
  experimental.cycle = not (type(e) == "table" and e.night_cycle == false)
  experimental.length = number("night_length", 1, 30, 4) * 60
  -- at least as much day as night
  experimental.every = math.max(number("night_every", 5, 60, 20) * 60, 2 * experimental.length)
  experimental.strength = number("night_strength", 20, 100, 100) / 100
  -- dusk and dawn: a share of a third of the day each (0: at once)
  experimental.turn = math.max(1, number("night_transition", 0, 100, 25) / 100 * (experimental.every - experimental.length) / 3)
  experimental.torches = math.floor(number("night_torches", 1, 20, 5))
  experimental.button = type(e) == "table" and e.night_button == true
  experimental.mini = number("night_minimap", 0, 60, 30) / 100
end

function M:disable(config) end

-- Plugins only see what is listed as public.
return M, { public = { "setWeather" } }
