-- The map editor's weather test panel, at the top right of the screen: "Match weather" plays the
-- weather as it runs in a match, and one radio button per weather state holds that state. Only
-- one of them is on at a time; clicking the one that is on turns the weather off again.
--
-- Lua draws the panel into a picture (a dword a pixel: the colour in the screen's format, the
-- strength 0..32 above it) whenever it changes; T.panel blends it onto the screen each frame and
-- T.winproc takes the clicks on it, so the editor under it never sees them. The text is the
-- game's own small font, read from gm/font_stronghold.gm1.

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

local function textWidth(font, s)
  local w = 0
  for k = 1, #s do
    local g = font[s:byte(k)]
    w = w + (g and g.w + 1 or SPACE)
  end
  return w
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
  local title, match = "Weather test", "Match weather"
  local widest = math.max(textWidth(font, title), textWidth(font, match))
  for _, s in ipairs(names) do widest = math.max(widest, textWidth(font, s)) end
  local W = math.max(130, PAD * 2 + BOX + 6 + widest + 4)
  local H = PAD * 2 + ROW * (2 + #names) - 2
  local ascent = 0
  for c = 65, 90 do ascent = math.max(ascent, font[c].top) end
  local pic = core.allocate(W * H * 4 + 16, true)
  w32(D + OFF.EDW, W)
  w32(D + OFF.EDH, H)

  local P = {}
  local R, G, B, A = {}, {}, {}, {}
  local function over(x, y, col, k)
    if k <= 0 or x < 0 or y < 0 or x >= W or y >= H then return end
    if k > 1 then k = 1 end
    local i = y * W + x + 1
    R[i] = R[i] + (col[1] - R[i]) * k
    G[i] = G[i] + (col[2] - G[i]) * k
    B[i] = B[i] + (col[3] - B[i]) * k
    A[i] = A[i] + (1 - A[i]) * k
  end
  local function text(x, baseline, s, col)
    for k = 1, #s do
      local g = font[s:byte(k)]
      if g then
        local top = baseline - g.top
        for gy = 0, g.h - 1 do
          for gx = 0, g.w - 1 do
            local v = g.cov[gy * g.w + gx + 1]
            if v then over(x + gx, top + gy, col, v) end
          end
        end
        x = x + g.w + 1
      else
        x = x + SPACE
      end
    end
  end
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
  -- mode: "off", "auto" or a state's index; hover: the row under the mouse (or 0)
  local function draw(mode, hover)
    local is565 = u32(ctx.colorMode) == 0x565
    if drawn.mode == mode and drawn.hover == hover and drawn.is565 == is565 then return end
    drawn.mode, drawn.hover, drawn.is565 = mode, hover, is565
    for i = 1, W * H do R[i], G[i], B[i], A[i] = BACK[1], BACK[2], BACK[3], BACK_ALPHA end
    for x = 0, W - 1 do over(x, 0, EDGE, 0.8); over(x, H - 1, EDGE, 0.8) end
    for y = 1, H - 2 do over(0, y, EDGE, 0.8); over(W - 1, y, EDGE, 0.8) end
    local rows = 2 + #names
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
      else
        local k = r - 2
        local on = mode == k
        radio(PAD + BOX // 2, top + (ROW - 2) // 2, on, on and PICKED or TEXT)
        text(tx, base, names[k], on and PICKED or TEXT)
      end
    end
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
    core.writeBytes(pic, bytes)
    w32(D + OFF.EDPIC, pic)
  end

  -- the row a panel y (pixels from its top) is in
  local function rowAt(y)
    if y < PAD then return 0 end
    local r = (y - PAD) // ROW + 1
    if r > 2 + #names then return 0 end
    return r
  end

  ---Once a step in the editor: draws the panel for the mode and returns what a click asked for:
  ---nil, "auto" (the toggle) or a state's index.
  function P.update(mode)
    w32(D + OFF.EDON, 1)
    local hover = 0
    local mx, my = s32(ctx.mouse + 0x10) - s32(D + OFF.EDX), s32(ctx.mouse + 0x14) - s32(D + OFF.EDY)
    if u32(D + OFF.EDSEEN) ~= 0 and mx >= 0 and mx < W and my >= 0 and my < H then hover = rowAt(my) end
    local asked
    local hit = u32(D + OFF.EDHIT)
    if hit ~= 0 then
      w32(D + OFF.EDHIT, 0)
      local r = rowAt(hit - 1)
      if r == 2 then asked = "auto" elseif r > 2 then asked = r - 2 end
    end
    draw(mode, hover)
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

return E
