-- The map editor's weather test panel, at the top right of the screen: "Match weather" plays the
-- weather as it runs in a match, and one radio button per weather state holds that state. Only
-- one of them is on at a time; clicking the one that is on turns the weather off again. With the
-- night drawn (ctx.night) a last check box turns it on and off, with or without a weather.
--
-- Lua draws the panel into a picture (a dword a pixel: the colour in the screen's format, the
-- strength 0..32 above it) whenever it changes; T.panel blends it onto the screen each frame and
-- T.winproc takes the clicks on it, so the editor under it never sees them. The text is the
-- game's own small font, read from gm/font_stronghold.gm1.
--
-- E.button is the match's night button, in the same corner and drawn and clicked by the same code: a
-- medal with the moon while the night is on for this match, with the sun while it is off; under the
-- mouse a line beside it says so and when the next dusk or dawn comes.

local E = {}

local PAD, ROW, BOX = 6, 18, 11
local FONT_FILE = "gm/font_stronghold.gm1"
local SMALL_FIRST = 159          -- the small font's "!" (its glyphs run from "!" to "~")
local SPACE = 4

local BACK, BACK_ALPHA = { 0, 0, 0 }, 0.6
local EDGE = { 184, 160, 110 }
local TEXT = { 232, 222, 192 }
local PICKED = { 255, 214, 92 }
local TITLE = { 200, 180, 140 }
local HOVER = { 255, 240, 200 }

-- the small font: glyphs by character code, each { w, h, top (rows above the baseline), cov }
local function loadFont()
  local f = io.open(FONT_FILE, "rb")
  if not f then return nil, "cannot open " .. FONT_FILE end
  local d = f:read("a")
  f:close()
  if #d < 88 + 5120 then return nil, FONT_FILE .. " is too short" end
  local num = string.unpack("<I4", d, 13)
  local pos = 88 + 5120
  local base = pos + 24 * num
  local glyphs = {}
  for c = 33, 126 do
    local i = SMALL_FIRST + c - 33
    if i >= num then return nil, FONT_FILE .. " has fewer glyphs than expected" end
    local off = string.unpack("<I4", d, pos + 4 * i + 1)
    local size = string.unpack("<I4", d, pos + 4 * num + 4 * i + 1)
    local h0 = pos + 8 * num + 16 * i + 1
    local w, h = string.unpack("<I2I2", d, h0)
    local top = string.unpack("<I2", d, h0 + 10)
    local cov = {}
    local at, stop = base + off + 1, base + off + size + 1
    local x, y = 0, 0
    local function put(p)
      if x < w and y < h then
        local v = math.max((p >> 10) & 31, (p >> 5) & 31, p & 31)
        cov[y * w + x + 1] = v / 31
      end
      x = x + 1
    end
    while at < stop do
      local b = d:byte(at)
      at = at + 1
      local n, kind = (b & 31) + 1, b >> 5
      if kind == 0 then
        for _ = 1, n do put(string.unpack("<I2", d, at)); at = at + 2 end
      elseif kind == 2 then
        local p = string.unpack("<I2", d, at)
        at = at + 2
        for _ = 1, n do put(p) end
      elseif kind == 1 then
        x = x + n
      elseif kind == 4 then
        x, y = 0, y + 1
      else
        break
      end
    end
    glyphs[c] = { w = w, h = h, top = top, cov = cov }
  end
  return glyphs
end

-- how far the next letter is (the hook of an "f" reaches over it)
local function advance(c, g)
  if not g then return SPACE end
  return c == 102 and g.w - 1 or g.w + 1
end

local function textWidth(font, s)
  local w = 0
  for k = 1, #s do
    w = w + advance(s:byte(k), font[s:byte(k)])
  end
  return w
end

