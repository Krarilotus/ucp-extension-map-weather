# Map Weather

A UCP3 module for Stronghold Crusader and Crusader Extreme 1.41. It draws falling particles over
the map and moves them through weather states. The module has no weather of its own: a plugin
sends one with `setWeather`. Without a plugin weather it patches nothing.

## How it looks in the game

- The particles are drawn on the map picture, after the map and before the screen texts and
  chat. Menus and the HUD come after them, and they never take input.
- With Smooth Zoom they are drawn after the zoomed picture is enlarged, so they keep their size at
  every zoom.
- They move in real time. They keep falling while the game is paused and do not follow the game
  speed.
- The map editor gets no weather.

## API

```lua
-- in a plugin's enable
modules["map-weather"]:setWeather(weather)   -- true when the weather is on
```

One weather per game start; a second call gets a WARNING and is ignored. Wrong types (a string
where a number belongs) turn the weather off with an ERROR. Values out of range are clamped, and
unknown fields or state names are ignored, each with a WARNING.

## Weather format

Speeds and wind are in pixels per 1/60 s; times are in seconds. A `{low, high}` pair is a random
value between the two; a single number works too.

```lua
{
  particles = {
    color = { 255, 255, 255 },     -- r, g, b
    per = 400,                     -- map pixels per particle at density 1 (50..1000000)
    max = 3000,                    -- at most this many particles (1..8192)
    layers = {                     -- 1 to 4 depth layers
      { share = 60,                -- how often a particle is in this layer (relative)
        size = 1,                  -- width in pixels (0.5..8); fractions mix two sizes
        stretch = 1,               -- height = width x stretch (1..4)
        soft = 0,                  -- 0 = hard edge, 1 = fades from the middle (0..1)
        alpha = 0.7,               -- opacity (0..1)
        speed = { 0.5, 0.8 },      -- fall speed (0..20)
        sway = 1, swayTime = 4,    -- side-to-side swing in pixels (0..16) and its period (0.5..60)
        wind = 0.6 },              -- how strongly the wind moves this layer (0..4)
    },
  },
  states = {                       -- 1 to 16, listed from the calmest to the strongest
    { name = "calm", density = 0, dwell = { 60, 120 }, fade = { 5, 10 }, next = { light = 1 } },
    { name = "light", density = 0.2,  -- share of `max` that falls (0..1)
      speed = 1,                   -- fall speed factor (0..4)
      size = 1,                    -- size factor (0.25..4)
      wind = 0.3,                  -- wind strength (0..10)
      dwell = { 120, 240 },        -- how long it stays before the next state is drawn
      fade = { 5, 10 },            -- cross-fade time into this state (0..600)
      fadeOut = { 10, 15 },        -- optional: cross-fade time out of this state
      cooldown = 0,                -- optional: least time between two entries by chance
      next = { calm = 0.5, strong = 0.5 } },  -- weights of the next state
    { name = "strong", density = 1, dwell = 60, fade = 5, cooldown = 600, next = { light = 1 } },
  },
  start = "light",                 -- state at the start of a map (fades in from nothing)
  pressure = {                     -- the game's battle music (all optional)
    battle = "light",              -- at least this state while battle music plays
    large = "strong",              -- the same when the game rates the enemy army as large
    linger = { 20, 40 },           -- how long it stays after the battle music ends
    after = "light" },             -- state after that
  windChange = { 20, 40 },         -- how often the wind picks a new direction and strength
  windEase = 3,                    -- how long the wind takes to change
}
```

- The shown state is the stronger one of the drifting state and the pressure state.
- A cross-fade changes density, speed, size and wind together. Particles that are already
  falling finish their fall, so the count never jumps.
- Density depends on the map area, so all resolutions look alike.
- Particle shapes are drawn from these numbers when the weather is set. No image files are used.

## Game sites

Every site is found with `core.AOBScan` and matches once in both 1.41 executables
(Crusader `Stronghold Crusader.exe`, Extreme `Stronghold_Crusader_Extreme.exe`). If one is missing
or its parts do not agree, the weather stays off with one ERROR.

| Name | Where | Use |
|---|---|---|
| `rde` | `renderDisplayElements`, after its `timeGetTime` call (Crusader 0x4AF700, Extreme 0x4AF870) | Patched: a jump over `mov [esp+4], eax / je` at +0x12 (10 bytes, both re-run in the hook). |
| `picture` | `renderMap`, the marker pixel under the mouse | Read: the map surface pointer and its row size (0x1FB0). |
| `res` | the camera and screen size reader | Read: camera x/y, screen width/height; the menu-bar flag and colour mode are fields of the same struct. |
| `music` | head of `handleBattleEndMusicTransition` | Read: the game mode and the music state. |
| `battle` | head of the function that starts the battle music | Checks the music fields: +0x00 = 5 battle music, +0x10 = 1 large army, +0x18 = 1 ending. |

## Other modules

- Smooth Zoom scans `renderDisplayElements` from its first byte to +0x11; this module patches
  +0x12 to +0x1B, so both find their code in either load order.
- Smooth Zoom, Map Editor Improvements and Resource Grid Overlay hook the frame code in WinMain,
  not this function.
- The layer only draws. It writes no game state and has its own random numbers, so games,
  multiplayer and replays stay in sync.
