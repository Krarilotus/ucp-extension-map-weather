# Map Weather

A UCP3 module for Stronghold Crusader and Crusader Extreme 1.41. It draws falling particles,
drifting texture sheets (fog, clouds, dust) and lightning over the map and moves them through
weather states. The module has no weather of its own: a plugin sends one with `setWeather`.
Without a plugin weather it patches nothing.

## How it looks in the game

- Where the particles are drawn is the weather's `draw`:
  - `"map"` (the default): a Map Render (`map-render`) layer on the map picture, after the map
    and before the overlays drawn after it (grids, markers), the screen texts and chat, menus
    and HUD, only on the map picture. Each particle is drawn at its width x the state's size x
    Map Render's `scale`; a zoom module's enlargement enlarges them with the world, and where it
    shrinks the picture they keep their screen size (a particle narrower than one picture pixel
    is drawn so it shows as at 100 %).
  - `"screen"`: a Map Render screen layer, on the map area of the screen after a zoom module
    resampled the picture (so over what other modules draw on the map picture), at their screen
    size, so they cost one screen at every zoom and look alike at every zoom: they grow by a tenth
    for each 100 % the view is zoomed in past 100 %, no more. Streaks (rain) are drawn wider and
    stronger here, as no zoom enlarges them. A zoom change moves them away from or toward its
    point, like flying through them.
- With `"map"` the particles follow Map Render's `zoom`: zoomed in, the world is bigger and so are
  the particles, and fewer of them fall; at 100 % and zoomed out they keep their size and number.
- Sheets, lightning, lens drops, smoke and heat shimmer are always drawn in the screen layer.
  Only the map editor's test panel and a match's night button take input.
- The particles are blended in 32 strengths (`blend = "plain"`, the default) or in 256 strengths
  with an ordered 4 x 4 dither (`"dither"`), so faint edges fade out smoothly in the game's 16-bit
  colours instead of being cut off. Sheets, lightning and smoke always use the dithered blend.
- `pause = "run"` (the default): while the game is paused the particles, sheets and lens drops
  keep moving at the last game speed and the weather's states go on; the smoke waits with the
  game. `"wait"`: while the game is paused, or its pause
  menu (or a dialog opened from it: options, load, save, quit, a yes / no question) is open,
  nothing moves or changes: the particles, sheets, smoke, lens drops, heat shimmer, the
  weather's states and lightning all wait. The sounds are silent either way.
- Everything lies on the map: the screen's top-left corner on the map is the view's position +
  150 / + 16 (+ 300 / + 32 in the zoomed-out view), so fog, clouds and smoke stay put when
  Smooth Zoom switches between the two views.
- They move at (game speed / 50) ^ 0.43 times real time, kept within 0.3 to 3: normal at speed
  50, about half at 10, about double at 250. The game speed is the rate the game ticks at (1000
  / its tick period in ms), also while a multiplayer game slows down to let others catch up. With
  Time Provider, which runs the ticks itself, it is the game speed setting: the single-player
  one, or in multiplayer the synchronized one. Falling, wind, sway, gusts and eddies all follow
  it. The weather states' dwell, fade, cooldown and linger times and the lightning run on real
  time (`timing = "real"`, the default) or on weather time (`"game"`): real time times the square
  root of the game speed / 50, kept within 0.4 to 2.5 (about 1.4 x at speed 100, 2 x at 200), so
  at a high game speed a spell of weather is shorter but never only seconds long. The particles'
  fades, the lens drops and the thunder's delay stay in real time, also at low frame rates.
- They stay with the map: when the view scrolls, they keep their place on the ground, and the
  strip the view uncovers gets the particles of the strip it leaves, on both axes. A jump of the
  view (a minimap click, or half the screen or more in one frame) keeps them on the screen, and
  so does a change of zoom with `draw = "map"`.
- Each particle sways at its own speed (0.75 to 1.25 times its layer's) and width (0.5 to 1.5
  times).
- Heat shimmer over fires (`heat.fire`): a fire of up to 8 tiles shimmers above its middle, a
  larger one above each 4 x 4 tile patch of its burning tiles (the 64 largest patches).
- The map editor has no game speed: there the weather and the smoke run at normal speed.
- The map editor shows the smoke of burning tiles and the fires' heat shimmer always (they are
  no weather), and the weather only while its test panel plays one. Tab hides the panel along with the game's menu. The panel sits at the top right
  of the screen (in the game's small font): "Match weather" plays the weather as it runs in a
  match, and each weather state has a radio button that holds that state (fading to it in at
  most 2 s). One is on at a time; clicking the one that is on turns the weather off. With
  winProcHandler (it comes with graphicsApiReplacer) a click on the panel does not reach the
  editor under it. Maps saved in the editor keep no weather.
- A sheet without `terrain` reads its texture once for all screen rows on the same texture row,
  and every other pixel where a texel is two or more pixels wide; a terrain sheet builds its field strip
  once every two rows (once every four pixels across) and multiplies it in sixteen pixels at a time.
  All sheets draw the same 16 screen rows before any goes on to the next ones, so the picture is read
  from the processor's cache, not from memory, for every sheet after the first. Sheets fading below
  about 1.5 % are left out. Rows are blended with AVX2 where the processor has it, else with SSE2.
- Sheets and lightning are drawn over the particles.
- Sheets are drawn in their listed order and cover the map area: a texture that tiles the map,
  moved by the wind and its own drift at the particles' speed.
  It moves with the view times its `depth`: 1 lies on the ground, more slides over it as the view
  scrolls, like a layer above it. When the map turns, each sheet moves so the map spot in the
  screen's middle keeps the same patch of its texture (on that very frame), so fog and clouds
  stay over the same place; the pattern itself is not turned. With `zoom` it fades in or out with Map Render's `zoom` (the
  game's zoomed-out view without a zoom module counts as 0.5; a zoom module's zoom already counts
  it).
- A sheet that fades out zooming in (`zoom` with the second value larger) is a layer above the
  map the view sinks through: on screen it is zoom / (1 - zoom / z) large, z a tenth past the
  zoom where it is gone, so zooming in it swells and fades around the point the view zooms to,
  and it slides faster than the ground when the view scrolls. Its `depth` is not used.