-- A picture to draw on: over(x, y, colour, strength), text(x, baseline, string, colour),
-- clear(colour, strength), and store(core, at, is565), which writes it to memory for T.panel (a dword a
-- pixel: the colour in the screen's format, the strength 0..32 above it).
local function canvas(W, H, font)
  local C = {}
  local R, G, B, A = {}, {}, {}, {}
  function C.over(x, y, col, k)
    if k <= 0 or x < 0 or y < 0 or x >= W or y >= H then return end
    if k > 1 then k = 1 end
    local i = y * W + x + 1
    -- (over what is there, itself only as strong as its share: a faint edge keeps its own colour)
    local a = A[i] + (1 - A[i]) * k
    local s = k / a
    R[i] = R[i] + (col[1] - R[i]) * s
    G[i] = G[i] + (col[2] - G[i]) * s
    B[i] = B[i] + (col[3] - B[i]) * s
    A[i] = a
  end
  function C.text(x, baseline, s, col)
    for k = 1, #s do
      local g = font[s:byte(k)]
      if g then
        local top = baseline - g.top
        for gy = 0, g.h - 1 do
          for gx = 0, g.w - 1 do
            local v = g.cov[gy * g.w + gx + 1]
            if v then C.over(x + gx, top + gy, col, v) end
          end
        end
      end
      x = x + advance(s:byte(k), g)
    end
  end
  function C.clear(col, k)
    for i = 1, W * H do R[i], G[i], B[i], A[i] = col[1], col[2], col[3], k end
  end
  function C.store(core, at, is565)
    local bytes = {}
    for i = 1, W * H do
      local r, g, b = math.floor(R[i] + 0.5), math.floor(G[i] + 0.5), math.floor(B[i] + 0.5)
      local c
      if is565 then
        c = ((r >> 3) << 11) | ((g >> 2) << 5) | (b >> 3)
      else
        c = ((r >> 3) << 10) | ((g >> 3) << 5) | (b >> 3)
      end
      local a = math.floor(A[i] * 32 + 0.5)
      local j = 4 * (i - 1)
      bytes[j + 1], bytes[j + 2], bytes[j + 3], bytes[j + 4] = c & 0xFF, c >> 8, a, 0
    end
    core.writeBytes(at, bytes)
  end
  return C
end

-- "sandFog" -> "Sand fog"
local function label(name)
  local s = name:gsub("(%l)(%u)", function(a, b) return a .. " " .. b:lower() end):gsub("[_-]", " ")
  return s:sub(1, 1):upper() .. s:sub(2)
end

---@param ctx table core, D, OFF, u32, w32, s32, mouse (MouseState), colorMode (its address), states
function E.new(ctx)
  local font, err = loadFont()
  if not font then return nil, err end
  local core, D, OFF, u32, w32, s32 = ctx.core, ctx.D, ctx.OFF, ctx.u32, ctx.w32, ctx.s32
  local names = {}
  for k, st in ipairs(ctx.states) do names[k] = label(st.name) end
  local title, match, nightText = "Weather test", "Match weather", "Night"
  local extra = ctx.night and 1 or 0
  local widest = math.max(textWidth(font, title), textWidth(font, match), textWidth(font, nightText))
  for _, s in ipairs(names) do widest = math.max(widest, textWidth(font, s)) end
  local W = math.max(130, PAD * 2 + BOX + 6 + widest + 4)
  local H = PAD * 2 + ROW * (2 + #names + extra) - 2
  local ascent = 0
  for c = 65, 90 do ascent = math.max(ascent, font[c].top) end
  local pic = core.allocate(W * H * 4 + 16, true)

  local P = {}
  local C = canvas(W, H, font)
  local over, text = C.over, C.text
  local function radio(cx, cy, on, col)
    for y = cy - 6, cy + 6 do
      for x = cx - 6, cx + 6 do
        local d = math.sqrt((x - cx) ^ 2 + (y - cy) ^ 2)
        over(x, y, col, 1.1 - math.abs(d - 4.6))
        if on then over(x, y, PICKED, 2.6 - d) end
      end
    end
  end
  local function check(x0, y0, on, col)
    for y = y0, y0 + BOX - 1 do
      for x = x0, x0 + BOX - 1 do
        if x == x0 or y == y0 or x == x0 + BOX - 1 or y == y0 + BOX - 1 then
          over(x, y, col, 1)
        elseif on and x > x0 + 2 and y > y0 + 2 and x < x0 + BOX - 3 and y < y0 + BOX - 3 then
          over(x, y, PICKED, 1)
        end
      end
    end
  end

  local drawn = {}
  -- mode: "off", "auto" or a state's index; hover: the row under the mouse (or 0); night: on
  local function draw(mode, hover, night)
    local is565 = u32(ctx.colorMode) == 0x565
    if drawn.mode == mode and drawn.hover == hover and drawn.is565 == is565 and drawn.night == night then return end
    drawn.mode, drawn.hover, drawn.is565, drawn.night = mode, hover, is565, night
    C.clear(BACK, BACK_ALPHA)
    for x = 0, W - 1 do over(x, 0, EDGE, 0.8); over(x, H - 1, EDGE, 0.8) end
    for y = 1, H - 2 do over(0, y, EDGE, 0.8); over(W - 1, y, EDGE, 0.8) end
    local rows = 2 + #names + extra
    for r = 1, rows do
      local top = PAD + (r - 1) * ROW
      local base = top + (ROW - 2 - ascent) // 2 + ascent
      if r == hover and r > 1 then
        for y = top - 1, top + ROW - 3 do
          for x = 2, W - 3 do over(x, y, HOVER, 0.13) end
        end
      end
      local tx = PAD + BOX + 6
      if r == 1 then
        text(PAD, base, title, TITLE)
        for x = PAD, W - PAD - 1 do over(x, top + ROW - 3, EDGE, 0.5) end
      elseif r == 2 then
        local on = mode == "auto"
        check(PAD, top + (ROW - 2 - BOX) // 2, on, on and PICKED or TEXT)
        text(tx, base, match, on and PICKED or TEXT)
      elseif r == rows and extra == 1 then
        for x = PAD, W - PAD - 1 do over(x, top - 2, EDGE, 0.5) end
        check(PAD, top + (ROW - 2 - BOX) // 2, night, night and PICKED or TEXT)
        text(tx, base, nightText, night and PICKED or TEXT)
      else
        local k = r - 2
        local on = mode == k
        radio(PAD + BOX // 2, top + (ROW - 2) // 2, on, on and PICKED or TEXT)
        text(tx, base, names[k], on and PICKED or TEXT)
      end
    end
    C.store(core, pic, is565)
  end

  -- the row a panel y (pixels from its top) is in
  local function rowAt(y)
    if y < PAD then return 0 end
    local r = (y - PAD) // ROW + 1
    if r > 2 + #names + extra then return 0 end
    return r
  end

  ---Once a step in the editor: draws the panel for the mode and returns what a click asked for:
  ---nil, "auto" (the toggle), a state's index or "night" (its check box).
  function P.update(mode, night)
    w32(D + OFF.EDON, 1)
    w32(D + OFF.EDW, W)
    w32(D + OFF.EDH, H)
    w32(D + OFF.EDCW, W)
    local hover = 0
    local mx, my = s32(ctx.mouse + 0x10) - s32(D + OFF.EDX), s32(ctx.mouse + 0x14) - s32(D + OFF.EDY)
    if u32(D + OFF.EDSEEN) ~= 0 and mx >= 0 and mx < W and my >= 0 and my < H then hover = rowAt(my) end
    local asked
    local hit = u32(D + OFF.EDHIT)
    if hit ~= 0 then
      w32(D + OFF.EDHIT, 0)
      local r = rowAt(hit - 1)
      if r == 2 then
        asked = "auto"
      elseif extra == 1 and r == 3 + #names then
        asked = "night"
      elseif r > 2 then
        asked = r - 2
      end
    end
    draw(mode, hover, night == true)
    w32(D + OFF.EDPIC, pic)
    return asked
  end

  ---Out of the editor: no panel, no clicks taken.
  function P.hide()
    w32(D + OFF.EDON, 0)
    w32(D + OFF.EDHELD, 0)
    w32(D + OFF.EDHIT, 0)
  end

  return P
end

local SIZE = 36                  -- the button's medal
local LINE = 20                  -- the height of the line beside it

local function mix(a, b, k)
  return { a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k, a[3] + (b[3] - a[3]) * k }
end
local function clamp(x) return x < 0 and 0 or x > 1 and 1 or x end

-- the medal at (x, y) from its middle, in pixels: its colour and how much of it is there. A bronze
-- rim lit from the top left round a small sky.
local function medal(x, y, night)
  local d = math.sqrt(x * x + y * y)
  if d > 17.6 then return nil end
  if d > 16.4 then return { 28, 20, 12 } end                 -- a dark outline
  if d > 13 then
    -- the rim: round in its profile, so its slope faces the light on one side and not the other
    local lean = (-x - 1.3 * y) / d / 1.64 * math.cos((d - 13) / 3.4 * math.pi)
    local c = mix({ 150, 112, 58 }, { 92, 64, 32 }, clamp(-lean) * 0.9)
    return mix(c, { 250, 222, 158 }, clamp(lean) * 0.85)
  end
  if d > 12.1 then return { 40, 28, 16 } end
  if night then
    local c = mix({ 14, 22, 58 }, { 44, 66, 122 }, clamp((y + 12) / 24))
    -- the moon: a disc without another one
    local mx, my = x + 0.8, y + 0.2
    if mx * mx + my * my < 60 and (mx - 3.8) ^ 2 + (my + 2.4) ^ 2 > 44 then
      return mix({ 255, 244, 206 }, { 226, 200, 140 }, clamp((mx + my + 8) / 18))
    end
    for _, s in ipairs({ { 3.6, -5.6, 1.7 }, { 7.6, 0.6, 1.3 }, { 2.6, 0.4, 1.1 } }) do
      local a, b = math.abs(x - s[1]), math.abs(y - s[2])
      if a + b < s[3] or a * b < 0.05 and a + b < s[3] * 1.7 then return { 250, 240, 208 } end
    end
    return c
  end
  local c = mix({ 92, 146, 196 }, { 206, 214, 196 }, clamp((y + 12) / 24))
  if d < 5.2 then return mix({ 255, 236, 150 }, { 240, 178, 62 }, clamp((x + y + 6) / 12)) end
  if d > 6.3 and d < 10.4 then
    -- eight rays, narrow at their tips
    local turn = math.atan(y, x) / (math.pi / 4)
    local off = math.abs(turn - math.floor(turn + 0.5)) * (math.pi / 4) * d
    if off < 1.5 * (10.4 - d) / 4.1 then return { 250, 208, 96 } end
  end
  return c
end

---@param ctx table core, D, OFF, u32, w32, s32, mouse (MouseState), colorMode (its address)
function E.button(ctx)
  local font, err = loadFont()
  if not font then return nil, err end
  local core, D, OFF, u32, w32, s32 = ctx.core, ctx.D, ctx.OFF, ctx.u32, ctx.w32, ctx.s32
  local widest = textWidth(font, "Night on, dusk after the attack") + 24
  local pic = core.allocate((widest + SIZE) * SIZE * 4 + 16, true)
  local ascent = 0
  for c = 65, 90 do ascent = math.max(ascent, font[c].top) end

  -- the two medals, smooth-edged: 4 x 4 points a pixel
  local medals = {}
  for _, night in ipairs({ true, false }) do
    local m = {}
    for y = 0, SIZE - 1 do
      for x = 0, SIZE - 1 do
        local r, g, b, n = 0, 0, 0, 0
        for sy = 0, 3 do
          for sx = 0, 3 do
            local c = medal(x - SIZE / 2 + (sx + 0.5) / 4, y - SIZE / 2 + (sy + 0.5) / 4, night)
            if c then r, g, b, n = r + c[1], g + c[2], b + c[3], n + 1 end
          end
        end
        if n > 0 then m[#m + 1] = { x, y, { r / n, g / n, b / n }, n / 16 } end
      end
    end
    medals[night] = m
  end

  local P, drawn = {}, {}
  local function draw(night, words)
    local is565 = u32(ctx.colorMode) == 0x565
    if drawn.night == night and drawn.words == words and drawn.is565 == is565 then return end
    drawn.night, drawn.words, drawn.is565 = night, words, is565
    local side = words and math.min(widest, textWidth(font, words) + 24) or 0
    local C = canvas(side + SIZE, SIZE, font)
    C.clear(BACK, 0)
    if words then
      -- the line: a dark strip that goes in under the medal
      local top = (SIZE - LINE) // 2
      for y = top, top + LINE - 1 do
        local edge = y == top or y == top + LINE - 1
        for x = 0, side + SIZE // 2 - 1 do
          C.over(x, y, BACK, 0.68)
          if edge or x == 0 then C.over(x, y, EDGE, 0.8) end
        end
      end
      C.text(9, top + (LINE - ascent) // 2 + ascent, words, night and PICKED or TEXT)
    end
    for _, p in ipairs(medals[night]) do
      C.over(side + p[1], p[2], words and mix(p[3], { 255, 240, 200 }, 0.16) or p[3], p[4])
    end
    C.store(core, pic, is565)
    w32(D + OFF.EDW, side + SIZE)
  end

  ---Once a step in a match: draws the button for the night switched on or off, with `words` beside it
  ---while the mouse is on it. Returns true when it was clicked.
  function P.update(night, words)
    w32(D + OFF.EDON, 1)
    w32(D + OFF.EDH, SIZE)
    w32(D + OFF.EDCW, SIZE)
    local right = s32(D + OFF.PW) - 8      -- (where T.panel puts it, however wide it is now)
    local mx, my = right - s32(ctx.mouse + 0x10), s32(ctx.mouse + 0x14) - s32(D + OFF.EDY)
    local hover = u32(D + OFF.EDSEEN) ~= 0 and mx > 0 and mx <= SIZE and my >= 0 and my < SIZE
    local hit = u32(D + OFF.EDHIT) ~= 0
    if hit then w32(D + OFF.EDHIT, 0) end
    draw(night, hover and words or nil)
    w32(D + OFF.EDPIC, pic)
    return hit
  end

  ---Out of the match: no button, no clicks taken.
  function P.hide()
    drawn = {}
    w32(D + OFF.EDON, 0)
    w32(D + OFF.EDHELD, 0)
    w32(D + OFF.EDHIT, 0)
  end

  return P
end

return E
