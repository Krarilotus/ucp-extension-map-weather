# Map Weather

A UCP3 module for Stronghold Crusader and Crusader Extreme 1.41. It draws falling particles over
the map and moves them through weather states. The module has no weather of its own: a plugin
sends one with `setWeather`. Without a plugin weather it patches nothing.

## How it looks in the game

- The particles are a Map Render (`map-render`) layer:
  drawn on the map picture after the map and below everything drawn after it (grid overlays,
  screen texts and chat, menus, HUD). They never take input.
- They are part of the map picture and follow Map Render's `zoom`: zoomed in, the world is
  bigger and so are the particles, and fewer of them fall; at 100 % and zoomed out they keep their
  screen size and number. They are drawn in the picture's pixels, so where Smooth Zoom enlarges a
  half-size picture (below 100 %) a particle is at least one picture pixel, like every map detail,
  and its brightest pixel is never fainter than at 100 %.
- Where Smooth Zoom shrinks the picture by taking pixels, each particle pixel covers every picture
  pixel its screen pixel can be taken from, so the particle looks as at 100 %.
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
    max = 3000,                    -- at most this many particles (1..16384)
    layers = {                     -- 1 to 4 depth layers
      { share = 60,                -- how often a particle is in this layer (relative)
        size = { 1, 1.5 },         -- width in pixels (1..16), a random one per particle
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
    { name = "strong", density = 1, dwell = 60, fade = 5, cooldown = 600, next = { light = 1 },
      gust = 1.5,                  -- optional storm motion, 0 by default: gusts along the wind (0..4)
      turbulence = 0.6,            -- eddies that push nearby particles sideways together (0..2)
      lift = 1 },                  -- updrafts that slow the fall, briefly lifting at the peaks (0..1)
  },
  start = "light",                 -- state at the start of a map (fades in from nothing)
  motionStart = 0.5,               -- storm motion grows from this density to density 1 (0..0.99)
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
- A cross-fade changes density, speed, size, wind and storm motion together. Particles above
  the new count fade out over about a second, new ones fade in, and every particle follows the
  size change.
- Density depends on the map area, so all resolutions look alike.
- Particle shapes are drawn from these numbers when the weather is set. No image files are used.
- Storm motion follows the clock and fixed waves, not random numbers. Gusts come and go over
  several seconds; eddies move neighbouring particles together; an updraft rises at most at
  1/8 of the particle's fall speed. With `motionStart` 0 it follows the state's values alone.

## Game sites

The map picture comes from Map Render. Map Weather finds two more sites with `core.AOBScan`; each
matches once in both 1.41 executables (Crusader `Stronghold Crusader.exe`, Extreme
`Stronghold_Crusader_Extreme.exe`). If `music` is missing, the weather stays off with one ERROR.
`battle` is scanned only for a weather with `pressure.battle` or `pressure.large`; if it is
missing or the fields do not agree, pressure stays off with one ERROR and the weather runs without it.

| Name | Where | Use |
|---|---|---|
| `music` | head of `handleBattleEndMusicTransition` (Crusader 0x47AF50, Extreme 0x47B120) | Read: the game mode and the music state. |
| `battle` | head of the function that starts the battle music (0x47AB10, 0x47ACE0) | Checks the music fields: +0x00 = 5 battle music, +0x10 = 1 large army, +0x18 = 1 ending. |

## Other modules

- The layer only draws. It writes no game state and has its own random numbers, so games,
  multiplayer and replays stay in sync.
