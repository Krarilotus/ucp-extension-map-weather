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
- They stay with the map: when the view scrolls, they keep their place on the ground and new ones
  come in at the edges. A jump of the view (a minimap click) and a change of zoom keep them on
  the screen.
- Each particle sways at its own speed (0.75 to 1.25 times its layer's) and width (0.5 to 1.5
  times).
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
  variation = 0.15,                -- optional: density and wind change by up to this share
                                   -- across the map (0..0.5, 0 by default)
  pressure = {                     -- enemy lords attacking the local player (all optional)
    attacks = { "light", "strong" },  -- at least the state for 1, 2, ... attacking lords; the last
                                      -- one holds for more
    linger = { 20, 40 },           -- how long a state stays after its attacks end
    after = "light" },             -- state after the last attack ends
  windChange = { 20, 40 },         -- how often the wind picks a new direction and strength
  windEase = 3,                    -- how long the wind takes to change
}
```

- The shown state is the stronger one (later in `states`) of the drifting state and the pressure
  state.
- An attacking lord is an AI lord whose attack has reached the local player: its AI attack phase
  is 3 (the phase in which it taunts the player it attacks) to 7, and the game's AI scheduler
  still runs it. More attackers raise the pressure state at once; fewer lower it after `linger`.
- `variation` follows the view's place on the map: a smooth field with about 2048 world pixels
  between its random values, the same in every game. It scales the density (never above the
  state's full count) and shifts the wind's direction.
- A cross-fade changes density, speed, size, wind and storm motion together. Particles above
  the new count fade out over about a second, new ones fade in, and every particle follows the
  size change.
- Density depends on the map area, so all resolutions look alike.
- Particle shapes are drawn from these numbers when the weather is set. No image files are used.
- Storm motion does not repeat: gusts ease between lulls and random strengths every 2 to 6 s,
  and the eddy field's three waves change speed, and the turbulence its strength, every 4 to
  12 s. Eddies lie on the map and move neighbouring particles together; an updraft rises at most
  at 1/8 of the particle's fall speed. With `motionStart` 0 it follows the state's values alone.

## Game sites

The map picture, the view's scroll position and the zoomed-out flag come from Map Render. Map
Weather finds two more sites with `core.AOBScan`; each matches once in both 1.41 executables
(Crusader `Stronghold Crusader.exe`, Extreme `Stronghold_Crusader_Extreme.exe`). If `music` is
missing, the weather stays off with one ERROR. `attacks` is scanned only for a weather with
`pressure.attacks`; if it is missing or its fields do not agree, attack pressure stays off with
one ERROR and the weather runs without it.

| Name | Where | Use |
|---|---|---|
| `music` | head of `handleBattleEndMusicTransition` (Crusader 0x47AF50, Extreme 0x47B120) | Read: the game mode. |
| `attacks` | the AI's taunt to the player it attacks (0x4D07C0, 0x4D0A10) | Read: the local player (+45) and the players' data (+0x2300 at +30, +0x2BD8 at +70, which must agree). Per player 1..8 (0x39F4 bytes each): +0x2300 AI type, +0x2210 and +0x2244 (0 while the AI scheduler runs it), +0x2BA4 attack phase, +0x2BD8 attacked player. |

## Other modules

- The layer only draws. It writes no game state and has its own random numbers, so games,
  multiplayer and replays stay in sync.