- `cover` thickens a sheet without making it more opaque: its coverage c (0..1) is drawn as
  c ^ (1 / (1 + cover x the state's cover)), so thin parts come up and the thickest stay.
  `shade` moves its colour toward `dark`.
- Sounds play on the game's own sound driver at the state's strength x `volume` x the zoom x
  the game's effects volume, and follow it when sound is off. A sound of one file loops it; of
  several, it plays one at random after another (never the same twice in a row) on two samples,
  each next one starting 0.3 s before the last ends (by the WAV's length), so soft ends overlap.
  Paused, or once the map has not been drawn for a quarter second (the main menu), they are
  silent at once (a check in the game's main loop), and come back with the map.
- Thunder (`lightning.thunder`): each flash plays one of its files once after `delay` seconds,
  the later the quieter (down to half), up to two at a time.
- With `terrain`, a sheet follows the ground: it is `wet` times as thick on sea, river, ford,
  marsh and moat tiles, fades back to its plain strength over `near` tiles around them, and
  fades out on ground between the two `high` heights (gone above the second). The ground is read
  once per map and view orientation, so a moat dug during the game counts after loading a save.
  Sheets with the same `terrain` values share one field, so fog can be several layers for the
  cost of one.
  With `dunes` it is up to `dunes` times as thick over dunes ("driven sand" ground): by each
  tile's share of dune ground within 8 tiles (full from two thirds), so a large dune field
  counts fully and a few dune tiles little.
  Drawing follows the tiles' raised heights, so fog lies around a hill's foot, not on its top.
  The strength is blurred over about 80 x 72 world pixels, so it changes gently from one tile
  row to the next on slopes and fades out at the map's edge.
- A state's `layers` weighs the named layers: their share of new particles and their opacity,
  cross-faded like the rest, so a state can turn rain into hail. Without `layers` every layer
  counts fully except `optIn` ones; with it, named layers it leaves out are 0 and unnamed ones 1.
- With `flags = "wind"` flags stream to the side the weather's wind blows to: with the wind from the
  right they are drawn mirrored round their pole (the pole stays where it is). With `"game"` (the
  default) and without a weather they stay as in the game.
- `trees` raises the game's own wind, which trees and flags sway by (and which starts the game's
  wind sound): of its 40 steps of still, sway and strong, that share turns strong, and from 0.5
  the still ones sway. At 0 the game's table is back. It drives only animations and that sound.
- Smoke (`smoke`): every half second the burning tiles (fire entities, all of the game's entity
  array: 3000 in vanilla, 6000 in Extreme, read from the game) are gathered into fires
  of tiles within about 3 of each other; a tile with a building on it (`buildings`) counts
  twice. Each puff rises from one of a fire's burning tiles at random (a building's tile twice
  as often, from its roof), so the smoke covers the whole fire; a larger fire's puffs start
  bigger, rise faster and live longer, so it has a tall, wide cloud. The smoke is about equally
  thick over every fire: a fire keeps as many puffs alive as cover its column (as wide as the
  fire and its puffs, as tall as they rise in their life) as thickly as a one-tile fire's,
  `rate` x 1.35 puffs a second at its size; a bigger fire's up to 30 % thicker, and a huge
  fire's at least 0.3 x the square root of its tiles times a one-tile fire's, so a single
  burning building does not take nearly all the puffs. A fire's smoke starts thin (15 % of its full thickness) and
  thickens over its first minute of game time, so a short fire stays see-through. Only flames with
  fuel smoke: a building or a pitch ditch on their tile or next to it; flames left once the
  building is gone die down without new smoke. Only fires on or near the screen share the puffs
  (`max`); one that scrolls into view gets its column at once. A fire wider than about 10
  tiles smokes from each 8 x 8 tile patch on its own, with the whole fire's big, tall puffs. The smoke stays see-through: from how
  deep a fire's puffs overlap, each puff is made as opaque as makes the column 1.3 x `alpha` thick (15 %
  less for small fires), at most 0.6 a puff.
  The smoke builds up while a fire burns: over its first 60 s of game time its puffs live from
  0.6 to 1 times as long and grow thicker. When all fires together want more puffs than `max`,
  each gets that share and makes up for it with thicker puffs. When the
  map turns, each puff moves with the tile it rose from. Puffs rise, drift with the wind, grow 3 to 4 times and
  fade in and out in game time (the game's ticks a second / 50), and are drawn under the
  particles and sheets: the `sprite` picture (its colours and transparency, shrunk to each
  puff's size when the weather is set) or a soft disc of `color`.
- Zooming moves the particles away from the zoom's point (Map Render's `anchorX`/`anchorY`,
  else the middle) by the zoom's change, like flying through them (with `draw = "map"` they grow
  with the zoom too); zooming out, 1 - f x f of them start anew anywhere so the edges fill, and zooming in,
  those pushed off the screen start anew anywhere (fading in), so none pile up at an edge.
- Nights come and go (setting "Nights come and go", on by default; off: always night): every 20
  minutes one, dark for 4 (settings). Dusk is the end of the day before it and dawn the start of the
  day after it, each a share (setting "Length of dusk and dawn", 25 %) of a third of the day: with
  16 minutes of day, 100 % is 5:20 each, 50 % is 2:40, 0 a change at once. A game starts just after
  dawn. Its
  time runs with the square root of the game speed / 50 (0.4 to 2.5 x) and waits while the game is
  paused. Dusk waits while an AI army is on its way to the player and a minute longer, 3 minutes at
  most. The tints, the greying and the lit windows go a share of the way (`NIGHT.level` x "How
  dark the night gets"); the day and night sounds fade with it. Zoomed out past 100 % (a zoom module)
  all lights fade too, down to none at 60 %. Saves keep the time (Map Extensions).
  The map editor's check box shows the full night.
- The night button (setting "Night button in the match", off by default) sits at the top right of a
  match's map area, above Extreme's powers bar: a medal with the moon while the night is on for this
  match, the sun while it is off. A click switches it (eased over 1.5 s; the time of day runs on);
  under the mouse a line beside it tells when the next dusk or dawn comes. A new match starts as the
  setting "Night" says, a save keeps what was clicked. It is drawn and takes clicks only on a match's
  own screens with no dialog open, and hides with Tab like the game's menu. Nothing of it is sent in
  multiplayer.
- The minimap gets darker at night too (setting "Darken the minimap at night (%)", 30 by default, 0
  leaves it alone), with less blue taken away than red, at the night's own pace (dusk, dawn, the
  button). Only the map picture: the dots of units and animals and the view's frame are drawn after it
  and stay bright, and the little pictures of saved maps stay as they are.
- Night is experimental and set up only with the setting "Night" or "Night button in the match" on:
  in a match with the module's setting "Night" on (off by default) or its button clicked, and in
  the map editor while the test panel's "Night" check box is on (with or without a weather), the map
  picture is darkened toward a blue tint, drawn over every other effect but lightning. Light keeps
  it bright in a warm tint, flickering like fire: a torch at the chest of some units: one in every
  five soldiers and workers (setting "One torch for every so many people", 1 to 20) and one more of each group
  that has none of those, so a lone worker has one and a troop a few; it comes up and goes out over
  half a second. Slaves and other fire units always have one (slaves a bigger one), siege engines
  while they are manned, and a burning man or animal gives the most. None for riders, animals and
  assassins, nor for units not drawn (vanished in a gatehouse, or inside a building). Who has none is
  lit by what is near. Someone dying loses their light at once, a body burning down only fades. Also every fire, the campfire before a keep, braziers (always fully lit themselves), burning arrows and burning ballista bolts (a flying one glows itself and
  lights the ground below it more the lower it flies; a landed one starts a fire). A building has only
  the lights of its height map (below); one without a map has none.
  Away from light the picture is greyed toward its luminance (`desaturate`) and tinted; bright fire
  colours (embers, flames, braziers, a burning arrow) keep their own colour near real flames. Light is gathered in
  maps of a cell each 8 x 8 pixels, each light's disc ((1 - q)^2 / (1 + 2 q), q = (distance / radius)^2: soft from the middle out)
  a flat oval, the way the ground lies in the view. A light up on a structure (a unit on a wall or
  tower, a brazier on a wall: 24 world px or more over its ground) goes on the top map only (three
  quarters of its radius, lighting the structure's top around it) and nothing on the ground below.
  Heights go to 767 (a lookout tower's top is 296): the game's lift table ends at 255 and is carried
  on (`LIFTX`). Other lights:
  - the ground map at the light's own place, cut by 16
    rays from the light over the tiles' live heights (walls on them included) and the tall pieces
    the game last drew on them (a building's, 24 px or more over its tile; floors, fields and yards
    are low; not the building the light stands on): past the first tile higher than the light (a
    wall, a hill, a house; two such tiles that touch at a corner close the gap between them) the ground goes dark, blended between the two nearest rays and fading out
    up to 1.5 x the squared distance where the ray stopped (soft shadows; the four wall maps below
  are cut the same way, by walls and hills only, since a building's own walls face its lights);
  - a light up on a wall stands behind the wall's outer face: where the ground before the wall is higher
    than under it, it counts from that ground. The rows of a face more than 213 px over its foot
    (a tag tells no more) stay dark;
  - four wall maps at its ground place, one per facing: left (toward the view's lower left), right
    (lower right), round (trees) and toward the view (walls). Each cell takes the light by how the facing turns
    to it (Lambert, a little wrapped), so a wall or building with the light behind it stays dark,
    and lights beside it reach only the facing toward them; the side facings only from lights in
    front of their ground row (fading in over 24 px), so a worker passing behind a tower does not
    light its base.
  The game's pictures tag every pixel they draw (its height over its ground, its facing, a hash of
  its colour): a building's pieces (renderMap draws it a piece per tile, through its own call that
  hands over the building; the piece's height is kept for its tile, for the rays) by the building's footprint (left of its front corner faces left,
  right of it faces right; towers and gatehouses round, with no hard change at their corner; its
  ground the middle row of its footprint all across, the row of its left and right corners, so a
  light past that row is behind it), a building's low pieces (under 25 rows over their tile:
  floors, crops) as ground, a tall piece's tile diamond (drawn before by another routine: the
  structure's foot) as the piece, renderMap's tile pieces of
  walls facing the view (a wall's picture runs on across its tiles) with the middle row of their
  diamond as ground all across (so a wall's pieces join without steps), other pictures (trees) round with their own bottom as ground, and a picture
  drawn through other calls (an overlay or flag on a building, a wall's crenellations) keeps, pixel
  by pixel, the place and facing of the object's pixel it covers (tagged and still of its colour);
  its other pixels take those of the first of four pixels under it that is (its bottom row's middle,
  quarter and three quarters, then 7/8 up its middle), else their own (round), and a low one (under
  20 rows, the ground's details) none. Each tag is read once (a pixel the next drawn frame does not tag is
  ground, so no old tag matches its colour by chance). The night reads the picture before the weather is
  drawn on it, and only after the map was drawn (a zoom module that skips drawing it some frames
  puts back an older picture, which keeps the last reading; only renderMap's own pictures count as
  drawing it, not the game's markers drawn after the layers), so rain and haze are darkened with what they cover. Smoke is drawn after the night, over its lights. Pictures under 20 rows (the ground's details) stay ground. A
  tagged pixel is lit by the wall map of its facing at its ground, by its height against the lights'
  there (every map cell keeps how high its lights stand over their ground: a unit up on a wall or
  tower stands that high): none from lights 60 world px or more below it, fading to none 120 below
  them; a pixel up on a structure also takes the top map where it is drawn (fading in as the lights
  there stand 16 to 32 world px up), down to the light's feet (4 world px under its torch, then
  fading out over 20), and only behind the front edge of the structure's top it stands on (per
  column of the screen, the lowest edge of the tiles at its height: its building's, else the wall
  tiles about as high), less a parapet of 30 world px (a wall's 20; full from 8 above that, none
  from just under it: what is drawn lower stands in front, a parapet's or the tower's face toward the view, and
  faces away; elsewhere its feet's row), so a torch on a tower lights the tower's top, its floor
  and the inside of its far battlements, not the outside of the near ones nor the face below them; the light heights are blended between cells like the light; the top of a silhouette (nothing drawn 3 rows above it) also takes
  the ground map there, so a torch behind a wall lights its crest (`rim`; not up on a structure). Everything else (terrain, units) is lit by the ground map. 
  Raised ground lies flat at its own height, its sides up to 14 rows high as a slope from foot to top:
  such a pixel takes the ground map's light from where its place would be drawn at the lights' height
  (full for lights up to 10 world px below it or 16 above, none from 36 below or 80 above), so a slope
  is lit across its steps. What a building with a height map draws, the ground tiles under it, its overlays, flags and the smoke
  over it included, is marked as that very building's once it was found the frame before (the tag 0x200, the building's
  index in MLIT): nothing hidden behind it can take its pixels, nor can they take the ground's light
  behind it. Stones, arrows and smoke 20 world px or more up in the air take the light of the ground
  they are over, less the higher they are (none from 72), not of what lies behind them in the view.
  Sounds with `time = "day"` go quiet then, those with `time = "night"` only play then, and those with
  `terrain = "marsh"` follow how much marsh lies round the view.
- The night's cost: what each colour becomes with no light is kept in a table (rebuilt while the night
  falls or lifts), groups of eight pixels without light, height map or flame take it from there, and
  walls, trees and rocks are lit eight pixels at a time where any light reaches their rows at all.
- Lens drops (`lens`) are experimental: they show only with the module's setting "Water drops on
  the lens" on (off by default). They land on the screen while a state with `lens` is on, `rate` x its strength
  a second, mostly small ones, mostly near the screen's edges (its middle stays clearer); some
  run in from above its top edge. A drop that lands on one already there joins it, which grows.
  The drops are modelled on BigWings' (Martijn Steinrucken) "Heartfelt" rain shader
  (shadertoy.com/view/ltffzl), rebuilt here, not copied: every drop, droplet and line of water
  adds its height, smoothstep(.4, 0, d), into one height map for the frame, and where the sum
  passes .3 there is water, smoothstep(.3, 1, sum). So water that touches merges into one body,
  as in the shader, and nothing is drawn twice. Each water pixel shows the clean picture moved
  along the water's slope (128/256 px across and 92/256 up or down per step of the slope, at
  most 16 px), lit by it (brighter facing the upper left), and blended in by the water's
  strength; at the rim the slope and strength are nothing, so drops melt into the picture
  without outlines. Only the 32 x 32 pixel tiles with water are worked on. A sitting drop sits for its `life`, then a big one (the upper half of the
  sizes) may run down (`slide` odds) and the rest dry up. A running drop creeps slowly, then
  darts down (at `speed`, bigger ones faster), swaying sideways a little as it goes. It leaves
  a line of water behind, like the shader's trail: as wide as its radius at its middle,
  narrowing steadily to nothing in five to seven seconds, so the line tapers off behind it; and
  a line of droplets on it (about three radii apart, up to three quarters of its size) that
  shrink as they dry, gathers the drops in its way (their water adds up: a size larger once it
  has gathered about its radius, and it runs farther), and shrinks as
  it goes until it stops and dries. With `fine`, tiny static droplets (sizes 2 to 6) pop up a
  second over the lens too, each sitting for one to three times the longest `life`, then
  shrinking as it dries; they never run, wait for a running drop to pick them up, and take at most three quarters of
  `max`. 15 % of new drops run in from above the screen. They are drawn
  last, in real time (paused, they wait).
- Heat shimmer (`heat`) makes the map picture ripple like the air over hot ground while a state
  with `heat` is on, the way games fake it: each spot shows the picture moved by
  d = (2N - 1) x (1, 0.4) x strength, N a smooth noise map (made at start, it wraps) read in two
  layers that rise up the screen at their own scales and speeds, so the ripples look organic and
  keep changing. Sideways up to `amount` pixels, up or down one row at the strongest; `size`
  scales the ripples, `speed` their rise. Strength comes in slow patches (half to full), fades
  out over 32 pixels at the map area's edges, and fades with the zoom: full from zoom 0.75 in,
  nothing (and no cost) at 0.35 and out. It works on blocks 8 pixels wide and one row high: what
  stays the same for a frame (each block's patch, fade and noise column) is worked out once per
  frame, so a frame costs one copy of the map area plus a few sums per block (well under one
  sheet). It is drawn first, before the smoke, particles and sheets, so only the map shimmers.
- A lightning flash blends the map area toward its colour over half a second: a stroke,
  a short dark gap, a second stroke and its afterglow. Flashes come at random times while a state
  with `lightning` is on, each 60 to 100 % of `lightning.alpha` strong, in real time.
- With Map Extensions (`map-extensions`), a save keeps its weather (section `map-weather`,
  `weather.txt`): the states by name, the values shown and where their fade went, what was left
  of each timer, the wind and the sheets' places. Loading it shows that weather at once and goes
  on from there; fires get their smoke columns as they would be by then. A state the preset no
  longer has starts the weather anew. Without Map Extensions every load starts the weather anew.
- A new game (or a load that starts the weather anew) fades the start state in from nothing
  (`newGame = "fade"`, the default), or shows it at once and draws the weather's random numbers
  anew from the clock (`"fresh"`).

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
      { name = "rain",             -- optional: for states' `layers` (several layers may share one)
        optIn = false,             -- optional: true = only in states whose `layers` name it
        share = 60,                -- how often a particle is in this layer (relative)
        size = { 1, 1.5 },         -- width in pixels (1..16), a random one per particle
        stretch = 1,               -- height = width x stretch (1..16)
        slant = 0,                 -- optional: how far a streak leans with the wind (0..2)
        steady = false,            -- optional: true = storm turbulence and lift leave it alone, so
                                   -- it falls in straight lines (rain)
        depth = 0,                 -- optional: share of its particles hidden at the bottom of the
                                   -- screen, none at the top, so it looks denser far off (0..0.9)
        soft = 0,                  -- 0 = hard edge, 1 = fades from the middle (0..1)
        alpha = 0.7,               -- opacity (0..1)
        color = { 210, 180, 130 }, -- optional: this layer's own colour (else the particles' color)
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
      lift = 1,                    -- updrafts that slow the fall, briefly lifting at the peaks (0..1)
      sheets = { fog = 0.5 },      -- optional: each sheet's strength by name (0..1, 0 if not named)
      lightning = { 10, 30 },      -- optional: seconds between lightning flashes (1..3600)
      lens = 0.5,                  -- optional: strength of the lens drops (0..1, 0 by default)
      heat = 0.5,                  -- optional: strength of the heat shimmer (0..1, 0 by default)
      haze = 0.15,                 -- optional: faint fog in the particles' colour over the top of
                                   -- the screen, fading out 45 % down (0..1, 0 by default)
      trees = 1,                   -- optional: how hard trees and flags sway (0..1, 0 = the game's own)
      layers = { hail = 1, rain = 0.3 },  -- optional: each named layer's weight (0..1)
      shade = 0.5,                 -- optional: sheets with `dark` take that much of it (0..1)
      cover = 0.5,                 -- optional: how much sheets with `cover` thicken (0..1)
      sounds = { rain = 1 } },     -- optional: each sound's strength by name (0..1)
  },
  sheets = {                       -- optional, 0 to 12, drawn in this order
    { name = "fog",
      image = "ucp/plugins/myPlugin/weather/fog.tga",
                                   -- uncompressed TGA, square, 16 to 1024 pixels and a power of
                                   -- two: 8-bit grey (the grey is the opacity) or 32-bit (the alpha is)
      color = { 200, 205, 210 },   -- r, g, b
      alpha = 0.4,                 -- opacity at strength 1 (0..1, 0.3 by default)
      blend = "mix",               -- optional: "mix" (toward its colour, the default) or "brighten"
                                   -- (each pixel x (1 + colour x strength): lights gain most, darks stay dark)
      texel = 4,                   -- world pixels per texture pixel (1..32, 4 by default)
      depth = 1,                   -- how far it moves with the view (0..4, 1 = on the ground)
      wind = 0.3,                  -- how strongly the wind moves it (0..4, 1 by default)
      drift = { 0.1, 0 },          -- its own move across and down (-20..20 each, 0 by default)
      zoom = { 0.5, 1 },           -- optional: full at the first zoom, gone at the second (0.1..8)
      dark = { 90, 95, 110 },      -- optional: its colour at a state's `shade` 1
      cover = 2,                   -- optional: how far it thickens at a state's `cover` 1 (0..4)
      terrain = { wet = 2,         -- optional: thickness over water, marsh and moat (0..4, 1)
        near = 4,                  -- tiles it takes to fade back around them (0..16, 3)
        dunes = 1,                 -- optional: thickness over large dune fields (0..8, 1)
        high = { 30, 70 } } },     -- fades out between these ground heights (0..255)
  },
  lightning = { color = { 235, 240, 255 }, alpha = 0.4,  -- optional (0.35 and white-blue by default)
    thunder = { file = { "ucp/plugins/myPlugin/weather/thunder1.wav",  -- optional: a path or a list
        "ucp/plugins/myPlugin/weather/thunder2.wav" },
      volume = 0.9,                -- (0..1, 0.9 by default)
      delay = { 0.3, 3 } } },      -- seconds after the flash (0..20, 1)
  sounds = {                       -- optional, 0 to 8: WAV files (PCM or ADPCM)
    { name = "rain", file = "ucp/plugins/myPlugin/weather/rain.wav",  -- a path or a list of them
      volume = 0.6,                -- at strength 1 and zoomed in (0..1, 0.6 by default)
      zoom = { 0.5, 1.5 },         -- `far` at the first zoom (out), `near` at the second (in) (0.1..8, 1)
      far = 0.3,                   -- the volume share zoomed out (0..1, 0.3 by default)
      near = 1,                    -- the volume share zoomed in (0..1, 1 by default; lower than
                                   -- `far` for a sound that is louder zoomed out, like wind)
      time = "any",                -- optional: "day" = silent at night, "night" = only at night
      terrain = "any" },           -- optional: "marsh" = as loud as there is marsh round the view
  },
  night = {                        -- optional: the look of the experimental night
    dark = { 0.45, 0.5, 0.66 },    -- r, g, b multipliers away from lights (0..2)
    light = { 1.2, 0.86, 0.5 },    -- r, g, b multipliers at full light (0..2)
    torch = { radius = 96, strength = 0.62 },    -- a unit's torch (world px, 0..1)
    slave = { radius = 130, strength = 0.78 },   -- a slave's or other fire unit's
    engine = { radius = 120, strength = 0.66 },  -- a manned siege engine
    burning = { radius = 190, strength = 1 },    -- a burning man or animal
    fire = { radius = 210, strength = 0.95 },    -- every fire
    brazier = { radius = 150, strength = 0.6 },
    arrow = { radius = 42, strength = 0.9 },     -- the ground below a burning arrow
    desaturate = 0.55,             -- how far the dark is greyed (0..1)
    rim = 0.45,                    -- a silhouette's crest takes this share of the light behind it
    models = "....depth" },        -- buildings lit from a height map: a file of them or a list of
                                   -- files (see below)
  smoke = {                        -- optional: smoke over fires
    color = { 30, 28, 27 },        -- r, g, b (without a sprite)
    sprite = "ucp/plugins/myPlugin/weather/smoke.png",  -- optional: a puff picture, PNG or 32-bit TGA,
                                   -- transparent around the puff (shrunk to at most 128 px a side)
    alpha = 0.4,                   -- a big fire's smoke column is at most 1.3 x this opaque (0..0.65); puffs are as opaque as that needs
    rate = 1,                      -- how many puffs (0.1..10)
    height = 1,                    -- how long puffs live, so how tall columns get (0.2..5)
    max = 256 },                   -- at most this many puffs (8..256, 256)
  heat = { amount = 2,             -- optional: heat shimmer; rows slide sideways at most this many pixels (1..4, 2)
    size = 24,                     -- scale of its ripples and patches (8..128, 24)
    speed = 1,                     -- how fast it ripples (0.1..4, 1)
    fire = 1 },                    -- the hot air over fires (0..1, 1; needs smoke): it shimmers
                                   -- above every burning fire, in any weather
  lens = {                         -- optional: rain drops on the camera lens
    size = { 6, 24 },              -- size (1..32, 4): a drop's radius is 0.75 x its size in pixels
    max = 600,                     -- at most this many drops and stream pieces at once (1..768, 32)
    rate = 2,                      -- new drops a second at strength 1 (0..60, 3)
    fine = 40,                     -- tiny static droplets a second at strength 1 (0..200, 0 = none)
    slide = 0.5,                   -- odds that a big drop runs down (0..1, 0.5)
    speed = { 40, 140 },           -- how fast it runs, pixels a second (5..400, 60)
    life = { 1.5, 5 },             -- seconds before it runs or dries (0.2..60, 4)
    alpha = 1 },                   -- opacity (0..1, 1)
  start = "light",                 -- state at the start of a map
  motionStart = 0.5,               -- storm motion grows from this density to density 1 (0..0.99)
  variation = 0.15,                -- optional: density and wind change by up to this share
                                   -- across the map (0..0.5, 0 by default)
  pressure = {                     -- what happens on the map tilts the weather (all optional)
    attacks = { 2, 4 },            -- the bias for 1, 2, ... attacking lords (1..100); the last
                                   -- one holds for more; 1 is the plain drift
    linger = { 20, 40 },           -- how long a bias or a signal stays after it ends
    states = {                     -- each named state's factor per signal at level 1, 2, ...
      storm = { attacks = { 2, 3, 6 }, battle = { 1.5, 4 } },  -- (0..100; the last one holds
      none = { fires = 0.5 } } },  -- for higher levels; above 1 raises, below 1 lowers)
  windChange = { 20, 40 },         -- how often the wind picks a new direction and strength
  windEase = 3,                    -- how long the wind takes to change
  windTurn = "flip",               -- "flip": the wind blows across the screen and a change keeps
                                   -- its side or (1 in 4) turns to the other; "round": it blows any
                                   -- way, across and up or down the screen, and turns by up to
                                   -- about 70 degrees, now and then 150, so it swings round
                                   -- through the diagonals
  draw = "map",                    -- "map" or "screen": where the particles are drawn (above)
  blend = "plain",                 -- "plain" or "dither": the particles' blend (above)
  timing = "real",                 -- "real" or "game": the states' clock (above)
  pause = "run",                   -- "run" or "wait": the weather in a paused game (above)
  newGame = "fade",                -- "fade" or "fresh": how a new game starts the weather (above)
  flags = "game",                  -- "game" or "wind": flags as the game draws them or streaming
                                   -- with the wind (above)
}
```

**Buildings with a height map** (`night.models`). The view's angle is fixed, so a pixel's height
over the ground gives its place in 3D. A building with such a map is lit by its distance from each
light and whether it faces it, with walls, hills and other buildings between them keeping the light
out; a fire on it or at its walls lights it from all sides. Its own flames, lamps and lit windows are
drawn over the darkened picture and light it and the ground round it. The module finds a building on
the map by its picture's colours and lights only the pixels that still have them, so what stands in
front stays as it is; a pack that changes the .gm1 needs new models.
What the game draws over such a building (its extra pictures, a pack's) takes the light of the pixels
it covers. So do the game's animations over a building (workers and the like). One that stands clear
of the picture can have a model of its own instead (the building's type + 256): a surface as large as
all its frames, with the building's lights on it - the workers in opened-up workshops, a mill's sails
and its opened-up inside (such a surface's own lights burn only while the game shows it opened up: its
picture at +0x3C), a siege tent. Goods in an armoury or granary take one even light each, that of the
floor where they stand.

One file holds all of a pack's models. It is copied to memory as it is, so many models load at once.
Each model is cut into patches of about 4 x 4 pixels that share a place and a facing; a building's
light is worked out patch by patch every fourth frame and kept in between, and only for buildings in
view. All numbers are little-endian; places count from the file's start; every block starts at a
multiple of 16.
- Header (32 bytes): `MWDM`, 2 (the version), the number of models, the file's size, the place of the
  animations' table (dwords), 0s. The models' records of 208 bytes follow.
- The animations' table: 16 bytes for each building type 0 to 255: where the game's two calls that draw
  a building's animations can draw at all (words x, y, w, h each; w = 0: none), from the place of the
  tile they are called for, in the normal view's px. The first call draws the frames at +0x38 to +0x44
  and +0x5C, the second the one at +0x1C.
- A record (dwords): +0 the building's type; +4 its look (the word at +0x284 of a building; -1 = any;
  of a workshop its variation, 0 to 7 with the map's turn taken off or 8 free standing, + 9 opened up,
  as the game shows it while the worker is inside; with bit 16 the number of the picture it shows, 1 the
  sheet's first); +8 tiles along a side; +12 its height as a shadow caster; +16 bits: 1 = its lights burn only while
  the woman or a child of the house is home (always in multiplayer), 2 = a workshop, 4 = an
  animation's surface (see above), 16 = its look is the picture's number; its lights burn only (and some
  seconds longer) while 8 = someone is inside, 32 = the second call's animation runs, 64 = one of
  the first call's does, 128 = a soldier stands on it or in it; the upper 16 bits: from which frame on that of 32 counts; +20 patches / 4; +24 the patches'
  floats, seven rows (x lower right, y lower left, z up from the ground's back corner, a tile's side
  being 22.627 and a px of height 1.155; the facing x, y, z; the lowest height a light needs to reach
  it, in px, -1000 = any), patch 0 unused; +28 the light of its own lights on each patch, a row of
  bytes for each light, 255 = 1.5 x full; +32 its lights; +36 half its side in tiles (float); +40 0;
  +44 frames of `glow`, 8 a second; +48 number of lights (0 to 4); +52, +56 the ground's middle in
  the picture (px); +60 the picture's width; +64, +112, +160 its layouts.
- A light (32 bytes): 0, 0, strength x 256, its radius on the ground (0 = none), its strength there
  x 256, how much it flickers x 256, its place from the building's middle in tiles (two floats). The
  upper halves of the 4th, 5th and 6th are for the people in or on the building, who take its light
  too: how far it reaches (22.627 a tile), its height over the ground (px), its brightness x 256
  (reach 0: they take none).
- A layout (48 bytes), for the normal view and for the zoomed-out one with the picture's top on an
  even and on an odd row (that view skips every second row and column of each piece): rows; runs of
  eight pixels; the rows (words first run's column / 8, runs; dword the first run's number); the runs'
  colours (5-5-5, 0x8000 = nothing; 16 bytes of 0 before them); their patches (words); 64 sample
  pixels (words x, y, colour 5-5-5, 5-6-5); glowing pixels; those (as the samples); their colours for
  each frame (5-6-5 x 65536 + 5-5-5, bit 15 = half over what is there, all ones = nothing). A glowing
  pixel with bit 15 of its y set hangs free (a chandelier): people behind it do not hide it. The sample
  pixels must not lie where an animation always covers the building.

**Small pictures with a height map** (`night.sprites`): crenellations, rocks, trees, bushes, goods and
crops. Each of their pixels has a facing and a height, so a light behind them leaves their front dark.
Cliffs and walls need no file: the module takes their heights from the map, and light from the ground
fades out toward ground that lies much higher (and the other way round), so a man at the foot of a
cliff or wall does not light its top or what stands there. A light on raised ground also lights the walls
and other upright things on lower ground beside it (up to 4 ground heights for each light). A church counts as occupied while its priest
says mass (unit type 33 in state 2).
- Header (32 bytes): `MWSP`, 1 (the version), the number of records, the file's size.
- A record (24 bytes, words unless noted): the .gm1's number; the picture in it from 0; bits: 1 = a
  tile's tall piece, 2 = a tile's diamond, 4 = a piece of a wall; width; height; the lowest height;
  the places of its rows and of its pixels (dwords); 4 bytes free.
- A row (4 bytes): its first step of 8 columns, how many steps, where they start in its pixels / 8 (word).
- A pixel: 0 = nothing, 1 = flat at the height it stands on, else ((height - lowest) / 4 + 1) x 4 + facing
  (0 round, 1 lower left, 2 lower right, 3 the view).

- The last seven fields choose between two ways of the same system; each defaults to the first
  value, so a weather that sets none of them is drawn and timed as Map Weather 1.0.0 drew it.
  `draw = "screen"`, `blend = "dither"`, `timing = "game"`, `pause = "wait"`, `windTurn =
  "round"` and `newGame = "fresh"` give the weather of Map Weather 1.0.1 to 1.0.3. Every other
  field works with either choice.

- The weather always drifts through its states by `next` and `dwell`. Pressure only tilts the
  drift with a bias b: each next state's weight is multiplied by b ^ (how many states later in
  `states` it is than the current one, negative for earlier ones), and the dwell is multiplied
  by b for the last state, 1 / b for the first, and b ^ -1..1 on a sliding scale between. When
  b changes, the current state's remaining dwell follows. With b above 1 strong states come
  more often and last longer, but weaker ones still come, so `next` must allow steps both ways.
- An attacking lord is an AI lord attacking the local player from the moment its army sets out
  (AI attack phase 3) until it turns back (phase 7 and later), while the game's AI scheduler
  still runs it. More attackers raise the bias at once; fewer lower it after `linger`.
- `pressure.states` gives single states factors by signal. The signals and their levels:
  `attacks` the attacking lords (as above), `battle` the game's battle music (1 while it plays,
  2 when the game rated the enemy army as large), `fires` the game's count of burning fires. At
  level n a state's factor is its n-th value (the last for higher levels; 1 at level 0); a
  state's weight among the next states and its dwell are multiplied by the product of its
  factors, on top of the bias. A level rises at once and falls after `linger`. A weather without
  `pressure.states` reads no signal.
- `variation` follows the view's place on the map: a smooth field with about 2048 world pixels
  between its random values, the same in every game. It scales the density (never above the
  state's full count) and shifts the wind's direction.
- A cross-fade changes density, speed, size, wind and storm motion together. Particles above
  the new count fade out over about a second (and are drawn until they have faded), new ones
  fade in from nothing, and every particle follows the size change. A frame's time fades the
  particles toward the count of the frame before, so one long frame does not finish a fade.
- Density depends on the map area, so all resolutions look alike.
- Particle shapes are drawn from these numbers when the weather is set. The only image files are
  the plugin's sheet textures, read when the weather is set; a sheet whose file is missing or
  not in the format above stays off with one ERROR, and the rest of the weather runs.
- A sheet at strength 0 (or faded out by its zoom) costs nothing but its move. Otherwise it and a
  flash are blended over every pixel of the map area with the dithered SSE2 blend.
- Each particle's shape is blended eight pixels at a time with SSE2 (a CPU
  feature every Windows since 8 requires); only the slots of live particles are visited.
- Storm motion does not repeat: gusts ease between lulls and random strengths every 2 to 6 s,
  and the eddy field's three waves change speed, and the turbulence its strength, every 4 to
  12 s (motion time, so faster at higher game speeds). Eddies lie on the map and move neighbouring particles together; an updraft rises at most
  at 1/8 of the particle's fall speed. With `motionStart` 0 it follows the state's values alone.

## Game sites

The map picture, the view's scroll position, the zoomed-out flag and the screen layer come from
Map Render. Map
Weather finds more sites with `core.AOBScan`; each matches once in both 1.41 executables
(Crusader `Stronghold Crusader.exe`, Extreme `Stronghold_Crusader_Extreme.exe`). If `music` is
missing, the weather stays off with one ERROR. The game speed takes `pause` and `tick`, or with
Time Provider `pause`, `speedRange` and `speed`; if one is missing, the particles move in real
time with one ERROR. `attacks` is scanned only for a weather with `pressure.attacks` or the
`attacks` signal; if it is missing or its fields do not agree, attack pressure stays off with one
ERROR and the weather runs without it. `battle` is scanned only for the `battle` signal and
`fires` for the `fires` signal (or smoke); a signal whose site is missing stays at level 0 with
one ERROR. A Map Render without the view's position turns the weather off with one ERROR.
`layers`, `lift` and `orientation` are scanned only for a sheet with `terrain`; if one is missing,
the sheets ignore the terrain with one ERROR. `orientation` is also scanned for any sheet. `wind`
is scanned only for a state with `trees`; if it is missing, trees keep the game's wind with one
ERROR. The `sound` sites are scanned only for `sounds`; if one is missing, the sounds stay off
with one ERROR. `fires`, `entityMax` (and the terrain sites) are scanned only for `smoke`; if one
is missing, the smoke stays off with one ERROR. Without `menuMouse` the map editor has no test
panel (WARNING).

| Name | Where | Use |
|---|---|---|
| `music` | head of `handleBattleEndMusicTransition` (Crusader 0x47AF50, Extreme 0x47B120) | Read: the game mode (+1); for the `battle` signal the music state (+33: +0x00 5 while battle music plays, +0x10 1 for a large army, +0x18 1 once it ends). |
| `battle` | head of the function that starts the battle music (0x47AB10, 0x47ACE0) | Checked, for the `battle` signal: it writes the same music state fields (+2, +42, +52, +58). |
| `tick` | `determineGameTicksToPerform`, after its tick period is set (0x487B53, 0x487C63) | Patched: the 6-byte `mov [..], edi` at +16 becomes a jump to code that stores `ecx`, the tick period in ms after the single-player speed or the multiplayer speed and its catch-up, and then runs the `mov`. |
| `modal` | a modal dialog check (0x424DAE, 0x424DBE) | Read: the open dialog's id (+2; -1 none, 5 the pause menu, 6-13 and 29 the dialogs opened from it); without it the weather goes on in the pause menu (WARNING). |
| `pause` | the game loop's pause check (0x57C6E1, 0x57CB0D) | Read: the pause flag (+2). Patched, for the sounds: +0xA7 (0x57C788, 0x57CBB4), the loop's last check where both its paths meet (`cmp [..], ebp`, 6 bytes), calls the sounds' watch first. |
| `speedRange` | the game speed's range and value (0x491FD0, 0x492130) | Read, with Time Provider: the game mode (+1; 0 or 99 = single player) and the multiplayer game speed (+39). |
| `speed` | a read of the single-player game speed (0x43416C, 0x4343AC) | Read, with Time Provider: the single-player game speed (+9). |
| `layers` | the terrain layer reads in a tile loop (0x4B5AD6, 0x4B5C46) | Read, for a sheet with `terrain`: the tiles' logic flags (+3); with `dunes` also the second logic layer 0x4EE80 after them (a byte per tile, 0x40 = dunes; OpenSHC's TileMapState LogicLayer +0x165160, Logic2Layer +0x1B3FE0, the same in both exes). |
| `lift` | `renderMap`'s raise of a tile by its height (0x4E9AC8, 0x4E9E58) | Read, for `terrain`: the tiles' heights (+10) and the lift per height (+17). |
| `minimap` | `drawMinimap`, after the map picture is copied (0x4B6B6C, 0x4B6CDC) | Patched, for the night: the 7-byte `cmp byte [Alt + R], 0` at +44 becomes a jump to code that darkens the picture just copied, then does the test. |
| `matchScreen` | A test of the screen shown (VAN 0x46BB80) | Read, for the night button: the screen's number (+2; 0xE and 0x10 are a match's). |
| `menuMouse` | `handleMenuElementsCallbacks` (0x4F4330, 0x4F46C0) | Read, for the editor's test panel and the night button: the mouse (+0x1A, behind `B9` at +0x19; +0x10, +0x14 its x, y, +0x34 a left click). |
| `orientation` | head of the view orientation's tile walk (0x4E5E20, 0x4E61B0) | Read: the view's orientation (+1), for `terrain` and to move sheets and smoke with a turn of the map. |
| `wind` | `updateWind` (0x4F3730, 0x4F3AC0) | Read, for a state with `trees`: the 40 wind strengths (+0x43), written while `trees` is above 0. |
| `fires` | `recountActiveFires` (0x401620 in both) | Read, for `smoke` and the `fires` signal: the fire counter (+11); 0x10 before it the entities' highest + 1 (+4) and from +0x14 the entities (0xE8 bytes: +0x28 state, 2 = active, +0x2A type, 9 = fire, +0x4C tile). |
| `units` | the unit loop's bound (`cmp edx, [UnitsState]`) | Read, for the night: UnitsState (+6): +0 the units' highest + 1, units from +0x614 (0x490 bytes). |
| `unitMax` | the unit array's length (2500 / 10000) | Read, for the night (+2). |
| `entityPicture` | renderMap's three calls that draw a flag, smoke, a stone or an arrow (+0x19, +0x2F, +0x42) | Patched for the night: each call through a wrapper that marks what it changed; the routine called before (another module's too) stays the one called. So are the calls that draw the small flags (gm 0xBD) on buildings. |
| `blit` | the game's TGX picture routine (0x44D3D0 / 0x44D600) | Read: the zoomed-out view's flag (+0x27). Patched for the night: at +0x1A (after the bytes Map PNG looks for) a jump that tags what it draws on the map. |
| `bldArray` | a read of a building's type (`movsx ecx, word [ecx+array+0xD2]`) | Read, for the night (+3, - 0xD2): buildings, 0x32C bytes each, 2000. |
| `bidmap` | The building on each tile (+4, a word a tile) | Read, for the night: renderMap draws a building as one piece per tile, each faced by its whole building. |
| `tilecall` | renderMap's call of the picture routine for a tile's piece (+5 its return address; the tile in its ebp) | Compared, for the night. |
| `liveh` | The tiles' live heights (+9, walls on them included; +2 the base heights) | Read, for the night: its rays stop at walls, and a unit on a wall stands that high. |
| `flat` | renderMap's test of the two flattened-view flags | Read, for the night (+2, +10): in the flattened view lights sit at the ground's height 8, where the game draws everything then. |
| `entityMax` | the entity slot search (0x4082A0, 0x4082B0) | Read, for `smoke`: the entity array's length (+12: 3000, 6000 in Extreme). |
| `buildings` | `UpdateTunneler` (0x54E6C0, 0x54EAE0) | Read, for `smoke`: the building on each tile (+0x8E7, a word per tile, behind `0F B7 0C 45` at +0x8E3); when Improved Tunnelers has patched that spot, 0x9D850 after the logic layer of `layers` (OpenSHC's TileMapState: BuildingLayer +0x2029B0, LogicLayer +0x165160, the same in both exes); without either burning buildings smoke like other fires (WARNING). |
| `soundManager` | a call of the game's ambient sound (0x44A0F0, 0x44A320) | Read, for `sounds`: the sound manager (+3; +4 its Miles digital driver, +8 sound on). |
| `soundVolume` | the sound manager's sample volume (0x479CF0, 0x479EC0) | Read: the effects volume field (+0x30, 0..100), `AIL_set_sample_volume` (+0x5A) and `AIL_set_sample_loop_count` (+0x8B). |
| `soundFile` | the sound manager's sample start (0x479DF0, 0x479FC0) | Read: `AIL_set_named_sample_file` (+0x3F) and `AIL_start_sample` (+0x59). |
| `soundStatus` | the sound manager's sample status (0x479D90, 0x479F60) | Read: `AIL_sample_status` (+0x29). |
| `soundAlloc` | the sound manager's start-up (0x47C483, 0x47C653) | Read: `AIL_allocate_sample_handle` (+0x0F). |
| `soundDriver` | the same start-up (0x47C426, 0x47C5F6) | Checked: the driver is kept at the manager's +4. |
| `attacks` | the AI's taunt to the player it attacks (0x4D07C0, 0x4D0A10) | Read: the local player (+45) and the players' data (+0x2300 at +30, +0x2BD8 at +70, which must agree). Per player 1..8 (0x39F4 bytes each): +0x2300 AI type, +0x2210 and +0x2244 (0 while the AI scheduler runs it), +0x2BA4 attack phase, +0x2BD8 attacked player. |

## Other modules

- The layer only draws. Apart from the wind table (`trees`), which only animations and the wind
  sound read, it writes no game state and has its own random numbers, so games,
  multiplayer and replays stay in sync. Its random numbers start from the clock at every map
  start, so each game gets its own weather.
- Time Provider (`timeprovider`) runs the game's ticks itself and ends `determineGameTicksToPerform`
  before `tick`; it does not give the tick rate. With it active, Map Weather neither scans nor
  patches `tick` and follows the game speed setting instead, without a multiplayer game's
  catch-up. Its other sites lie outside Time Provider's, and the bytes `tick` patches lie after
  the ones Time Provider reads there.
- Improved Tunnelers puts its red mark in place of renderMap's call for a tile's top and makes that call
  itself; the night then takes the call in its code. Interface and Visual Fixes' tower doors go through
  the call for a side under a building; the night's own code calls that one. Its fallen trees change six bytes of
  the tree code, which the night's search leaves open. All three may load before Map Weather.
- Building Overlays (1.1.17 or later) draws goods and overlays again in strips of its own. The two share
  32 bytes (`modules["building-overlays"]:getGoodsMark()`): it notes there which goods pile or building
  the strip it draws belongs to, and calls the night's code around strips drawn in a pack's colours, so
  mill sails and goods are lit as what they are. With an older version they are lit as the ground.
