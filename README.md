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
- They move at (game speed / 50) ^ 0.43 times real time, kept within 0.3 to 3: normal at speed
  50, about half at 10, about double at 250. The game speed is the rate the game ticks at (1000
  / its tick period in ms), also while a multiplayer game slows down to let others catch up. With
  Time Provider, which runs the ticks itself, it is the game speed setting: the single-player
  one, or in multiplayer the synchronized one. Falling, wind, sway, gusts and eddies all follow
  it, and they keep moving at the last rate while the game is paused. The weather states' dwell, fade and linger times and the particles' fades
  stay in real time, also at low frame rates.
- They stay with the map: when the view scrolls, they keep their place on the ground, and the
  strip the view uncovers gets the particles of the strip it leaves, on both axes. A jump of the
  view (a minimap click, or half the screen or more in one frame) and a change of zoom keep them
  on the screen.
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
    attacks = { 2, 4 },            -- the bias for 1, 2, ... attacking lords (1..100); the last
                                   -- one holds for more; 1 is the plain drift
    linger = { 20, 40 } },         -- how long a bias stays after its attacks end
  windChange = { 20, 40 },         -- how often the wind picks a new direction and strength
  windEase = 3,                    -- how long the wind takes to change
}
```

- The weather always drifts through its states by `next` and `dwell`. Pressure only tilts the
  drift with a bias b: each next state's weight is multiplied by b ^ (how many states later in
  `states` it is than the current one, negative for earlier ones), and the dwell is multiplied
  by b for the last state, 1 / b for the first, and b ^ -1..1 on a sliding scale between. When
  b changes, the current state's remaining dwell follows. With b above 1 strong states come
  more often and last longer, but weaker ones still come, so `next` must allow steps both ways.
- An attacking lord is an AI lord attacking the local player from the moment its army sets out
  (AI attack phase 3) until it turns back (phase 7 and later), while the game's AI scheduler
  still runs it. More attackers raise the bias at once; fewer lower it after `linger`.
- `variation` follows the view's place on the map: a smooth field with about 2048 world pixels
  between its random values, the same in every game. It scales the density (never above the
  state's full count) and shifts the wind's direction.
- A cross-fade changes density, speed, size, wind and storm motion together. Particles above
  the new count fade out over about a second (and are drawn until they have faded), new ones
  fade in from nothing, and every particle follows the size change. A frame's time fades the
  particles toward the count of the frame before, so one long frame does not finish a fade.
- Density depends on the map area, so all resolutions look alike.
- Particle shapes are drawn from these numbers when the weather is set. No image files are used.
- Each particle's shape is blended into the map picture eight pixels at a time with SSE2 (a CPU
  feature every Windows since 8 requires); only the slots of live particles are visited.
- Storm motion does not repeat: gusts ease between lulls and random strengths every 2 to 6 s,
  and the eddy field's three waves change speed, and the turbulence its strength, every 4 to
  12 s (motion time, so faster at higher game speeds). Eddies lie on the map and move neighbouring particles together; an updraft rises at most
  at 1/8 of the particle's fall speed. With `motionStart` 0 it follows the state's values alone.

## Game sites

The map picture, the view's scroll position and the zoomed-out flag come from Map Render. Map
Weather finds more sites with `core.AOBScan`; each matches once in both 1.41 executables
(Crusader `Stronghold Crusader.exe`, Extreme `Stronghold_Crusader_Extreme.exe`). If `music` is
missing, the weather stays off with one ERROR. The game speed takes `pause` and `tick`, or with
Time Provider `pause`, `speedRange` and `speed`; if one is missing, the particles move in real
time with one ERROR. `attacks` is scanned only for a weather with `pressure.attacks`; if it is
missing or its fields do not agree, attack pressure stays off with one ERROR and the weather runs
without it. A Map Render without the view's position turns the weather off with one ERROR.

| Name | Where | Use |
|---|---|---|
| `music` | head of `handleBattleEndMusicTransition` (Crusader 0x47AF50, Extreme 0x47B120) | Read: the game mode. |
| `tick` | `determineGameTicksToPerform`, after its tick period is set (0x487B53, 0x487C63) | Patched: the 6-byte `mov [..], edi` at +16 becomes a jump to code that stores `ecx`, the tick period in ms after the single-player speed or the multiplayer speed and its catch-up, and then runs the `mov`. |
| `pause` | the game loop's pause check (0x57C6E1, 0x57CB0D) | Read: the pause flag (+2). |
| `speedRange` | the game speed's range and value (0x491FD0, 0x492130) | Read, with Time Provider: the game mode (+1; 0 or 99 = single player) and the multiplayer game speed (+39). |
| `speed` | a read of the single-player game speed (0x43416C, 0x4343AC) | Read, with Time Provider: the single-player game speed (+9). |
| `attacks` | the AI's taunt to the player it attacks (0x4D07C0, 0x4D0A10) | Read: the local player (+45) and the players' data (+0x2300 at +30, +0x2BD8 at +70, which must agree). Per player 1..8 (0x39F4 bytes each): +0x2300 AI type, +0x2210 and +0x2244 (0 while the AI scheduler runs it), +0x2BA4 attack phase, +0x2BD8 attacked player. |

## Other modules

- The layer only draws. It writes no game state and has its own random numbers, so games,
  multiplayer and replays stay in sync.
- Time Provider (`timeprovider`) runs the game's ticks itself and ends `determineGameTicksToPerform`
  before `tick`; it does not give the tick rate. With it active, Map Weather neither scans nor
  patches `tick` and follows the game speed setting instead, without a multiplayer game's
  catch-up. Its other sites lie outside Time Provider's, and the bytes `tick` patches lie after
  the ones Time Provider reads there.
