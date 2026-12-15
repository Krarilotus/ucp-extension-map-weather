-- Assembly for Map Weather. Every name in capitals is a value the module passes in
-- (core.allocateAssembly writes them as constants in front of the script). Labels carry a
-- per-script prefix, so no script depends on fasm's local-label rules.

local T = {}

-- Data block offsets, shared with init.lua.
T.OFF = {
  ON = 0x00, NOW = 0x04, NEXT = 0x08, RNG = 0x0C, AEND = 0x10, CEND = 0x14,
  SPEED = 0x18, SIZE = 0x1C, WIND = 0x20, W = 0x24, H = 0x28,
  C565 = 0x2C, C555 = 0x30, NLAYERS = 0x34, DT = 0x38, BASE = 0x3C,
  MSPREAD = 0x40, CSPREAD = 0x44, ABIT = 0x48, TICK = 0x4C, A = 0x50, RESET = 0x54, LAST = 0x58,
  PW = 0x5C, PH = 0x60, FAC = 0x64, ADD = 0x68, CELL = 0x6C, PLACE = 0x70,
  BX = 0x74, BY = 0x78, BYEND = 0x7C, BXEND = 0x80, BCOLS = 0x84, BROWS = 0x88, BK = 0x8C,
  L = 0x90, T = 0x94, CA = 0x98, PX = 0x9C, PY = 0xA0,
  TURB = 0xA4, LIFT = 0xA8, MOVE = 0xAC, P1 = 0xB0, P2 = 0xB4, P3 = 0xB8, PEND = 0xBC,
  VX = 0xC0, VY = 0xC4, VKEY = 0xC8, SHX = 0xCC, SHY = 0xD0, OX = 0xD4, OY = 0xD8,
  Q1 = 0xDC, Q2 = 0xE0, Q3 = 0xE4, SPD = 0xE8, FRAC = 0xEC, CLK = 0xF0, RDT = 0xF4, CPIX = 0xF8, XK = 0xFC,
  LAYERS = 0x100,
  FLS = 0x200, FLP = 0x204, FC565 = 0x208, FC555 = 0x20C,
  SU = 0x210, SV = 0x214, SDU = 0x218, SROWS = 0x21C, SI = 0x220, ZE = 0x224,
  WX = 0x228, WY = 0x22C, SDW = 0x230, FROW = 0x234,
  LC = 0x238, LA = 0x23C, LAP = 0x240, LSIDE = 0x244, LROWS = 0x248, GT = 0x24C,
  ZP = 0x250, ZF = 0x254, ZF2 = 0x258, AX = 0x25C, AY = 0x260,
  SMP = 0x264, SMN = 0x268, SMX = 0x26C, SMY = 0x270, SMR = 0x274, SMM = 0x278, SMW = 0x27C,
  SMRN = 0x280, SMROW = 0x284, SMC = 0x288,
  VWX = 0x28C, VWY = 0x290, DROW = 0x294, GSPD = 0x298, GDT = 0x29C,
  DITH = 0x2A0, TD = 0x2E0, TC = 0x2F0, TA = 0x300, GFRAC = 0x308, QUIET = 0x30C, SMCP = 0x310, SMK = 0x314,
  HEAT = 0x318, MENU = 0x31C, HP = 0x320, HC = 0x324, HN = 0x328, HY = 0x32C, HX = 0x330,
  HROW = 0x334, HE2 = 0x338, HFY = 0x33C, HU1 = 0x340, HU2 = 0x344, HR1 = 0x348, HR2 = 0x34C,
  HZ = 0x350, HQ = 0x354, HNB = 0x358, GK = 0x35C, WINDY = 0x360,
  NFIRE = 0x364, HFZ = 0x368, HFON = 0x36C, HYS = 0x370, HYE = 0x374, HFY0 = 0x378, HFY1 = 0x37C,
  HFR = 0x380, HFN = 0x384, HFX = 0x388, HFYC = 0x38C, HFRAD = 0x390, HFB0 = 0x394, HFB1 = 0x398,
  HFC0 = 0x39C, HFC1 = 0x3A0, HFR2 = 0x3A4, HFROW = 0x3A8, HFQ = 0x3AC, HFS = 0x3B0,
  SBC = 0x3B4, SBK = 0x3B8, SBS = 0x3BC, SBL = 0x3C0, SBT = 0x3C4, SBN = 0x3C8,
  LANY = 0x3CC, LTY0 = 0x3D0, LTY1 = 0x3D4, LTX0 = 0x3D8, LTX1 = 0x3DC, LNR = 0x3E0, LNC = 0x3E4,
  LR0 = 0x3E8, LR1 = 0x3EC, LTY = 0x3F0, LTX = 0x3F4, LY = 0x3F8, LYE = 0x3FC, LX0 = 0x400,
  LXE = 0x404, LGX = 0x408, LGY = 0x40C, LSH = 0x410, TORI = 0x414,
  SLR = 0x418, FV = 0x41C, FN = 0x420,
  EDON = 0x480, EDPLAY = 0x484, EDX = 0x488, EDY = 0x48C, EDW = 0x490, EDH = 0x494, EDPIC = 0x498,
  EDHIT = 0x49C, EDHELD = 0x4A0, EDSEEN = 0x4A4, MX = 0x4A8, MY = 0x4AC,
  HAZE = 0x4B0, HZN = 0x4B4, HZY = 0x4B8,
}
T.DATA_SIZE = 0x500
-- fires that shimmer: +0 x, +4 y (16.16 world px of the normal view: the middle of the hot air),
-- +8 radius (16.16 world px), +12 strength (0..255)
T.FIRE_MAX = 64
-- the screen's top-left corner on the map (+VWX, +VWY, normal-view pixels: the camera + 150 / +
-- 16, + 300 / + 32 in the zoomed-out view, set by T.screen); +DROW counts blended rows (picks
-- the dither row); +DITH four rows of eight dither words (0..255, an ordered 4 x 4 pattern);
-- +TD, +TC, +TA scratch for a row's last partial group (pixels, colours, coverage)
-- game time: +GSPD the game speed (16.16, 1 = 50 ticks a second, 0 while paused, set by lua),
-- +GDT this frame's game time (ms), +GFRAC its leftover fraction
-- lightning: +FLS the flash's start (a [D_NOW] before its first frame, 0 = none), +FLP its peak
-- (0..1024), +FC565, +FC555 its colour spread for the one-pixel blend
-- sheets, scratch: +SU, +SV the first pixel's texel column and row (16.16), +SDU texels per
-- screen pixel (16.16), +SROWS rows left, +SI sheets left, +ZE the zoom (16.16; the game's
-- zoomed-out view without a zoom module is 1/2), +WX, +WY the world place of the pixel (16.16),
-- +SDW world pixels per screen pixel (16.16), +FROW the terrain field's row for this screen row
-- storm motion: +TURB turbulence (16.16 px per ms), +LIFT updraft share of the fall (16.16),
-- +MOVE 1 while either is above 0, +Q1..+Q3 the field's wave phases in time (1/256 turns, set by
-- lua), +P1..+P3 the same moved with the map this frame
-- the view: +VX, +VY its picture position last frame, +VKEY its zoomed-out flag plus scale last
-- frame, +SHX, +SHY its move this frame (16.16 screen px), +OX, +OY the sum of those moves
-- motion time: +SPD its speed (16.16, set by lua from the game speed), +DT this frame's motion
-- time (ms), +FRAC its leftover fraction (1/65536 ms), +CLK the sum of +DT, +RDT this frame's
-- real time (ms, at most LIFE) for the particles' fades, +TICK the game's tick period (ms, written
-- by the tick scheduler's hook, 0 before its first tick)
-- slots: +AEND ends the active ones, +PEND the active ones of the last frame (they set the fades
-- over this frame's time), +CEND those the loop visits (the active ones and the live ones after
-- them, set by the loop), +LAST the end of the live ones seen so far this frame
-- one layer: +0 share bound (of 65536), +4 lowest fall speed, +8 fall speed range
-- (16.16 px per ms), +12 sway (px), +16 sway speed (1/65536 turns per ms), +20 wind factor
-- (16.16), +24 alpha (0..1024), +28 mask table, +32 smallest width, +36 width range (16.16 px), +40 its
-- colour's blend constants, +44, +48 its colour spread (565, 555),
-- +52 depth (0..65536: the share of its particles hidden at the bottom of the screen), +56 1 =
-- steady (storm turbulence and lift leave it alone: it falls in straight lines)
T.LAYER_SIZE = 0x40
T.MAX_LAYERS = 4
-- one particle: +0 x, +4 y (16.16 screen px), +8 fall speed (16.16 px per ms), +12 sway
-- phase (its top 7 bits set its sway speed, the next 7 its sway width), +16 layer, +20 width
-- (16.16 px, 0 = no particle in this slot), +24 life (0..1024)
T.PART_SIZE = 0x20
-- masks: widths 1 to 16 pixels in quarter steps; +0 width, +4 height, +8 highest coverage, +12
-- and +16 its column and row, +20 the columns a slant moved it right, +24 coverage bytes 0..32
T.MASK_STEPS = 61
T.MASK_MAX = 16
-- a particle fades in or out over 1024 ms
T.LIFE = 1024
-- one sheet: +0 texture (N x N coverage bytes 0..32), +4 N - 1, +8 log2 N, +12 strength from lua
-- (0..1024), +16 the zoom where it is gone (16.16), +20 the zoom fade's slope (16.16, 0 = no zoom
-- fade), +24 depth per texel, +28 1 / texel (16.16), +32 wind factor per texel (16.16), +36,
-- +40 drift across and down (16.16 texels per ms), +44, +48 its offset (16.16 texels), +52, +56
-- its colour spread (565, 555), +60 its blend constants (565; 555 at +0x100), +64 its terrain
-- field (0 = none), +68 its coverage curve (33 bytes: texture coverage -> drawn coverage),
-- +72 1 / (the zoom the view sinks through it x texel) (16.16; 0 = it lies on the map), +76 its
-- row blend (ROW, or the brightening one for `blend = "brighten"`), +80 its gain constants (three
-- rows of eight words: its blue, green and red, 0..255)
T.SHEET_SIZE = 0x60
-- a terrain field: world pixels FIELD_CELL_W x FIELD_CELL_H per byte, FIELD_W x FIELD_H bytes,
-- row 0 at world y FIELD_TOP; a byte is the sheet's strength x 64
T.FIELD_W, T.FIELD_H = 420, 512
T.FIELD_SHIFT_X, T.FIELD_SHIFT_Y = 4, 3
T.FIELD_TOP = -512
T.MAX_SHEETS = 12
T.MAX_TEXTURE = 1024
-- a flash lasts 32 steps of 16 ms
T.FLASH_STEPS = 32
-- lens drops, scratch in the data block: +LC the drop's middle pixel, +LA its strength (0..1024),
-- +LAP a pixel's strength (0..32), +LSIDE, +LROWS its box
-- one drop: +0 x, +4 y (16.16 screen px on the map area), +8 run speed (16.16 px per ms), +12
-- its lens shape (0 = no drop), +16 strength (0..1024 x 1024), +20 its change per ms
T.DROP_SIZE = 0x20
T.MAX_DROPS = 768
-- a water shape: +0 pixels, +4 box radius, +8 the pixels, a dword each: the water's height
-- (0..255) in the top byte, the place in the low 24 bits (signed, bytes of the height map WMAP
-- from the middle pixel: dy x HPITCH + dx)
T.LENS_TW = 128
T.LENS_MAX = 32

-- The layer is several scripts, each assembled on its own with only the values it uses: FASM gets a
-- fixed 64 KB for source, names and output, and every name takes some of it.

-- The layer routine: runs on the map picture before the overlays and screen texts. Steps lua
-- every 100 ms. With MAPDRAW it checks the screen, then goes on to T.mapView, which draws the
-- particles on the map picture; else T.screen draws them.
T.frame = [[
  cmp dword [D_ON], 0
  je fr_ret
  call dword [TIMEGET]
  mov ecx, eax
  sub ecx, [D_NOW]
  mov [D_NOW], eax
if FREEZE > 0
  ; paused: no time passes for the weather
  cmp dword [PAUSED], 0
  jne fr_still
  ; the pause menu or one of its dialogs is open (set by lua)
  cmp dword [D_MENU], 0
  je fr_run
fr_still:
  xor ecx, ecx
fr_run:
end if
  cmp ecx, LIFE
  jbe fr_rdt
  mov ecx, LIFE
fr_rdt:
  mov [D_RDT], ecx
  cmp ecx, 100
  jbe fr_dtok
  mov ecx, 100
fr_dtok:
if NSMOKE > 0
  ; game time: real time x the game speed set by lua
  mov edx, ecx
  imul edx, [D_GSPD]
  add edx, [D_GFRAC]
  push edx
  and edx, 0xFFFF
  mov [D_GFRAC], edx
  pop edx
  shr edx, 16
  mov [D_GDT], edx
end if
  ; motion time: real time x the speed set by lua
  imul ecx, [D_SPD]
  add ecx, [D_FRAC]
  mov edx, ecx
  and edx, 0xFFFF
  mov [D_FRAC], edx
  shr ecx, 16
  mov [D_DT], ecx
  add [D_CLK], ecx
if TURN > 0
  ; the frame the map turns gets a lua step at once (it moves the sheets with the turn)
  mov edx, [ORIENTATION]
  cmp edx, [D_TORI]
  mov [D_TORI], edx
  jne fr_step
end if
  cmp dword [D_NEXT], 0
  je fr_step
  mov edx, eax
  sub edx, [D_NEXT]
  js fr_nostep
fr_step:
  add eax, 100
  or eax, 1
  mov [D_NEXT], eax
  call PAD
fr_nostep:
if MAPDRAW > 0
  cmp dword [D_ON], 0
  je fr_ret
end if
  cmp dword [D_RESET], 0
  je fr_noreset
  mov edi, PARTS
  mov ecx, PARTS_DW
  xor eax, eax
  cld
  rep stosd
  mov [D_RESET], eax
fr_noreset:
if MAPDRAW > 0
  ; the map editor: only while its test panel plays a weather
  cmp dword [GAMEMODE], 1
  jne fr_game
  cmp dword [D_EDPLAY], 0
  je fr_ret
fr_game:
  mov ebp, [RESX]
  mov ebx, [RESY]
  cmp dword [HUDFLAG], 2
  je fr_full
  sub ebx, 0x80
fr_full:
  cmp ebp, 1
  jl fr_ret
  cmp ebp, SURF_W
  jg fr_ret
  cmp ebx, 1
  jl fr_ret
  cmp ebx, SURF_ROWS
  jg fr_ret
  mov [D_W], ebp
  mov [D_H], ebx
  jmp VIEW
end if
fr_ret:
  ret
]]

-- Every pass of the game's main loop, in menus too: once the map has not been drawn for 250 ms,
-- QUIET (lua) runs once, which silences the weather's sounds.
T.watch = [[
  pushad
  pushfd
  cmp dword [D_ON], 0
  je wt_ret
  call dword [TIMEGET]
  sub eax, [D_NOW]
  cmp eax, 250
  jb wt_heard
  cmp dword [D_QUIET], 0
  jne wt_ret
  mov dword [D_QUIET], 1
  call QUIET
  jmp wt_ret
wt_heard:
  mov dword [D_QUIET], 0
wt_ret:
  popfd
  popad
  ret
]]

-- `draw = "map"`: the picture's scale and the drawing factors for this frame, then T.particles.
-- Particles are drawn on the map picture at their place times its scale (map picture pixels per
-- screen pixel). Where the picture is shrunk by taking one pixel per screen pixel, each mask pixel
-- covers every picture pixel its screen pixel can be taken from, so the screen shows the mask as
-- drawn.
T.mapView = [[
  mov ecx, [SCALE]
  cmp ecx, 0x400
  jb mv_ret
  cmp ecx, 0x40000
  ja mv_ret
  ; width factor (16.16): the world's enlargement (zoom, at least 1) times the scale
  mov eax, [ZOOM]
  cmp eax, 0x10000
  jae mv_zlo
  mov eax, 0x10000
mv_zlo:
  cmp eax, 0x100000
  ja mv_ret
  mov dword [D_CELL], 0x10000
  mov dword [D_ADD], 0
  mov [D_PLACE], ecx
  cmp ecx, 0x10000
  jbe mv_fac
  cmp dword [SMOOTH], 0
  je mv_cells
  ; shrunk and blended: one scale step wider
  mov [D_ADD], ecx
  jmp mv_fac
mv_cells:
  ; shrunk by taking pixels: the mask stays in screen pixels, one cell per screen pixel
  mov [D_CELL], ecx
  mov dword [D_PLACE], 0x10000
  mov [D_FAC], eax
  jmp mv_facok
mv_fac:
  cmp eax, 0x10000
  je mv_fac1
  ; zoom and scale are rounded separately; their product is snapped to 1/1024 (Smooth Zoom's
  ; views give exactly 1 or 1/2)
  mul ecx
  shrd eax, edx, 16
  add eax, 32
  and eax, 0xFFFFFFC0
  mov [D_FAC], eax
  jmp mv_facok
mv_fac1:
  mov [D_FAC], ecx
mv_facok:
  mov eax, ebp
  imul eax, ecx
  shr eax, 16
  mov edx, SURF_W
  sub edx, [CAMX]
  cmp eax, edx
  jle mv_pwok
  mov eax, edx
mv_pwok:
  test eax, eax
  jle mv_ret
  mov [D_PW], eax
  mov eax, ebx
  imul eax, ecx
  shr eax, 16
  mov edx, SURF_ROWS
  sub edx, [CAMY]
  cmp eax, edx
  jle mv_phok
  mov eax, edx
mv_phok:
  test eax, eax
  jle mv_ret
  mov [D_PH], eax
  mov edi, [SURFPTR]
  test edi, edi
  jz mv_ret
  mov eax, [CAMY]
  imul eax, eax, PITCH
  add edi, eax
  mov eax, [CAMX]
  lea edi, [edi+eax*2]
  mov [D_BASE], edi
  mov dword [D_MSPREAD], 0x07E0F81F
  mov eax, [D_C565]
  mov [D_CSPREAD], eax
  mov dword [D_ABIT], 0
  mov dword [D_XK], X565
  cmp dword [COLORMODE], 0x565
  je mv_cols
  mov dword [D_MSPREAD], 0x03E07C1F
  mov eax, [D_C555]
  mov [D_CSPREAD], eax
  mov dword [D_ABIT], 0x8000
  mov dword [D_XK], X555
mv_cols:
  ; the colour as one pixel
  mov edx, eax
  shr edx, 16
  or eax, edx
  and eax, 0xFFFF
  mov [D_CPIX], eax
  jmp PARTICLES
mv_ret:
  ret
]]

-- `draw = "screen"`: the particles' drawing factors for this frame, then T.particles. Called by
-- T.screen, so they are drawn on the screen after a zoom module's resampling, one mask pixel per
-- screen pixel: their cost does not grow when the picture is shrunk. Their width follows the world
-- where it is enlarged (zoom above 1) and keeps its screen size elsewhere.
T.view = [[
  mov ecx, [SCALE]
  cmp ecx, 0x400
  jb vw_ret
  cmp ecx, 0x40000
  ja vw_ret
  mov eax, [ZOOM]
  cmp eax, 0x10000
  jae vw_zlo
  mov eax, 0x10000
vw_zlo:
  cmp eax, 0x100000
  ja vw_ret
  mov [D_FAC], eax
  mov dword [D_CELL], 0x10000
  mov dword [D_ADD], 0
  mov dword [D_PLACE], 0x10000
  mov eax, [D_C565]
  mov dword [D_XK], X565
  cmp dword [COLORMODE], 0x565
  je vw_cols
  mov eax, [D_C555]
  mov dword [D_XK], X555
vw_cols:
  mov [D_CSPREAD], eax
  ; the colour as one pixel
  mov edx, eax
  shr edx, 16
  or eax, edx
  and eax, 0xFFFF
  mov [D_CPIX], eax
  jmp PARTICLES
vw_ret:
  ret
]]

-- `draw = "screen"`, each frame before T.particles moves them: the zoom (screen px per world px;
-- the zoomed-out view without a zoom module halves it). A change of it by f this frame sets
-- [D_ZF] = f, and T.fly moves every particle away from the zoom's point (Map Render's anchor,
-- else the middle) by f, like flying through them. Keeps ecx and edx.
T.zoomFly = [[
  push ecx
  push edx
  mov dword [D_ZF], 0
  mov eax, [ZOOM]
  cmp dword [ZOOMOUT], 0
  je zf_ze
  cmp eax, 0x10000
  jb zf_ze
  shr eax, 1
zf_ze:
  mov ecx, [D_ZP]
  mov [D_ZP], eax
  test ecx, ecx
  jz zf_done
  cmp eax, ecx
  je zf_done
  xor edx, edx
  shld edx, eax, 16
  shl eax, 16
  cmp edx, ecx
  jae zf_done
  div ecx
  cmp eax, 0x4000
  jb zf_done
  cmp eax, 0x40000
  ja zf_done
  mov [D_ZF], eax
  mov ecx, eax
  mul ecx
  shrd eax, edx, 16
  mov [D_ZF2], eax
  ; the point: the zoom module's, else the middle
  mov eax, [ANCHORX]
  test eax, eax
  jns zf_ax
  mov eax, [D_W]
  shr eax, 1
zf_ax:
  shl eax, 16
  mov [D_AX], eax
  mov eax, [ANCHORY]
  test eax, eax
  jns zf_ay
  mov eax, [D_H]
  shr eax, 1
zf_ay:
  shl eax, 16
  mov [D_AY], eax
zf_done:
  pop edx
  pop ecx
  ret
]]

-- The particle in slot esi in a frame whose zoom changed by [D_ZF]: moved away from the zoom's
-- point by it. One pushed out of the area starts anew anywhere, fading in (wrapping them would
-- pile them up at the far edge); zooming out, 1 - f x f of them start anew anywhere, so the edges
-- fill. Returns eax = 0: it moves on as usual, 1: it is new (draw it), 2: its slot is emptied.
T.fly = [[
  mov eax, [esi]
  sub eax, [D_AX]
  imul dword [D_ZF]
  shrd eax, edx, 16
  add eax, [D_AX]
  mov [esi], eax
  mov eax, [esi+4]
  sub eax, [D_AY]
  imul dword [D_ZF]
  shrd eax, edx, 16
  add eax, [D_AY]
  mov [esi+4], eax
  mov eax, [esi]
  sar eax, 16
  cmp eax, -16
  jl fl_out
  mov ecx, [D_W]
  add ecx, 16
  cmp eax, ecx
  jge fl_out
  mov eax, [esi+4]
  sar eax, 16
  cmp eax, -64
  jl fl_out
  mov ecx, [D_H]
  add ecx, 64
  cmp eax, ecx
  jl fl_in
fl_out:
  mov eax, 2
  cmp esi, [D_AEND]
  jae fl_ret
  xor ecx, ecx
  call SPAWN
  mov eax, 1
  ret
fl_in:
  xor eax, eax
  cmp dword [D_ZF], 0x10000
  jae fl_ret
  cmp esi, [D_AEND]
  jae fl_ret
  mov eax, [D_RNG]
  mov edx, eax
  shl edx, 13
  xor eax, edx
  mov edx, eax
  shr edx, 17
  xor eax, edx
  mov edx, eax
  shl edx, 5
  xor eax, edx
  mov [D_RNG], eax
  shr eax, 16
  cmp eax, [D_ZF2]
  mov eax, 0
  jb fl_ret
  xor ecx, ecx
  call SPAWN
  mov eax, 1
fl_ret:
  ret
]]

-- Moves, fades and respawns every particle in screen pixels; T.show draws each. Particles stay
-- with the map: each frame they move against the view's move (Map Render's viewX/viewY, halved in
-- the zoomed-out view, divided by the scale). A frame with a new scale or zoomed-out view, or a
-- jump of more than 256 picture pixels or of half the picture, moves nothing. With FLY a zoom
-- change moves them as T.fly does. Particles live in columns -16 to width + 16 and rows -64 to
-- height + 64 and wrap around in both, so the strip the view uncovers gets the particles of the
-- strip it leaves. One that falls out at the bottom comes back as a new particle at the top. With
-- STORM, particles move through an eddy field on the map while [D_MOVE] is set: three waves of
-- the sine table (512 px across, 512 px down, 1024 px along the diagonal) whose phases in time
-- lua sets. Across: turbulence x (3 x down wave + diagonal) / 4 joins the wind. Up: the fall is
-- scaled by 1 - lift x (3 x across wave + diagonal) / 4, from 16 px above the picture. With
-- WINDY the wind also blows up or down the screen.
T.particles = [[
  ; the view's move since the last frame in picture pixels: ecx across, edx down
  mov eax, [VIEWX]
  mov edx, [VIEWY]
  cmp dword [ZOOMOUT], 0
  je @f
  sar eax, 1
  sar edx, 1
@@:
  mov ecx, eax
  sub ecx, [D_VX]
  mov [D_VX], eax
  mov eax, edx
  sub edx, [D_VY]
  mov [D_VY], eax
  xor eax, eax
  mov [D_SHX], eax
  mov [D_SHY], eax
if FLY > 0
  call ZOOMFLY
end if
  mov eax, [SCALE]
  add eax, [ZOOMOUT]
  cmp eax, [D_VKEY]
  mov [D_VKEY], eax
  jne pt_vdone
  lea eax, [ecx+256]
  cmp eax, 512
  ja pt_vdone
  lea eax, [edx+256]
  cmp eax, 512
  ja pt_vdone
  ; in screen pixels (16.16): move x 65536 x 65536 / scale; ecx across, eax down
  push edx
  mov edx, ecx
  xor eax, eax
  idiv dword [SCALE]
  mov ecx, eax
  pop edx
  xor eax, eax
  idiv dword [SCALE]
  mov edx, ecx
  test edx, edx
  jns @f
  neg edx
@@:
  mov edi, [D_W]
  shl edi, 15
  cmp edx, edi
  jae pt_vdone
  mov edx, eax
  test edx, edx
  jns @f
  neg edx
@@:
  mov edi, [D_H]
  shl edi, 15
  cmp edx, edi
  jae pt_vdone
  mov [D_SHX], ecx
  add [D_OX], ecx
  mov [D_SHY], eax
  add [D_OY], eax
pt_vdone:
  mov esi, PARTS
  mov [D_LAST], esi
  mov eax, [D_AEND]
  cmp eax, [D_CEND]
  jbe @f
  mov [D_CEND], eax
@@:
if STORM
  cmp dword [D_MOVE], 0
  je pt_loop
  mov eax, [D_OX]
  sar eax, 17
  add eax, [D_Q1]
  mov [D_P1], eax
  mov eax, [D_OY]
  sar eax, 17
  add eax, [D_Q2]
  mov [D_P2], eax
  mov eax, [D_OX]
  add eax, [D_OY]
  sar eax, 18
  add eax, [D_Q3]
  mov [D_P3], eax
end if
pt_loop:
  cmp esi, [D_CEND]
  jae pt_ret
  cmp dword [esi+20], 0
  jne pt_live
  cmp esi, [D_AEND]
  jae pt_next
pt_new:
  ; a new particle starts invisible and moves from the next frame on
  xor ecx, ecx
  call SPAWN
  jmp pt_show
pt_live:
  ; over this frame's real time, slots below last frame's active count faded in, the others
  ; faded out and are emptied
  mov eax, [D_RDT]
  cmp esi, [D_PEND]
  jae pt_out
  add eax, [esi+24]
  cmp eax, LIFE
  jbe pt_life
  mov eax, LIFE
  jmp pt_life
pt_out:
  mov ecx, [esi+24]
  sub ecx, eax
  jg pt_faded
  ; faded out: emptied, or a new particle where the slot is active again
  cmp esi, [D_AEND]
  jb pt_new
  jmp pt_kill
pt_faded:
  mov eax, ecx
pt_life:
  mov [esi+24], eax
if FLY > 0
  cmp dword [D_ZF], 0
  je pt_nozoom
  call FLYPART
  test eax, eax
  jz pt_nozoom
  dec eax
  jz pt_show
  jmp pt_kill
pt_nozoom:
end if
  mov eax, [D_SHX]
  sub [esi], eax
  mov eax, [D_SHY]
  sub [esi+4], eax
if STORM
  cmp dword [D_MOVE], 0
  je pt_plain
  mov edi, [esi+16]
  cmp dword [edi+56], 0
  je pt_storm
end if
pt_plain:
  mov eax, [esi+8]
  imul eax, [D_DT]
  imul dword [D_SPEED]
  shrd eax, edx, 16
  add [esi+4], eax
  mov edi, [esi+16]
  mov eax, [D_WIND]
  imul dword [edi+20]
  shrd eax, edx, 16
  imul eax, [D_DT]
  add [esi], eax
if WINDY > 0
  ; the wind's up-down part
  mov eax, [D_WINDY]
  imul dword [edi+20]
  shrd eax, edx, 16
  imul eax, [D_DT]
  add [esi+4], eax
end if
pt_wrap:
  mov eax, [esi]
  sar eax, 16
  cmp eax, -16
  jge @f
  mov eax, [D_W]
  add eax, 32
  shl eax, 16
  add [esi], eax
  jmp pt_xok
@@:
  mov ecx, [D_W]
  add ecx, 16
  cmp eax, ecx
  jl pt_xok
  mov eax, [D_W]
  add eax, 32
  shl eax, 16
  sub [esi], eax
pt_xok:
  ; above row -64 (the view moved down): the same distance above the bottom
  mov eax, [esi+4]
  sar eax, 16
  cmp eax, -64
  jge @f
  mov eax, [D_H]
  add eax, 128
  shl eax, 16
  add [esi+4], eax
  jmp pt_show
@@:
  ; below row height + 64 (fallen out, or the view moved up): a new particle the same distance
  ; below the top
  mov ecx, [D_H]
  add ecx, 64
  cmp eax, ecx
  jl pt_show
  mov eax, [D_H]
  add eax, 128
  shl eax, 16
  sub [esi+4], eax
  cmp esi, [D_AEND]
  jae pt_kill
  mov ecx, 1
  call SPAWN
  jmp pt_show
pt_kill:
  mov dword [esi+20], 0
  jmp pt_next
pt_show:
  lea eax, [esi+32]
  mov [D_LAST], eax
  ; below the picture: nothing to draw
  mov eax, [esi+4]
  sar eax, 16
  cmp eax, [D_H]
  jge pt_next
  call SHOW
pt_next:
  add esi, 32
  jmp pt_loop
pt_ret:
  ; the next frame visits up to the last live slot
  mov eax, [D_LAST]
  mov [D_CEND], eax
  mov eax, [D_AEND]
  mov [D_PEND], eax
  ret
if STORM
pt_storm:
  ; x and y in px; ebx = diagonal wave
  mov ecx, [esi]
  sar ecx, 16
  mov ebp, [esi+4]
  sar ebp, 16
  lea ebx, [ecx+ebp]
  sar ebx, 2
  add ebx, [D_P3]
  and ebx, 0xFF
  mov ebx, [SINE+ebx*4]
  ; ecx = upward strength
  sar ecx, 1
  add ecx, [D_P1]
  and ecx, 0xFF
  mov ecx, [SINE+ecx*4]
  lea ecx, [ecx+ecx*2]
  add ecx, ebx
  sar ecx, 2
  ; edi = sideways strength
  mov edi, ebp
  sar edi, 1
  add edi, [D_P2]
  and edi, 0xFF
  mov edi, [SINE+edi*4]
  lea edi, [edi+edi*2]
  add edi, ebx
  sar edi, 2
  ; fall x (1 - lift x upward strength)
  mov ebx, 0x10000
  cmp ebp, -16
  jl @f
  mov eax, [D_LIFT]
  imul ecx
  shrd eax, edx, 16
  sub ebx, eax
@@:
  mov eax, [esi+8]
  imul eax, [D_DT]
  imul dword [D_SPEED]
  shrd eax, edx, 16
  imul ebx
  shrd eax, edx, 16
  add [esi+4], eax
  ; (wind + turbulence x sideways strength) x layer wind factor
  mov eax, [D_TURB]
  imul edi
  shrd eax, edx, 16
  add eax, [D_WIND]
  mov edi, [esi+16]
  imul dword [edi+20]
  shrd eax, edx, 16
  imul eax, [D_DT]
  add [esi], eax
if WINDY > 0
  mov eax, [D_WINDY]
  imul dword [edi+20]
  shrd eax, edx, 16
  imul eax, [D_DT]
  add [esi+4], eax
end if
  jmp pt_wrap
end if
]]

-- Draws the particle in slot esi. Its size follows the world on the screen where it is enlarged
-- (Map Render's zoom above 1) and keeps its screen size elsewhere.
T.show = [[
  mov edi, [esi+16]
if LCOLOR > 0
  ; the layer's colour (+40: its blend constants for 565, 555 at +0x100; +44, +48 its colour
  ; spread for 565, 555)
  mov eax, [edi+40]
  mov edx, [edi+44]
  cmp dword [COLORMODE], 0x565
  je sh_col
  add eax, 0x100
  mov edx, [edi+48]
sh_col:
  mov [D_XK], eax
  mov [D_CSPREAD], edx
end if
  ; strength: life x layer alpha (0..1024)
  mov eax, [esi+24]
  imul eax, [edi+24]
  shr eax, 10
  jz sh_ret
  mov [D_A], eax
  ; depth: lower on the screen (nearer) fewer of the layer's particles show, all at the top (far
  ; off); the low half of its phase ranks the particle, and it fades over the last 1/16 of it
  mov ecx, [edi+52]
  test ecx, ecx
  jz sh_near
  mov eax, [esi+4]
  sar eax, 16
  test eax, eax
  jle sh_near
  cmp eax, [D_H]
  jle sh_dy
  mov eax, [D_H]
sh_dy:
  mul ecx
  div dword [D_H]
  mov ecx, 0x10000
  sub ecx, eax
  movzx eax, word [esi+12]
  sub ecx, eax
  jle sh_ret
  cmp ecx, 4096
  jae sh_near
  imul ecx, [D_A]
  shr ecx, 12
  jz sh_ret
  mov [D_A], ecx
sh_near:
  ; width now: particle width x state size x width factor, plus the added step (16.16 cells),
  ; in quarter cells
  mov eax, [esi+20]
  mul dword [D_SIZE]
  shrd eax, edx, 16
  mul dword [D_FAC]
  shrd eax, edx, 16
  add eax, [D_ADD]
  shr eax, 14
  cmp eax, 4
  jge sh_szlo
  mov eax, 4
sh_szlo:
  cmp eax, MASK_MAX*4
  jle sh_szhi
  mov eax, MASK_MAX*4
sh_szhi:
  mov edx, [edi+28]
  mov ebx, [edx+eax*4-16]
  ; smaller than at 100 % and dimmer at its brightest pixel than the 100 % mask: that pixel is
  ; drawn once more at the 100 % weight, so the particle shows wherever it shows at 100 %
  mov dword [D_CA], 0
  cmp dword [D_FAC], 0x10000
  jae sh_strong
  push eax
  mov eax, [esi+20]
  mul dword [D_SIZE]
  shrd eax, edx, 16
  shr eax, 14
  cmp eax, 4
  jge sh_hlo
  mov eax, 4
sh_hlo:
  cmp eax, MASK_MAX*4
  jle sh_hhi
  mov eax, MASK_MAX*4
sh_hhi:
  pop ecx
  cmp ecx, eax
  jae sh_strong
  mov edx, [edi+28]
  mov ebp, [edx+eax*4-16]
  mov ebp, [ebp+8]
  imul ebp, [D_A]
  shr ebp, 10
  mov eax, [ebx+8]
  imul eax, [D_A]
  shr eax, 10
  cmp eax, ebp
  jae sh_strong
  ; full coverage at this strength blends with the 100 % weight
  shl ebp, 5
  mov [D_CA], ebp
  mov eax, [ebx+12]
  mov [D_PX], eax
  mov eax, [ebx+16]
  mov [D_PY], eax
sh_strong:
  ; place: screen position with sway, in cells; the particle's phase sets its sway speed to
  ; 0.75..1.25 and its sway width to 0.5..1.5 times the layer's
  mov eax, [esi+12]
  shr eax, 25
  add eax, 192
  imul eax, [edi+16]
  imul eax, [D_CLK]
  add eax, [esi+12]
  shr eax, 16
  and eax, 0xFF
  mov eax, [SINE+eax*4]
  imul eax, [edi+12]
  mov ecx, [esi+12]
  shr ecx, 18
  and ecx, 127
  add ecx, 64
  imul eax, ecx
  sar eax, 23
  mov ecx, [esi]
  sar ecx, 16
  add ecx, eax
  imul ecx, [D_PLACE]
  sar ecx, 16
  mov edx, [esi+4]
  sar edx, 16
  imul edx, [D_PLACE]
  sar edx, 16
if SLANT > 0
  ; a slanted mask starts its shift left of the particle
  sub ecx, [ebx+20]
end if
  mov [D_L], ecx
  mov [D_T], edx
  mov edi, ebx
  call BLIT
  mov eax, [D_CA]
  test eax, eax
  jz sh_ret
  mov [D_A], eax
  mov ecx, [D_L]
  add ecx, [D_PX]
  mov edx, [D_T]
  add edx, [D_PY]
  mov edi, CORE
  call BLIT
sh_ret:
  ret
]]

-- Blends a mask: with DITHER each row through T.row, else (`blend = "plain"`) toward the colour
-- in 32 steps. With MAPDRAW a mask cell can span several picture pixels (a picture shrunk by
-- taking pixels).
T.blit = [[
; ecx = left, edx = top (cells), edi = mask, [D_A] = strength. Cell n spans the picture pixels
; from n x cell up to (n + 1) x cell.
if MAPDRAW > 0
  cmp dword [D_CELL], 0x10000
  jne bl_cells
end if
  ; one pixel per cell: rows and columns are clipped to the picture once; each row is blended
  ; eight pixels at a time with SSE2 (lanes past the row masked off), except a last partial group
  ; that would reach past the picture, which goes one pixel at a time
  push esi
  push ebx
  movd xmm7, [D_A]
  pshuflw xmm7, xmm7, 0
  punpcklqdq xmm7, xmm7
  pxor xmm6, xmm6
  mov ebx, [edi]
  mov [D_BK], ebx
  ; columns: ebp = first, eax = count
  mov eax, [D_PW]
  sub eax, ecx
  cmp eax, ebx
  jle bf_c1
  mov eax, ebx
bf_c1:
  xor ebp, ebp
  test ecx, ecx
  jns bf_c0
  mov ebp, ecx
  neg ebp
bf_c0:
  sub eax, ebp
  jle bf_done
  add ecx, ebp
  ; groups of eight while they stay inside the picture, the rest one by one
  lea ebx, [eax+7]
  and ebx, -8
  add ebx, ecx
  cmp ebx, [D_PW]
  jg bf_tail
  mov [D_BCOLS], eax
  mov dword [D_BY], 0
  jmp bf_cols
bf_tail:
  mov ebx, eax
  and ebx, 7
  mov [D_BY], ebx
  sub eax, ebx
  mov [D_BCOLS], eax
bf_cols:
  ; rows: ebx = first, eax = count
  mov eax, [edi+4]
  mov ebx, [D_PH]
  sub ebx, edx
  cmp eax, ebx
  jle bf_r1
  mov eax, ebx
bf_r1:
  xor ebx, ebx
  test edx, edx
  jns bf_r0
  mov ebx, edx
  neg ebx
bf_r0:
  sub eax, ebx
  jle bf_done
  mov [D_BROWS], eax
  add edx, ebx
  ; esi = mask byte, edi = pixel of the first drawn row and column
  imul ebx, [D_BK]
  lea esi, [edi+24+ebx]
  add esi, ebp
  imul edx, edx, PITCH
  mov edi, [D_BASE]
  add edi, edx
  lea edi, [edi+ecx*2]
bf_row:
  push esi
  push edi
if DITHER > 0
  call ROW
else
  mov ecx, [D_BCOLS]
bf_quad:
  test ecx, ecx
  jle bf_one
  mov eax, [esi]
  or eax, [esi+4]
  jz bf_qnext
  ; per channel: (ground x (32 - strength) + colour x strength) / 32, strength = coverage x
  ; [D_A] / 1024; the constants at [D_XK]: +0 32, +16 blue mask, +32 green mask, +48 red mask,
  ; +64 blue, +80 green, +96 red, +112 top bit, +128 red shift, +144 + 16 x (n - 1) n lanes
  mov ebx, [D_XK]
  movdqu xmm0, [edi]
  movq xmm1, qword [esi]
  punpcklbw xmm1, xmm6
  psllw xmm1, 6
  pmulhuw xmm1, xmm7
  cmp ecx, 8
  jge bf_qall
  mov eax, ecx
  shl eax, 4
  pand xmm1, [ebx+eax+128]
bf_qall:
  movdqa xmm2, [ebx]
  psubw xmm2, xmm1
  movdqa xmm3, xmm0
  pand xmm3, [ebx+16]
  pmullw xmm3, xmm2
  movdqa xmm4, [ebx+64]
  pmullw xmm4, xmm1
  paddw xmm3, xmm4
  psrlw xmm3, 5
  movdqa xmm4, xmm0
  psrlw xmm4, 5
  pand xmm4, [ebx+32]
  pmullw xmm4, xmm2
  movdqa xmm5, [ebx+80]
  pmullw xmm5, xmm1
  paddw xmm4, xmm5
  psrlw xmm4, 5
  psllw xmm4, 5
  por xmm3, xmm4
  movdqa xmm4, xmm0
  psrlw xmm4, [ebx+128]
  pand xmm4, [ebx+48]
  pmullw xmm4, xmm2
  movdqa xmm5, [ebx+96]
  pmullw xmm5, xmm1
  paddw xmm4, xmm5
  psrlw xmm4, 5
  psllw xmm4, [ebx+128]
  por xmm3, xmm4
  pand xmm0, [ebx+112]
  por xmm3, xmm0
  movdqu [edi], xmm3
bf_qnext:
  add esi, 8
  add edi, 16
  sub ecx, 8
  jmp bf_quad
bf_one:
  mov ecx, [D_BY]
  test ecx, ecx
  jz bf_rend
bf_px:
  movzx eax, byte [esi]
  inc esi
  imul eax, [D_A]
  shr eax, 10
  jz bf_pnext
  ; ground x (32 - strength) + colour x strength, per spread channel; the 555 top bit stays
  movzx edx, word [edi]
  mov ebp, edx
  shl edx, 16
  or edx, ebp
  and edx, [D_MSPREAD]
  mov ebx, 32
  sub ebx, eax
  imul edx, ebx
  imul eax, [D_CSPREAD]
  add edx, eax
  shr edx, 5
  and edx, [D_MSPREAD]
  mov eax, edx
  shr eax, 16
  or edx, eax
  and ebp, [D_ABIT]
  or edx, ebp
  mov [edi], dx
bf_pnext:
  add edi, 2
  dec ecx
  jnz bf_px
bf_rend:
end if
  pop edi
  pop esi
  add esi, [D_BK]
  add edi, PITCH
  dec dword [D_BROWS]
  jnz bf_row
bf_done:
  pop ebx
  pop esi
  ret
if MAPDRAW > 0
bl_cells:
  push esi
  lea esi, [edi+24]
  imul ecx, [D_CELL]
  mov [D_BX], ecx
  imul edx, [D_CELL]
  mov [D_BY], edx
  mov eax, [edi]
  mov [D_BCOLS], eax
  mov eax, [edi+4]
  mov [D_BROWS], eax
bl_row:
  cmp dword [D_BROWS], 0
  je bl_bend
  mov edx, [D_BY]
  mov eax, edx
  add eax, [D_CELL]
  mov [D_BY], eax
  sar edx, 16
  sar eax, 16
  mov [D_BYEND], eax
bl_prow:
  cmp edx, [D_BYEND]
  jge bl_rownext
  cmp edx, 0
  jl bl_pnext
  cmp edx, [D_PH]
  jge bl_bend
  mov ebp, edx
  imul ebp, ebp, PITCH
  add ebp, [D_BASE]
  push edx
  push esi
  mov ebx, [D_BX]
  mov eax, [D_BCOLS]
  mov [D_BK], eax
bl_col:
  movzx eax, byte [esi]
  inc esi
  mov ecx, ebx
  add ebx, [D_CELL]
  imul eax, [D_A]
  shr eax, 10
  jz bl_cnext
  ; the cell's columns on the picture
  sar ecx, 16
  mov edx, ebx
  sar edx, 16
  cmp edx, [D_PW]
  jle bl_xend
  mov edx, [D_PW]
bl_xend:
  test ecx, ecx
  jns bl_xbeg
  xor ecx, ecx
bl_xbeg:
  cmp ecx, edx
  jge bl_cnext
  mov [D_BXEND], edx
bl_px:
  ; ground x (32 - strength) + colour x strength, per spread channel; the 555 top bit stays
  movzx edx, word [ebp+ecx*2]
  mov edi, edx
  shl edi, 16
  or edi, edx
  and edi, [D_MSPREAD]
  and edx, [D_ABIT]
  push edx
  push eax
  neg eax
  add eax, 32
  imul edi, eax
  pop eax
  mov edx, eax
  imul edx, [D_CSPREAD]
  add edi, edx
  shr edi, 5
  and edi, [D_MSPREAD]
  mov edx, edi
  shr edx, 16
  or edi, edx
  pop edx
  or edi, edx
  mov [ebp+ecx*2], di
  inc ecx
  cmp ecx, [D_BXEND]
  jl bl_px
bl_cnext:
  dec dword [D_BK]
  jnz bl_col
  pop esi
  pop edx
bl_pnext:
  inc edx
  jmp bl_prow
bl_rownext:
  add esi, [D_BCOLS]
  dec dword [D_BROWS]
  jmp bl_row
bl_bend:
  pop esi
  ret
end if
]]

-- Blends one row of pixels toward a colour: esi = coverage bytes (0..32), edi = first pixel,
-- [D_BCOLS] pixels in groups of eight (a last group of fewer has its other lanes masked off),
-- then [D_BY] more (fewer than eight) through a scratch group; xmm7 = [D_A] (0..1024) in every
-- word; the colour's constants at [D_XK]. Strength = coverage x [D_A] / 128 (0..256); per
-- channel (ground x (256 - strength) + colour x strength + dither) / 256, the dither an ordered
-- 4 x 4 pattern (one row of it per call), so faint coverage still shows as a fine mix instead of
-- being cut off. Changes eax, ebx, ecx, edx, esi, edi, xmm0..xmm6.
T.row = [[
  mov eax, [D_DROW]
  inc dword [D_DROW]
  and eax, 3
  shl eax, 4
  movdqu xmm6, [D_DITH+eax]
  mov ebx, [D_XK]
  mov ecx, [D_BCOLS]
rw_quad:
  test ecx, ecx
  jle rw_one
  mov eax, [esi]
  or eax, [esi+4]
  jz rw_qnext
  call rw_group
rw_qnext:
  add esi, 8
  add edi, 16
  sub ecx, 8
  jmp rw_quad
rw_one:
  mov ecx, [D_BY]
  test ecx, ecx
  jz rw_rend
  mov dword [D_TA], 0
  mov dword [D_TA+4], 0
  xor eax, eax
rw_tcopy:
  mov dl, [esi+eax]
  mov [D_TA+eax], dl
  mov dx, [edi+eax*2]
  mov [D_TD+eax*2], dx
  inc eax
  cmp eax, ecx
  jb rw_tcopy
  push edi
  push ecx
  mov esi, D_TA
  mov edi, D_TD
  mov ecx, 8
  call rw_group
  pop ecx
  pop edi
  xor eax, eax
rw_tback:
  mov dx, [D_TD+eax*2]
  mov [edi+eax*2], dx
  inc eax
  cmp eax, ecx
  jb rw_tback
rw_rend:
  ret
; eight pixels at edi, their coverage at esi, ecx lanes (8 or more = all); the constants at
; [D_XK] (ebx): +0 256, +16 blue mask, +32 green mask, +48 red mask, +64 blue, +80 green, +96
; red, +112 top bit, +128 red shift, +144 + 16 x (n - 1) n lanes
rw_group:
  movdqu xmm0, [edi]
  movq xmm1, qword [esi]
  pxor xmm2, xmm2
  punpcklbw xmm1, xmm2
  psllw xmm1, 9
  pmulhuw xmm1, xmm7
  cmp ecx, 8
  jge rw_gall
  mov eax, ecx
  shl eax, 4
  pand xmm1, [ebx+eax+128]
rw_gall:
  movdqa xmm2, [ebx]
  psubw xmm2, xmm1
  ; blue
  movdqa xmm3, xmm0
  pand xmm3, [ebx+16]
  pmullw xmm3, xmm2
  movdqa xmm4, [ebx+64]
  pmullw xmm4, xmm1
  paddw xmm3, xmm4
  paddw xmm3, xmm6
  psrlw xmm3, 8
  ; green
  movdqa xmm4, xmm0
  psrlw xmm4, 5
  pand xmm4, [ebx+32]
  pmullw xmm4, xmm2
  movdqa xmm5, [ebx+80]
  pmullw xmm5, xmm1
  paddw xmm4, xmm5
  paddw xmm4, xmm6
  psrlw xmm4, 8
  psllw xmm4, 5
  por xmm3, xmm4
  ; red
  movdqa xmm4, xmm0
  psrlw xmm4, [ebx+128]
  pand xmm4, [ebx+48]
  pmullw xmm4, xmm2
  movdqa xmm5, [ebx+96]
  pmullw xmm5, xmm1
  paddw xmm4, xmm5
  paddw xmm4, xmm6
  psrlw xmm4, 8
  psllw xmm4, [ebx+128]
  por xmm3, xmm4
  pand xmm0, [ebx+112]
  por xmm3, xmm0
  movdqu [edi], xmm3
  ret
]]

-- Like T.row, but brightens instead of mixing toward the colour: each channel becomes the
-- ground x (1 + its colour / 255 x strength / 256), clipped at the channel's top. Dark pixels
-- gain little and bright ones much, so the picture brightens and keeps (even gains) its contrast
-- (a sheet with `blend = "brighten"`). The gains: [D_GK] +0 blue, +16 green, +32 red (words).
T.rowAdd = [[
  mov eax, [D_DROW]
  inc dword [D_DROW]
  and eax, 3
  shl eax, 4
  movdqu xmm6, [D_DITH+eax]
  mov ebx, [D_XK]
  mov ecx, [D_BCOLS]
ra_quad:
  test ecx, ecx
  jle ra_one
  mov eax, [esi]
  or eax, [esi+4]
  jz ra_qnext
  call ra_group
ra_qnext:
  add esi, 8
  add edi, 16
  sub ecx, 8
  jmp ra_quad
ra_one:
  mov ecx, [D_BY]
  test ecx, ecx
  jz ra_rend
  mov dword [D_TA], 0
  mov dword [D_TA+4], 0
  xor eax, eax
ra_tcopy:
  mov dl, [esi+eax]
  mov [D_TA+eax], dl
  mov dx, [edi+eax*2]
  mov [D_TD+eax*2], dx
  inc eax
  cmp eax, ecx
  jb ra_tcopy
  push edi
  push ecx
  mov esi, D_TA
  mov edi, D_TD
  mov ecx, 8
  call ra_group
  pop ecx
  pop edi
  xor eax, eax
ra_tback:
  mov dx, [D_TD+eax*2]
  mov [edi+eax*2], dx
  inc eax
  cmp eax, ecx
  jb ra_tback
ra_rend:
  ret
; eight pixels at edi, their coverage at esi, ecx lanes (8 or more = all); the constants at
; [D_XK] (ebx): +0 256, +16 blue mask, +32 green mask, +48 red mask, +64 blue, +80 green, +96
; red, +112 top bit, +128 red shift, +144 + 16 x (n - 1) n lanes
ra_group:
  movdqu xmm0, [edi]
  movq xmm1, qword [esi]
  pxor xmm2, xmm2
  punpcklbw xmm1, xmm2
  psllw xmm1, 9
  pmulhuw xmm1, xmm7
  cmp ecx, 8
  jge ra_gall
  mov eax, ecx
  shl eax, 4
  pand xmm1, [ebx+eax+128]
ra_gall:
  ; xmm2: the gain multiplier per channel = strength x colour (0..65280), then
  ; ground + (ground x 256) x multiplier / 2^24 (with the dither), at most the channel's top
  mov eax, [D_GK]
  ; blue
  movdqa xmm3, xmm0
  pand xmm3, [ebx+16]
  movdqa xmm2, [eax]
  pmullw xmm2, xmm1
  movdqa xmm4, xmm3
  psllw xmm4, 8
  pmulhuw xmm4, xmm2
  paddw xmm4, xmm6
  psrlw xmm4, 8
  paddw xmm3, xmm4
  pminsw xmm3, [ebx+16]
  ; green
  movdqa xmm4, xmm0
  psrlw xmm4, 5
  pand xmm4, [ebx+32]
  movdqa xmm2, [eax+16]
  pmullw xmm2, xmm1
  movdqa xmm5, xmm4
  psllw xmm5, 8
  pmulhuw xmm5, xmm2
  paddw xmm5, xmm6
  psrlw xmm5, 8
  paddw xmm4, xmm5
  pminsw xmm4, [ebx+32]
  psllw xmm4, 5
  por xmm3, xmm4
  ; red
  movdqa xmm4, xmm0
  psrlw xmm4, [ebx+128]
  pand xmm4, [ebx+48]
  movdqa xmm2, [eax+32]
  pmullw xmm2, xmm1
  movdqa xmm5, xmm4
  psllw xmm5, 8
  pmulhuw xmm5, xmm2
  paddw xmm5, xmm6
  psrlw xmm5, 8
  paddw xmm4, xmm5
  pminsw xmm4, [ebx+48]
  psllw xmm4, [ebx+128]
  por xmm3, xmm4
  pand xmm0, [ebx+112]
  por xmm3, xmm0
  movdqu [edi], xmm3
  ret
]]

-- The same with a colour per pixel (sprites): esi = coverage bytes (0..255), edx = their colour
-- words in the screen's colour mode, edi = first pixel, [D_A] = strength (0..256); strength x
-- coverage / 256 per pixel. Changes eax, ebx, ecx, edx, esi, edi, xmm0..xmm7.
T.rowc = [[
  mov eax, [D_DROW]
  inc dword [D_DROW]
  and eax, 3
  shl eax, 4
  movdqu xmm6, [D_DITH+eax]
  mov ebx, [D_XK]
  mov ecx, [D_BCOLS]
rc_quad:
  test ecx, ecx
  jle rc_one
  mov eax, [esi]
  or eax, [esi+4]
  jz rc_next
  call rc_group
rc_next:
  add esi, 8
  add edx, 16
  add edi, 16
  sub ecx, 8
  jmp rc_quad
rc_one:
  mov ecx, [D_BY]
  test ecx, ecx
  jz rc_ret
  mov dword [D_TA], 0
  mov dword [D_TA+4], 0
  xor eax, eax
rc_copy:
  mov bl, [esi+eax]
  mov [D_TA+eax], bl
  mov bx, [edi+eax*2]
  mov [D_TD+eax*2], bx
  mov bx, [edx+eax*2]
  mov [D_TC+eax*2], bx
  inc eax
  cmp eax, ecx
  jb rc_copy
  mov ebx, [D_XK]
  push edi
  push ecx
  mov esi, D_TA
  mov edx, D_TC
  mov edi, D_TD
  mov ecx, 8
  call rc_group
  pop ecx
  pop edi
  xor eax, eax
rc_back:
  mov bx, [D_TD+eax*2]
  mov [edi+eax*2], bx
  inc eax
  cmp eax, ecx
  jb rc_back
rc_ret:
  ret
rc_group:
  movd xmm7, [D_A]
  pshuflw xmm7, xmm7, 0
  punpcklqdq xmm7, xmm7
  movdqu xmm0, [edi]
  movq xmm1, qword [esi]
  punpcklbw xmm1, xmm1
  pmulhuw xmm1, xmm7
  cmp ecx, 8
  jge rc_gall
  mov eax, ecx
  shl eax, 4
  pand xmm1, [ebx+eax+128]
rc_gall:
  movdqa xmm2, [ebx]
  psubw xmm2, xmm1
  movdqu xmm7, [edx]
  ; blue
  movdqa xmm3, xmm0
  pand xmm3, [ebx+16]
  pmullw xmm3, xmm2
  movdqa xmm4, xmm7
  pand xmm4, [ebx+16]
  pmullw xmm4, xmm1
  paddw xmm3, xmm4
  paddw xmm3, xmm6
  psrlw xmm3, 8
  ; green
  movdqa xmm4, xmm0
  psrlw xmm4, 5
  pand xmm4, [ebx+32]
  pmullw xmm4, xmm2
  movdqa xmm5, xmm7
  psrlw xmm5, 5
  pand xmm5, [ebx+32]
  pmullw xmm5, xmm1
  paddw xmm4, xmm5
  paddw xmm4, xmm6
  psrlw xmm4, 8
  psllw xmm4, 5
  por xmm3, xmm4
  ; red
  movdqa xmm4, xmm0
  psrlw xmm4, [ebx+128]
  pand xmm4, [ebx+48]
  pmullw xmm4, xmm2
  movdqa xmm5, xmm7
  psrlw xmm5, [ebx+128]
  pand xmm5, [ebx+48]
  pmullw xmm5, xmm1
  paddw xmm4, xmm5
  paddw xmm4, xmm6
  psrlw xmm4, 8
  psllw xmm4, [ebx+128]
  por xmm3, xmm4
  pand xmm0, [ebx+112]
  por xmm3, xmm0
  movdqu [edi], xmm3
  ret
]]

-- The screen layer (Map Render): after a zoom module resampled the picture, so its cost is one
-- screen whatever the zoom. Sets the map area, the colour mode, the zoom and the screen's corner
-- on the map, then draws the smoke, the particles (`draw = "screen"`), the sheets, the flash and
-- the lens drops. SCREEN_GAME is 0 when it only has the map editor's test panel to draw.
T.screen = [[
  cmp dword [D_ON], 0
  je sc_ret
if SCREEN_GAME = 0
  cmp dword [GAMEMODE], 1
  jne sc_ret
end if
  mov ebp, [RESX]
  mov ebx, [RESY]
  cmp dword [HUDFLAG], 2
  je sc_full
  sub ebx, 0x80
sc_full:
  mov eax, SURF_W
  sub eax, [CAMX]
  cmp ebp, eax
  jle sc_wok
  mov ebp, eax
sc_wok:
  mov eax, SURF_ROWS
  sub eax, [CAMY]
  cmp ebx, eax
  jle sc_hok
  mov ebx, eax
sc_hok:
  cmp ebp, 8
  jl sc_ret
  cmp ebx, 1
  jl sc_ret
  mov [D_PW], ebp
  mov [D_PH], ebx
  mov edi, [SURFPTR]
  test edi, edi
  jz sc_ret
  mov eax, [CAMY]
  imul eax, eax, PITCH
  add edi, eax
  mov eax, [CAMX]
  lea edi, [edi+eax*2]
  mov [D_BASE], edi
  mov dword [D_MSPREAD], 0x07E0F81F
  mov dword [D_ABIT], 0
  cmp dword [COLORMODE], 0x565
  je sc_mode
  mov dword [D_MSPREAD], 0x03E07C1F
  mov dword [D_ABIT], 0x8000
sc_mode:
  mov eax, [ZOOM]
  cmp dword [ZOOMOUT], 0
  je sc_zoom
  cmp eax, 0x10000
  jb sc_zoom
  shr eax, 1
sc_zoom:
  cmp eax, 0x1000
  jb sc_ret
  mov [D_ZE], eax
  ; the screen's top-left corner on the map: the camera + 150 / + 16, or + 300 / + 32 in the
  ; zoomed-out view (its picture is drawn at half size from the same margin)
  mov eax, [VIEWX]
  mov edx, [VIEWY]
  add eax, 150
  add edx, 16
  cmp dword [ZOOMOUT], 0
  je sc_corner
  add eax, 150
  add edx, 16
sc_corner:
  mov [D_VWX], eax
  mov [D_VWY], edx
if HEAT_ON > 0
  call DRAW_HEAT
end if
if NSMOKE > 0
  call DRAW_SMOKE
end if
  ; the map editor: smoke and the fires' shimmer always (they are no weather), the weather only
  ; while its test panel plays one
  cmp dword [GAMEMODE], 1
  jne sc_weather
  cmp dword [D_EDPLAY], 0
  je sc_panel
sc_weather:
  ; the particles, on the screen's map area
  mov eax, [D_PW]
  mov [D_W], eax
  mov eax, [D_PH]
  mov [D_H], eax
if HAZE_ON > 0
  call DRAW_HAZE
end if
if MAPDRAW = 0
  call VIEW
end if
if NSHEETS > 0
  call DRAW_SHEETS
end if
if LIGHTNING > 0
  call DRAW_FLASH
end if
if NDROPS > 0
  call DRAW_LENS
end if
sc_panel:
if PANEL > 0
  cmp dword [GAMEMODE], 1
  jne sc_ret
  call DRAW_PANEL
end if
sc_ret:
  ret
]]

-- Lens drops over the map area, in real time: each fades by its change, runs down by its speed
-- and is gone when faded out or when it reaches the bottom. A drop whose box is not wholly on the
-- map area is not drawn. Drawing works like BigWings' "Heartfelt" shader: every drop, droplet and
-- line adds its water heights (times its strength) into the height map WMAP and marks the 32 x 32
-- tiles it touches; then each marked tile is drawn once: where the summed height is water, the
-- pixel shows the clean picture moved along the water's slope, lit by it, blended in by the
-- water's strength; then the tiles' heights are cleared. Water that touches merges, nothing is
-- drawn twice.
T.lens = [[
  mov dword [D_LANY], 0
  mov esi, DROPS
  mov dword [D_SI], NDROPS
ln_loop:
  mov ebx, [esi+12]
  test ebx, ebx
  jz ln_next
  mov eax, [esi+20]
  imul eax, [D_RDT]
  add eax, [esi+16]
  cmp eax, 0x100000
  jle ln_amax
  mov eax, 0x100000
ln_amax:
  test eax, eax
  jg ln_alive
  cmp dword [esi+20], 0
  jge ln_azero
  mov dword [esi+12], 0
  jmp ln_next
ln_azero:
  xor eax, eax
ln_alive:
  mov [esi+16], eax
  mov eax, [esi+8]
  imul eax, [D_RDT]
  add [esi+4], eax
  mov ecx, [esi]
  sar ecx, 16
  mov edx, [esi+4]
  sar edx, 16
  mov eax, edx
  add eax, [ebx+4]
  cmp eax, [D_PH]
  jl ln_above
  mov dword [esi+12], 0
  jmp ln_next
ln_above:
  mov eax, edx
  sub eax, [ebx+4]
  jl ln_next
  mov eax, ecx
  sub eax, [ebx+4]
  jl ln_next
  mov eax, ecx
  add eax, [ebx+4]
  cmp eax, [D_PW]
  jge ln_next
  mov eax, [esi+16]
  shr eax, 10
  jz ln_next
  mov [D_LA], eax
  push esi
  call ln_draw
  pop esi
ln_next:
  add esi, DROP_SIZE
  dec dword [D_SI]
  jnz ln_loop
  cmp dword [D_LANY], 0
  je ln_ret
  call LENS_RESOLVE
ln_ret:
  ret

; ecx, edx = the middle pixel, ebx = the water shape: marks its tiles, adds its heights
ln_draw:
  mov dword [D_LANY], 1
  mov eax, edx
  sub eax, [ebx+4]
  sar eax, 5
  mov [D_LTY0], eax
  mov eax, edx
  add eax, [ebx+4]
  sar eax, 5
  mov [D_LTY1], eax
  mov eax, ecx
  sub eax, [ebx+4]
  sar eax, 5
  mov [D_LTX0], eax
  mov eax, ecx
  add eax, [ebx+4]
  sar eax, 5
  mov [D_LTX1], eax
  push ecx
  mov eax, [D_LTY0]
ld_ty:
  mov edi, eax
  imul edi, edi, TCOLS
  add edi, TILES
  mov ecx, [D_LTX0]
ld_tx:
  mov byte [edi+ecx], 1
  inc ecx
  cmp ecx, [D_LTX1]
  jle ld_tx
  inc eax
  cmp eax, [D_LTY1]
  jle ld_ty
  pop ecx
  mov eax, edx
  imul eax, eax, HPITCH
  add eax, ecx
  add eax, WMAP
  mov [D_LC], eax
  mov ecx, [ebx]
  add ebx, 8
  test ecx, ecx
  jz ld_ret
ld_px:
  mov edi, [ebx]
  mov edx, edi
  shr edx, 24
  imul edx, [D_LA]
  shr edx, 10
  shl edi, 8
  sar edi, 8
  add edi, [D_LC]
  movzx eax, byte [edi]
  add eax, edx
  cmp eax, 255
  jbe ld_sat
  mov eax, 255
ld_sat:
  mov [edi], al
  add ebx, 4
  dec ecx
  jnz ld_px
ld_ret:
  ret

]]

-- The lens drops' second half: draws and clears the marked tiles (its own script, for FASM's
-- 64 KB).
T.lensResolve = [[
  mov eax, [D_PH]
  add eax, 31
  shr eax, 5
  mov [D_LNR], eax
  mov eax, [D_PW]
  add eax, 31
  shr eax, 5
  mov [D_LNC], eax
  ; the first and last tile rows with water
  mov dword [D_LR0], -1
  mov dword [D_LR1], -1
  xor edx, edx
lr_scan:
  mov edi, edx
  imul edi, edi, TCOLS
  add edi, TILES
  mov ecx, [D_LNC]
  xor eax, eax
lr_scrow:
  or al, [edi]
  inc edi
  dec ecx
  jnz lr_scrow
  test al, al
  jz lr_scnext
  cmp dword [D_LR0], 0
  jge lr_sclast
  mov [D_LR0], edx
lr_sclast:
  mov [D_LR1], edx
lr_scnext:
  inc edx
  cmp edx, [D_LNR]
  jl lr_scan
  cmp dword [D_LR0], 0
  jl lr_done
  ; a clean copy of those rows (and MAXOFF + 1 more above and below)
  mov eax, [D_LR0]
  shl eax, 5
  sub eax, MAXOFF+1
  jge lr_c0
  xor eax, eax
lr_c0:
  mov edx, [D_LR1]
  inc edx
  shl edx, 5
  add edx, MAXOFF+1
  cmp edx, [D_PH]
  jle lr_c1
  mov edx, [D_PH]
lr_c1:
  sub edx, eax
  jle lr_done
  mov [D_LROWS], edx
  imul eax, eax, PITCH
  mov esi, eax
  add esi, [D_BASE]
  lea edi, [eax+CLEAN]
  cld
lr_copy:
  push esi
  push edi
  mov ecx, [D_PW]
  rep movsw
  pop edi
  pop esi
  add esi, PITCH
  add edi, PITCH
  dec dword [D_LROWS]
  jnz lr_copy
  ; draw the marked tiles
  mov edx, [D_LR0]
lr_ty:
  mov [D_LTY], edx
  xor ecx, ecx
lr_tx:
  mov edi, [D_LTY]
  imul edi, edi, TCOLS
  add edi, TILES
  cmp byte [edi+ecx], 0
  je lr_txnext
  mov [D_LTX], ecx
  call lr_tile
  mov ecx, [D_LTX]
lr_txnext:
  inc ecx
  cmp ecx, [D_LNC]
  jl lr_tx
  mov edx, [D_LTY]
  inc edx
  cmp edx, [D_LR1]
  jle lr_ty
  ; clear the marked tiles' heights and marks
  mov edx, [D_LR0]
lr_cy:
  mov [D_LTY], edx
  xor ecx, ecx
lr_cx:
  mov edi, [D_LTY]
  imul edi, edi, TCOLS
  add edi, TILES
  cmp byte [edi+ecx], 0
  je lr_cxnext
  mov byte [edi+ecx], 0
  push ecx
  mov eax, [D_LTY]
  shl eax, 5
  imul eax, eax, HPITCH
  mov edi, ecx
  shl edi, 5
  add edi, eax
  add edi, WMAP
  mov edx, 32
  xor eax, eax
lr_crow:
  mov ecx, 8
  push edi
  rep stosd
  pop edi
  add edi, HPITCH
  dec edx
  jnz lr_crow
  pop ecx
lr_cxnext:
  inc ecx
  cmp ecx, [D_LNC]
  jl lr_cx
  mov edx, [D_LTY]
  inc edx
  cmp edx, [D_LR1]
  jle lr_cy
lr_done:
  ret

; draws tile [D_LTX], [D_LTY] (its last row and column on the map area are left out, so every
; pixel's right and lower neighbours are on it)
lr_tile:
  mov eax, [D_LTY]
  shl eax, 5
  mov [D_LY], eax
  add eax, 32
  mov edx, [D_PH]
  dec edx
  cmp eax, edx
  jle lt_y1
  mov eax, edx
lt_y1:
  mov [D_LYE], eax
  mov eax, [D_LTX]
  shl eax, 5
  mov [D_LX0], eax
  add eax, 32
  mov edx, [D_PW]
  dec edx
  cmp eax, edx
  jle lt_x1
  mov eax, edx
lt_x1:
  mov [D_LXE], eax
lt_row:
  mov eax, [D_LY]
  cmp eax, [D_LYE]
  jge lt_ret
  mov ecx, [D_LX0]
lt_px:
  cmp ecx, [D_LXE]
  jge lt_rownext
  mov esi, [D_LY]
  imul esi, esi, HPITCH
  add esi, ecx
  add esi, WMAP
  movzx eax, byte [esi]
  movzx ebx, byte [LUTA+eax]
  test ebx, ebx
  jz lt_next
  mov [D_LAP], ebx
  mov ebx, [LUTC+eax*4]
  movzx eax, byte [esi+1]
  mov edx, [LUTC+eax*4]
  sub edx, ebx
  mov [D_LGX], edx
  movzx eax, byte [esi+HPITCH]
  mov eax, [LUTC+eax*4]
  sub eax, ebx
  mov [D_LGY], eax
  ; the light: (3 gx + 4 gy) x LIGHTK / 256, -16..16
  lea ebx, [edx+edx*2]
  lea ebx, [ebx+eax*4]
  imul ebx, ebx, LIGHTK
  sar ebx, 8
  cmp ebx, 16
  jle lt_s1
  mov ebx, 16
lt_s1:
  cmp ebx, -16
  jge lt_s2
  mov ebx, -16
lt_s2:
  mov [D_LSH], ebx
  ; the pixel it shows: moved by the slope, on the map area
  mov eax, [D_LGY]
  imul eax, eax, LKY
  sar eax, 8
  cmp eax, MAXOFF
  jle lt_y2
  mov eax, MAXOFF
lt_y2:
  cmp eax, -MAXOFF
  jge lt_y3
  mov eax, -MAXOFF
lt_y3:
  add eax, [D_LY]
  jge lt_y4
  xor eax, eax
lt_y4:
  cmp eax, [D_PH]
  jl lt_y5
  mov eax, [D_PH]
  dec eax
lt_y5:
  imul esi, eax, PITCH
  mov eax, [D_LGX]
  imul eax, eax, LKX
  sar eax, 8
  cmp eax, MAXOFF
  jle lt_x2
  mov eax, MAXOFF
lt_x2:
  cmp eax, -MAXOFF
  jge lt_x3
  mov eax, -MAXOFF
lt_x3:
  add eax, ecx
  jge lt_x4
  xor eax, eax
lt_x4:
  cmp eax, [D_PW]
  jl lt_x5
  mov eax, [D_PW]
  dec eax
lt_x5:
  lea esi, [esi+eax*2]
  movzx edx, word [CLEAN+esi]
  push ecx
  mov eax, edx
  shl eax, 16
  or edx, eax
  and edx, [D_MSPREAD]
  mov eax, [D_LSH]
  test eax, eax
  jz lt_shaded
  jl lt_dark
  mov ecx, 32
  sub ecx, eax
  imul edx, ecx
  mov ecx, [D_MSPREAD]
  imul ecx, eax
  add edx, ecx
  shr edx, 5
  and edx, [D_MSPREAD]
  jmp lt_shaded
lt_dark:
  neg eax
  mov ecx, 32
  sub ecx, eax
  imul edx, ecx
  shr edx, 5
  and edx, [D_MSPREAD]
lt_shaded:
  pop ecx
  ; blended over the clean pixel; the 555 top bit stays
  mov edi, [D_LY]
  imul edi, edi, PITCH
  lea edi, [edi+ecx*2]
  movzx eax, word [CLEAN+edi]
  mov ebp, eax
  push ecx
  mov ecx, eax
  shl ecx, 16
  or eax, ecx
  and eax, [D_MSPREAD]
  mov ecx, 32
  sub ecx, [D_LAP]
  imul eax, ecx
  imul edx, [D_LAP]
  add eax, edx
  shr eax, 5
  and eax, [D_MSPREAD]
  mov edx, eax
  shr edx, 16
  or eax, edx
  and ebp, [D_ABIT]
  or eax, ebp
  add edi, [D_BASE]
  mov [edi], ax
  pop ecx
lt_next:
  inc ecx
  jmp lt_px
lt_rownext:
  inc dword [D_LY]
  jmp lt_row
lt_ret:
  ret
]]

-- Draws the sheets in their order over the map area: textures that tile the map, moved by the
-- wind and their drift in motion time. A texel is `texel` world pixels, a screen pixel 1 / zoom;
-- a sheet's place moves with the view times its depth, so a deeper sheet slides over the ground
-- as the view scrolls. Each row's coverage is gathered into ROWBUF, then blended by T.row at the
-- sheet's strength: lua's strength times its zoom fade.
T.sheets = [[
  mov esi, SHEET_DATA
  mov dword [D_SI], NSHEETS
ss_loop:
  ; the offset follows the wind and the drift
  mov eax, [D_WIND]
  imul dword [esi+32]
  shrd eax, edx, 16
  add eax, [esi+36]
  imul eax, [D_DT]
  add [esi+44], eax
  mov eax, [D_WINDY]
  imul dword [esi+32]
  shrd eax, edx, 16
  add eax, [esi+40]
  imul eax, [D_DT]
  add [esi+48], eax
  ; strength: lua's, times the zoom fade
  mov eax, [esi+12]
  test eax, eax
  jz ss_next
  mov ecx, [esi+20]
  test ecx, ecx
  jz ss_have
  mov eax, [D_ZE]
  sub eax, [esi+16]
  imul ecx
  shrd eax, edx, 16
  test eax, eax
  jle ss_next
  cmp eax, 0x10000
  jbe ss_fade
  mov eax, 0x10000
ss_fade:
  imul eax, [esi+12]
  shr eax, 16
ss_have:
  test eax, eax
  jz ss_next
  mov [D_A], eax
  movd xmm7, eax
  pshuflw xmm7, xmm7, 0
  punpcklqdq xmm7, xmm7
  pxor xmm6, xmm6
  ; the colour
  mov eax, [esi+60]
  mov ecx, [esi+52]
  cmp dword [COLORMODE], 0x565
  je ss_col
  add eax, 0x100
  mov ecx, [esi+56]
ss_col:
  mov [D_XK], eax
  mov [D_CSPREAD], ecx
  ; texels per screen pixel: (1 / texel) / zoom; the first pixel's texel: view x depth - offset
  mov eax, [esi+28]
  xor edx, edx
  shld edx, eax, 16
  shl eax, 16
  div dword [D_ZE]
  mov [D_SDU], eax
  mov eax, [D_VWX]
  imul dword [esi+24]
  sub eax, [esi+44]
  mov [D_SU], eax
  mov eax, [D_VWY]
  imul dword [esi+24]
  sub eax, [esi+48]
  mov [D_SV], eax
  mov ecx, [esi+72]
  test ecx, ecx
  jz ss_world
  ; a layer the view sinks through: zoom / (1 - zoom / its zoom), around the screen's middle
  ; texels: the view's middle at ground scale, then (1 / zoom - 1 / its zoom) / texel per pixel
  mov eax, [D_PW]
  shr eax, 1
  imul eax, [D_SDU]
  mov edx, [D_VWX]
  imul edx, [esi+28]
  add eax, edx
  sub eax, [esi+44]
  mov [D_SU], eax
  mov eax, [D_PH]
  shr eax, 1
  imul eax, [D_SDU]
  mov edx, [D_VWY]
  imul edx, [esi+28]
  add eax, edx
  sub eax, [esi+48]
  mov [D_SV], eax
  mov eax, [D_SDU]
  sub eax, ecx
  cmp eax, 0x100
  jl ss_next
  mov [D_SDU], eax
  mov ecx, [D_PW]
  shr ecx, 1
  imul ecx, eax
  sub [D_SU], ecx
  mov ecx, [D_PH]
  shr ecx, 1
  imul ecx, eax
  sub [D_SV], ecx
ss_world:
  ; its coverage curve (cover)
  mov eax, [esi+68]
  mov [D_GT], eax
  ; world pixels per screen pixel and the first row's world y, for the terrain field
  xor eax, eax
  mov edx, 1
  div dword [D_ZE]
  mov [D_SDW], eax
  mov eax, [D_VWY]
  shl eax, 16
  mov [D_WY], eax
  ; rows: groups of eight, the rest one by one
  mov eax, [D_PW]
  mov ecx, eax
  and ecx, 7
  mov [D_BY], ecx
  sub eax, ecx
  mov [D_BCOLS], eax
  mov eax, [D_PH]
  mov [D_SROWS], eax
  mov edi, [D_BASE]
  mov dword [D_SLR], -1
  mov dword [D_FN], 0
ss_row:
  push edi
  push esi
  ; the texture row; a screen row that reads the same texture row as the one before keeps the
  ; texture's coverage it has (in ROWBUF, or in TEXBUF for a terrain sheet)
  mov eax, [D_SV]
  shr eax, 16
  and eax, [esi+4]
  cmp eax, [D_SLR]
  je ss_gdone
  mov [D_SLR], eax
  mov ecx, [esi+8]
  shl eax, cl
  add eax, [esi]
  mov ebx, [esi+4]
  mov ebp, [D_SU]
  mov edi, ROWBUF
  cmp dword [esi+64], 0
  je ss_dest
  mov edi, TEXBUF
ss_dest:
  mov ecx, [D_PW]
  ; a texel two or more pixels wide: every other pixel is read, and written twice
  cmp dword [D_SDU], 0x8000
  ja ss_gather
  shr ecx, 1
  jz ss_godd
ss_gather2:
  mov edx, ebp
  shr edx, 16
  and edx, ebx
  movzx edx, byte [eax+edx]
  add edx, [D_GT]
  movzx edx, byte [edx]
  mov dh, dl
  mov [edi], dx
  add ebp, [D_SDU]
  add ebp, [D_SDU]
  add edi, 2
  dec ecx
  jnz ss_gather2
ss_godd:
  test dword [D_PW], 1
  jz ss_gdone
  mov ecx, 1
ss_gather:
  mov edx, ebp
  shr edx, 16
  and edx, ebx
  movzx edx, byte [eax+edx]
  add edx, [D_GT]
  mov dl, [edx]
  mov [edi], dl
  add ebp, [D_SDU]
  inc edi
  dec ecx
  jnz ss_gather
ss_gdone:
  mov esi, [esp]
  mov esi, [esi+64]
  test esi, esi
  jnz ss_field
ss_blend:
  ; the sheet's blend: mixed toward its colour, or brightened by it (+76, gains at +80)
  mov eax, [esp]
  mov ecx, [eax+80]
  mov [D_GK], ecx
  mov eax, [eax+76]
  mov esi, ROWBUF
  mov edi, [esp+4]
  call eax
  pop esi
  pop edi
  add edi, PITCH
  mov eax, [D_SDU]
  add [D_SV], eax
  mov eax, [D_SDW]
  add [D_WY], eax
  dec dword [D_SROWS]
  jnz ss_row
ss_next:
  add esi, SHEET_SIZE
  dec dword [D_SI]
  jnz ss_loop
  ret

ss_field:
  ; the terrain field's strip for the screen row (a byte a pixel), new every other row: it
  ; changes slowly, a cell is a whole tile
  cmp dword [D_FN], 0
  je ss_strip
  test dword [D_SROWS], 1
  jnz ss_combine
ss_strip:
  mov dword [D_FN], 1
  ; the field's row, blended between the two nearest field rows (cell centres; rows outside the
  ; field are zeros) into FROW+1, with a zero on each side
  mov edx, [D_WY]
  add edx, FIELD_DOWN*65536
  sar edx, FIELD_SHIFT_Y
  sub edx, 0x8000
  mov ecx, edx
  shr ecx, 9
  and ecx, 127
  movd xmm5, ecx
  pshuflw xmm5, xmm5, 0
  punpcklqdq xmm5, xmm5
  sar edx, 16
  mov eax, ZEROROW
  cmp edx, FIELD_H
  jae ss_fa
  imul eax, edx, FIELD_W
  add eax, esi
ss_fa:
  inc edx
  mov ecx, ZEROROW
  cmp edx, FIELD_H
  jae ss_fb
  imul ecx, edx, FIELD_W
  add ecx, esi
ss_fb:
  mov edi, FROW+1
  mov edx, (FIELD_W+7)/8
  pxor xmm4, xmm4
ss_flerp:
  movq xmm0, [eax]
  movq xmm1, [ecx]
  punpcklbw xmm0, xmm4
  punpcklbw xmm1, xmm4
  psubw xmm1, xmm0
  pmullw xmm1, xmm5
  psraw xmm1, 7
  paddw xmm0, xmm1
  packuswb xmm0, xmm0
  movq [edi], xmm0
  add eax, 8
  add ecx, 8
  add edi, 8
  dec edx
  jnz ss_flerp
  mov byte [FROW+1+FIELD_W], 0
  ; across: the field blended between the two nearest cells, once for four pixels
  mov esi, FROW
  mov edi, FSTRIP
  mov ebx, [D_VWX]
  shl ebx, 16
  mov ebp, [D_SDW]
  shl ebp, 2
  mov ecx, [D_PW]
  add ecx, 3
  shr ecx, 2
ss_fgroup:
  mov eax, ebx
  sar eax, FIELD_SHIFT_X
  sub eax, 0x8000
  mov edx, eax
  sar eax, 16
  inc eax
  cmp eax, FIELD_W+1
  jae ss_fzero
  shr edx, 8
  and edx, 0xFF
  push ecx
  movzx ecx, byte [esi+eax]
  movzx eax, byte [esi+eax+1]
  sub eax, ecx
  imul eax, edx
  sar eax, 8
  add eax, ecx
  pop ecx
  jmp ss_fput
ss_fzero:
  xor eax, eax
ss_fput:
  mov ah, al
  mov edx, eax
  shl edx, 16
  or eax, edx
  mov [edi], eax
  add edi, 4
  add ebx, ebp
  dec ecx
  jnz ss_fgroup
ss_combine:
  ; coverage = texture x field / 64, at most 32, sixteen pixels at a time
  mov esi, TEXBUF
  mov edx, FSTRIP
  mov edi, ROWBUF
  mov ecx, [D_PW]
  add ecx, 15
  shr ecx, 4
  pxor xmm5, xmm5
  mov eax, 0x00200020
  movd xmm4, eax
  pshufd xmm4, xmm4, 0
ss_cmb:
  movdqu xmm0, [esi]
  movdqu xmm2, [edx]
  movdqa xmm1, xmm0
  movdqa xmm3, xmm2
  punpcklbw xmm0, xmm5
  punpckhbw xmm1, xmm5
  punpcklbw xmm2, xmm5
  punpckhbw xmm3, xmm5
  pmullw xmm0, xmm2
  pmullw xmm1, xmm3
  psrlw xmm0, 6
  psrlw xmm1, 6
  pminsw xmm0, xmm4
  pminsw xmm1, xmm4
  packuswb xmm0, xmm1
  movdqu [edi], xmm0
  add esi, 16
  add edx, 16
  add edi, 16
  dec ecx
  jnz ss_cmb
  jmp ss_blend
]]

-- Heat shimmer over the map area, like the air over hot ground: each block (8 pixels wide, one
-- row high) shows the picture moved by d = (2N - 1) x (1, 0.4) x strength, N read from a noise
-- map (HMAP: 256 x 256 entries of two signed bytes, the sideways and the up-down push, smooth
-- and wrapping) in two layers that scroll up the screen at their own scales and speeds (HEAT_SX,
-- HEAT_SY: 16.16 map texels a block and a row; HEAT_VX, HEAT_VY a motion ms; layer 2 drifts the
-- other way sideways), summed. Strength: slow patches across and up (HEAT_EX, HEAT_EY, HEAT_WE,
-- HEAT_WE2; half to full), [D_HEAT] (0..1024), and a fade to nothing over 32 pixels at the map
-- area's edges, and the zoom (none at 0.35 and below). Sideways up to HEAT_AMP pixels, up or down one row past HEAT_DYT; the source is
-- kept inside the row. Rows above and below are read from copies made before they change: three
-- row buffers at HBUF, HBUF_ROW bytes each, rotated as the rows go down ([D_HP], [D_HC], [D_HN]:
-- the row above, this row and the row below as they were). Each row costs one copy of itself,
-- each block a few sums and, when it moves, one more 16-byte copy.
T.heat = [[
  ; zoomed out the air is farther away: full from zoom 0.75 down, nothing at 0.35 and below
  ; (then it costs nothing)
  mov eax, [D_ZE]
  sub eax, 0x5A00
  jle ht_ret
  cmp eax, 0x6600
  jb ht_zpart
  mov eax, 0x6600
ht_zpart:
  mov ebx, eax
  imul eax, [D_HEAT]
  xor edx, edx
  mov ecx, 0x6600
  div ecx
  mov [D_HZ], eax
  ; the fires' zoomed strength (0..1024)
  mov eax, ebx
  shl eax, 10
  xor edx, edx
  div ecx
  mov [D_HFZ], eax
  mov dword [D_HFON], 0
  mov dword [D_HYS], 0
  mov eax, [D_PH]
  mov [D_HYE], eax
  cmp dword [D_PW], 80
  jl ht_ret
  cmp dword [D_PH], 80
  jl ht_ret
  cmp dword [D_NFIRE], 0
  je ht_nofire
  call HEAT_FIRES
ht_nofire:
  cmp dword [D_HZ], 0
  jne ht_go
  cmp dword [D_HFON], 0
  je ht_ret
  ; only fires shimmer: only their rows
  mov eax, [D_HFY0]
  mov [D_HYS], eax
  mov eax, [D_HFY1]
  mov [D_HYE], eax
ht_go:
  call HEAT_TAB
  cmp dword [D_PW], 80
  jl ht_ret
  cmp dword [D_PH], 80
  jl ht_ret
  cld
  mov dword [D_HP], HBUF
  mov dword [D_HC], HBUF+HBUF_ROW
  mov dword [D_HN], HBUF+2*HBUF_ROW
  ; the first row's place, and the rows above it and itself as they are
  mov eax, [D_HYS]
  imul eax, eax, PITCH
  add eax, [D_BASE]
  mov [D_HROW], eax
  mov esi, eax
  cmp dword [D_HYS], 0
  je ht_top
  sub esi, PITCH
ht_top:
  mov edi, [D_HP]
  mov ecx, [D_PW]
  rep movsw
  mov esi, [D_HROW]
  mov edi, [D_HC]
  mov ecx, [D_PW]
  rep movsw
  mov eax, [D_HYS]
  mov [D_HY], eax
ht_row:
  ; the row below as it is (the last row: itself)
  mov eax, [D_HY]
  inc eax
  cmp eax, [D_PH]
  jb ht_nok
  dec eax
ht_nok:
  imul eax, eax, PITCH
  add eax, [D_BASE]
  mov esi, eax
  mov edi, [D_HN]
  mov ecx, [D_PW]
  rep movsw
  ; this row's patch share (0..4096)
  mov eax, [D_HY]
  imul eax, eax, HEAT_EY
  mov edx, [D_CLK]
  imul edx, edx, HEAT_WE2
  add eax, edx
  shr eax, 8
  and eax, 255
  mov eax, [SINE+eax*4]
  add eax, 65536
  shr eax, 5
  mov [D_HE2], eax
  ; the fade at the top and bottom (0..4096)
  mov eax, [D_HY]
  mov edx, [D_PH]
  dec edx
  sub edx, eax
  cmp eax, edx
  jle ht_fy
  mov eax, edx
ht_fy:
  cmp eax, 32
  jle ht_fy2
  mov eax, 32
ht_fy2:
  mov edx, eax
  imul edx, [D_HFZ]
  mov [D_HFQ], edx
  imul eax, [D_HZ]
  shr eax, 3
  mov [D_HQ], eax
  ; this row's fire cells
  mov eax, [D_HY]
  shr eax, 3
  imul eax, [D_HNB]
  add eax, FMASK
  mov [D_HFROW], eax
  ; the two noise layers' map rows for this row, and their first columns
  mov eax, [D_HY]
  imul eax, eax, HEAT_SY1
  mov edx, [D_CLK]
  imul edx, edx, HEAT_VY1
  add eax, edx
  shr eax, 16
  and eax, 255
  shl eax, 9
  add eax, HMAP
  mov [D_HR1], eax
  mov eax, [D_HY]
  imul eax, eax, HEAT_SY2
  mov edx, [D_CLK]
  imul edx, edx, HEAT_VY2
  add eax, edx
  shr eax, 16
  and eax, 255
  shl eax, 9
  add eax, HMAP
  mov [D_HR2], eax
  xor ebx, ebx
ht_seg:
  cmp ebx, [D_HNB]
  jae ht_rowdone
  mov eax, ebx
  shl eax, 3
  mov [D_HX], eax
  ; strength: (patch shares / 2 + 1/2) x the fades x the zoomed strength (0..4096)
  mov eax, [HTAB+ebx*4]
  imul eax, [D_HE2]
  shr eax, 13
  add eax, [HTAB+HTAB_N*4+ebx*4]
  imul eax, [D_HQ]
  shr eax, 17
  mov ebp, eax
  ; plus the fires' hot air here (0..4080), at most 4096 in all
  cmp dword [D_HFON], 0
  je ht_nof
  mov eax, [D_HFROW]
  movzx eax, byte [eax+ebx]
  imul eax, [D_HFQ]
  shr eax, 11
  add ebp, eax
  cmp ebp, 4096
  jbe ht_nof
  mov ebp, 4096
ht_nof:
  test ebp, ebp
  jz ht_snext
  ; the noise: both layers' pushes summed (-254..254 each way)
  mov eax, [HTAB+HTAB_N*8+ebx*4]
  add eax, [D_HR1]
  movsx ecx, byte [eax]
  movsx esi, byte [eax+1]
  mov eax, [HTAB+HTAB_N*12+ebx*4]
  add eax, [D_HR2]
  movsx edi, byte [eax]
  add ecx, edi
  movsx edi, byte [eax+1]
  add esi, edi
  ; sideways: sum x strength x HEAT_AMP / 2^19, rounded, at most HEAT_AMP
  imul ecx, ebp
  imul ecx, ecx, HEAT_AMP
  add ecx, 0x40000
  sar ecx, 19
  cmp ecx, HEAT_AMP
  jle ht_dxhi
  mov ecx, HEAT_AMP
ht_dxhi:
  cmp ecx, -HEAT_AMP
  jge ht_dxlo
  mov ecx, -HEAT_AMP
ht_dxlo:
  ; up or down a row
  imul esi, ebp
  sar esi, 12
  mov eax, [D_HC]
  cmp esi, HEAT_DYT
  jl ht_dyup
  mov eax, [D_HN]
  jmp ht_dyok
ht_dyup:
  cmp esi, -HEAT_DYT
  jg ht_dyok
  mov eax, [D_HP]
ht_dyok:
  mov esi, eax
  test ecx, ecx
  jnz ht_copy
  cmp esi, [D_HC]
  je ht_snext
ht_copy:
  ; length: 8 or what is left of the row; source column kept inside the row
  mov edx, [D_PW]
  sub edx, [D_HX]
  cmp edx, 8
  jbe ht_lenok
  mov edx, 8
ht_lenok:
  mov eax, [D_HX]
  add eax, ecx
  jns ht_slo
  xor eax, eax
ht_slo:
  mov ecx, [D_PW]
  sub ecx, edx
  cmp eax, ecx
  jle ht_shi
  mov eax, ecx
ht_shi:
  lea esi, [esi+eax*2]
  mov edi, [D_HX]
  shl edi, 1
  add edi, [D_HROW]
  cmp edx, 8
  jne ht_part
  movdqu xmm0, [esi]
  movdqu [edi], xmm0
  jmp ht_snext
ht_part:
  mov ecx, edx
  rep movsw
ht_snext:
  inc ebx
  jmp ht_seg
ht_rowdone:
  mov eax, [D_HP]
  mov edx, [D_HC]
  mov [D_HP], edx
  mov edx, [D_HN]
  mov [D_HC], edx
  mov [D_HN], eax
  add dword [D_HROW], PITCH
  inc dword [D_HY]
  mov eax, [D_HY]
  cmp eax, [D_HYE]
  jb ht_row
ht_ret:
  ret

]]

-- T.heat's tables for each block, once a frame (its own script, so each stays small).
T.heatTab = [[
  ; per block, once a frame: its patch share x its edge fade (HTAB), its edge fade x 2048
  ; (+HTAB_N*4), and both noise layers' map columns (bytes, +HTAB_N*8, +HTAB_N*12)
  mov eax, [D_PW]
  add eax, 7
  shr eax, 3
  mov [D_HNB], eax
  mov eax, [D_CLK]
  imul eax, eax, HEAT_VX1
  mov [D_HU1], eax
  mov eax, [D_CLK]
  imul eax, eax, HEAT_VX2
  neg eax
  mov [D_HU2], eax
  xor ebx, ebx
ht_tab:
  mov eax, ebx
  imul eax, eax, HEAT_EX
  mov edx, [D_CLK]
  imul edx, edx, HEAT_WE
  add eax, edx
  shr eax, 8
  and eax, 255
  mov eax, [SINE+eax*4]
  add eax, 65536
  shr eax, 5
  ; the left and right fade (0..32)
  mov ecx, ebx
  shl ecx, 3
  mov edx, [D_PW]
  sub edx, ecx
  sub edx, 8
  cmp edx, ecx
  jle ht_tfx
  mov edx, ecx
ht_tfx:
  test edx, edx
  jg ht_tfx1
  xor edx, edx
ht_tfx1:
  cmp edx, 32
  jle ht_tfx2
  mov edx, 32
ht_tfx2:
  imul eax, edx
  mov [HTAB+ebx*4], eax
  shl edx, 11
  mov [HTAB+HTAB_N*4+ebx*4], edx
  mov eax, ebx
  imul eax, eax, HEAT_SX1
  add eax, [D_HU1]
  shr eax, 16
  and eax, 255
  add eax, eax
  mov [HTAB+HTAB_N*8+ebx*4], eax
  mov eax, ebx
  imul eax, eax, HEAT_SX2
  add eax, [D_HU2]
  shr eax, 16
  and eax, 255
  add eax, eax
  mov [HTAB+HTAB_N*12+ebx*4], eax
  inc ebx
  cmp ebx, [D_HNB]
  jb ht_tab
  ret
]]

-- The fires' hot air for T.heat (its own script, so each stays small).
T.heatFires = [[
; The fires' hot air: FMASK, one byte (0..255) per block 8 pixels wide and 8 rows high, each the
; strongest fire's share there: strength x (1 - (d / r)^2) inside its radius on the screen.
; [D_HFON] = 1 when any fire is on the screen, [D_HFY0], [D_HFY1] the rows they cover.
  mov eax, [D_PW]
  add eax, 7
  shr eax, 3
  mov [D_HNB], eax
  mov eax, [D_PH]
  add eax, 7
  shr eax, 3
  mov [D_HFR], eax
  imul eax, [D_HNB]
  add eax, 3
  shr eax, 2
  mov ecx, eax
  mov edi, FMASK
  xor eax, eax
  cld
  rep stosd
  mov dword [D_HFY0], 0x7FFFFFFF
  mov dword [D_HFY1], 0
  mov esi, FIRES
  mov eax, [D_NFIRE]
  mov [D_HFN], eax
hf_loop:
  mov eax, [esi+12]
  mov [D_HFS], eax
  ; the screen: (world - the screen's corner) x zoom
  mov eax, [D_VWX]
  shl eax, 16
  mov ecx, [esi]
  sub ecx, eax
  mov eax, ecx
  imul dword [D_ZE]
  mov [D_HFX], edx
  mov eax, [D_VWY]
  shl eax, 16
  mov ecx, [esi+4]
  sub ecx, eax
  mov eax, ecx
  imul dword [D_ZE]
  mov [D_HFYC], edx
  mov eax, [esi+8]
  imul dword [D_ZE]
  cmp edx, 4
  jl hf_next
  mov [D_HFRAD], edx
  mov eax, edx
  imul eax, eax
  mov [D_HFR2], eax
  ; its block rows and columns, inside the screen
  mov eax, [D_HFYC]
  sub eax, edx
  sar eax, 3
  jns hf_b0
  xor eax, eax
hf_b0:
  mov [D_HFB0], eax
  mov eax, [D_HFYC]
  add eax, edx
  sar eax, 3
  inc eax
  cmp eax, [D_HFR]
  jle hf_b1
  mov eax, [D_HFR]
hf_b1:
  mov [D_HFB1], eax
  cmp eax, [D_HFB0]
  jle hf_next
  mov eax, [D_HFX]
  sub eax, edx
  sar eax, 3
  jns hf_c0
  xor eax, eax
hf_c0:
  mov [D_HFC0], eax
  mov eax, [D_HFX]
  add eax, edx
  sar eax, 3
  inc eax
  cmp eax, [D_HNB]
  jle hf_c1
  mov eax, [D_HNB]
hf_c1:
  mov [D_HFC1], eax
  cmp eax, [D_HFC0]
  jle hf_next
  ; the rows it covers
  mov eax, [D_HFB0]
  shl eax, 3
  cmp eax, [D_HFY0]
  jge hf_y0
  mov [D_HFY0], eax
hf_y0:
  mov eax, [D_HFB1]
  shl eax, 3
  cmp eax, [D_HFY1]
  jle hf_y1
  mov [D_HFY1], eax
hf_y1:
  mov dword [D_HFON], 1
  mov ebx, [D_HFB0]
hf_row:
  ; dy^2 from the block's middle
  mov ebp, ebx
  shl ebp, 3
  add ebp, 4
  sub ebp, [D_HFYC]
  imul ebp, ebp
  mov edi, [D_HFC0]
hf_col:
  mov eax, edi
  shl eax, 3
  add eax, 4
  sub eax, [D_HFX]
  imul eax, eax
  add eax, ebp
  mov ecx, [D_HFR2]
  sub ecx, eax
  jle hf_cnext
  mov eax, ecx
  imul eax, [D_HFS]
  xor edx, edx
  div dword [D_HFR2]
  mov ecx, ebx
  imul ecx, [D_HNB]
  add ecx, edi
  cmp al, [FMASK+ecx]
  jbe hf_cnext
  mov [FMASK+ecx], al
hf_cnext:
  inc edi
  cmp edi, [D_HFC1]
  jb hf_col
  inc ebx
  cmp ebx, [D_HFB1]
  jb hf_row
hf_next:
  add esi, 16
  dec dword [D_HFN]
  jnz hf_loop
  mov eax, [D_HFY1]
  cmp eax, [D_PH]
  jbe hf_ok
  mov eax, [D_PH]
  mov [D_HFY1], eax
hf_ok:
  ret
]]

-- A lightning flash over the map area: from [D_FLS] on, ENV's strength for each 16 ms
-- step (0..1024) times the peak [D_FLP], blended toward the lightning colour; after
-- FLASH_STEPS steps the flash ends.
T.flash = [[
  mov eax, [D_FLS]
  test eax, eax
  jz fl_ret
  mov ecx, [D_NOW]
  sub ecx, eax
  cmp ecx, FLASH_STEPS*16
  jb fl_on
  mov dword [D_FLS], 0
  ret
fl_on:
  shr ecx, 4
  mov eax, [ENV+ecx*4]
  imul eax, [D_FLP]
  shr eax, 10
  test eax, eax
  jz fl_ret
  mov [D_A], eax
  movd xmm7, eax
  pshuflw xmm7, xmm7, 0
  punpcklqdq xmm7, xmm7
  pxor xmm6, xmm6
  mov eax, FLXK
  mov ecx, [D_FC565]
  cmp dword [COLORMODE], 0x565
  je fl_col
  add eax, 0x100
  mov ecx, [D_FC555]
fl_col:
  mov [D_XK], eax
  mov [D_CSPREAD], ecx
  mov eax, [D_PW]
  mov ecx, eax
  and ecx, 7
  mov [D_BY], ecx
  sub eax, ecx
  mov [D_BCOLS], eax
  mov eax, [D_PH]
  mov [D_SROWS], eax
  mov edi, [D_BASE]
fl_row:
  push edi
  mov esi, FULLBUF
  call ROW
  pop edi
  add edi, PITCH
  dec dword [D_SROWS]
  jnz fl_row
fl_ret:
  ret
]]

-- Haze: faint fog over the top HAZE_H (16.16) of the map area, strongest at the top row and
-- fading to nothing (squared), in the particles' colour; +HAZE its strength (0..1024, from lua)
T.haze = [[
  mov eax, [D_HAZE]
  test eax, eax
  jz hz_ret
  mov eax, [D_PH]
  imul eax, HAZE_H
  shr eax, 16
  test eax, eax
  jz hz_ret
  mov [D_HZN], eax
  mov dword [D_HZY], 0
  mov eax, HZXK
  mov ecx, [D_C565]
  cmp dword [COLORMODE], 0x565
  je hz_col
  add eax, 0x100
  mov ecx, [D_C555]
hz_col:
  mov [D_XK], eax
  mov [D_CSPREAD], ecx
  mov eax, [D_PW]
  mov ecx, eax
  and ecx, 7
  mov [D_BY], ecx
  sub eax, ecx
  mov [D_BCOLS], eax
  mov edi, [D_BASE]
hz_row:
  ; strength x ((rows - row) / rows)^2
  mov eax, [D_HZN]
  sub eax, [D_HZY]
  jle hz_ret
  shl eax, 16
  xor edx, edx
  div dword [D_HZN]
  mul eax
  shrd eax, edx, 16
  imul eax, [D_HAZE]
  shr eax, 16
  jz hz_ret
  movd xmm7, eax
  pshuflw xmm7, xmm7, 0
  punpcklqdq xmm7, xmm7
  push edi
  mov esi, FULLBUF
  call ROW
  pop edi
  add edi, PITCH
  inc dword [D_HZY]
  jmp hz_row
hz_ret:
  ret
]]

T.spawn = [[
; ecx = 0: a new particle in slot esi in any row from -64 to height + 64, fading in; 1: at its
; row, keeping the slot's strength (changes eax, ecx, edx, edi)
  push ecx
  call sp_init
  pop ecx
  test ecx, ecx
  jnz sp_ret
  mov dword [esi+24], 0
  call sp_rand
  xor edx, edx
  mov ecx, [D_H]
  add ecx, 128
  div ecx
  sub edx, 64
  shl edx, 16
  mov [esi+4], edx
sp_ret:
  ret

; xorshift32 in eax (changes edx)
sp_rand:
  mov eax, [D_RNG]
  mov edx, eax
  shl edx, 13
  xor eax, edx
  mov edx, eax
  shr edx, 17
  xor eax, edx
  mov edx, eax
  shl edx, 5
  xor eax, edx
  mov [D_RNG], eax
  ret

; layer, x, fall speed, phase and width of a new particle in slot esi (changes eax, ecx, edx, edi)
sp_init:
  call sp_rand
  and eax, 0xFFFF
  mov edi, D_LAYERS
  mov ecx, [D_NLAYERS]
sp_lay:
  cmp eax, [edi]
  jb sp_layok
  add edi, LAYER_SIZE
  dec ecx
  jnz sp_lay
  sub edi, LAYER_SIZE
sp_layok:
  mov [esi+16], edi
  call sp_rand
  xor edx, edx
  div dword [D_W]
  shl edx, 16
  mov [esi], edx
  call sp_rand
  mov [esi+12], eax
  shr eax, 16
  mul dword [edi+8]
  shrd eax, edx, 16
  add eax, [edi+4]
  mov [esi+8], eax
  call sp_rand
  shr eax, 16
  mul dword [edi+36]
  shrd eax, edx, 16
  add eax, [edi+32]
  or eax, 1
  mov [esi+20], eax
  ret
]]



-- smoke puffs: +0 x, +4 y (16.16 world px of the normal view), +8 radius (16.16 world px), +12
-- its growth per ms (16.16), +16 rise per ms (16.16), +20 age (ms), +24 life (ms, 0 = free),
-- +28 strength at its fullest (0..1024), +32 how strongly the wind moves it (16.16)
T.SMOKE_SIZE = 0x24
T.SMOKE_MAX = 256
T.SMOKE_MAXR = 63
-- bigger puffs are the largest picture stretched, up to this screen radius
T.SMOKE_BIGR = 320

-- Smoke puffs over the map area, in motion time: each rises, drifts with the wind and grows,
-- fading in over its first quarter and out toward its end, and is drawn as a soft disc of
-- its screen radius (at most SMOKE_MAXR) blended toward the smoke colour row by row with T.row.
T.smoke = [[
  mov eax, SMOKE_XK
  mov dword [D_SMK], 4
  cmp dword [COLORMODE], 0x565
  je sk_col
  add eax, 0x100
  mov dword [D_SMK], 8
sk_col:
  mov [D_XK], eax
  mov dword [D_SMP], SMOKE
  mov dword [D_SMN], NSMOKE
sk_loop:
  mov esi, [D_SMP]
  cmp dword [esi+24], 0
  je sk_next
  ; age in game time; gone at its life
  mov eax, [D_GDT]
  add eax, [esi+20]
  cmp eax, [esi+24]
  jb sk_alive
  mov dword [esi+24], 0
  jmp sk_next
sk_alive:
  mov [esi+20], eax
  ; rise, drift, growth
  mov eax, [esi+16]
  imul eax, [D_GDT]
  sub [esi+4], eax
  mov eax, [D_WIND]
  imul dword [esi+32]
  shrd eax, edx, 16
  imul eax, [D_GDT]
  add [esi], eax
  mov eax, [D_WINDY]
  imul dword [esi+32]
  shrd eax, edx, 16
  imul eax, [D_GDT]
  add [esi+4], eax
  mov eax, [esi+12]
  imul eax, [D_GDT]
  add [esi+8], eax
  ; strength: t = age / life (0..1024), min(4 t, 1) x (1 - t) x its fullest, then / 4 (0..256)
  mov eax, [esi+20]
  xor edx, edx
  shld edx, eax, 10
  shl eax, 10
  div dword [esi+24]
  mov ecx, 1024
  sub ecx, eax
  shl eax, 2
  cmp eax, 1024
  jbe sk_in
  mov eax, 1024
sk_in:
  imul eax, ecx
  shr eax, 10
  imul eax, [esi+28]
  shr eax, 12
  test eax, eax
  jz sk_next
  mov [D_A], eax
  ; the screen: (world - the screen's corner) x zoom; the high dword of 16.16 x 16.16 is whole
  ; pixels
  mov eax, [D_VWX]
  shl eax, 16
  mov ecx, [esi]
  sub ecx, eax
  mov eax, ecx
  imul dword [D_ZE]
  mov [D_SMX], edx
  mov eax, [D_VWY]
  shl eax, 16
  mov ecx, [esi+4]
  sub ecx, eax
  mov eax, ecx
  imul dword [D_ZE]
  mov [D_SMY], edx
  mov eax, [esi+8]
  imul dword [D_ZE]
  cmp edx, 1
  jge sk_rmin
  mov edx, 1
sk_rmin:
  cmp edx, SMOKE_MAXR
  jg sk_big
sk_rmax:
  mov [D_SMR], edx
  ; the sprite at this radius: +0 coverage, +4 565 colours, +8 555 colours
  mov ebx, [SMASKS+edx*4]
  mov eax, [ebx]
  mov [D_SMM], eax
  mov eax, [D_SMK]
  mov eax, [ebx+eax]
  mov [D_SMCP], eax
  lea ecx, [edx*2+1]
  mov [D_SMW], ecx
  ; columns: from max(0, x - r) to min(width, x + r + 1)
  mov eax, [D_SMX]
  sub eax, edx
  mov ebx, 0
  cmp eax, 0
  jge sk_cl
  sub ebx, eax
  xor eax, eax
sk_cl:
  mov [D_SMC], eax
  add [D_SMM], ebx
  shl ebx, 1
  add [D_SMCP], ebx
  mov ecx, [D_SMX]
  add ecx, edx
  inc ecx
  cmp ecx, [D_PW]
  jle sk_cr
  mov ecx, [D_PW]
sk_cr:
  sub ecx, eax
  jle sk_next
  mov eax, ecx
  and ecx, 7
  mov [D_BY], ecx
  sub eax, ecx
  mov [D_BCOLS], eax
  ; rows: from max(0, y - r) to min(height, y + r + 1)
  mov eax, [D_SMY]
  sub eax, edx
  cmp eax, 0
  jge sk_rt
  neg eax
  imul eax, [D_SMW]
  add [D_SMM], eax
  shl eax, 1
  add [D_SMCP], eax
  xor eax, eax
sk_rt:
  mov [D_SMROW], eax
  mov ecx, [D_SMY]
  add ecx, edx
  inc ecx
  cmp ecx, [D_PH]
  jle sk_rb
  mov ecx, [D_PH]
sk_rb:
  sub ecx, eax
  jle sk_next
  mov [D_SMRN], ecx
sk_row:
  mov eax, [D_SMROW]
  imul eax, eax, PITCH
  add eax, [D_BASE]
  mov ecx, [D_SMC]
  lea edi, [eax+ecx*2]
  mov esi, [D_SMM]
  mov edx, [D_SMCP]
  call ROWC
  mov eax, [D_SMW]
  add [D_SMM], eax
  shl eax, 1
  add [D_SMCP], eax
  inc dword [D_SMROW]
  dec dword [D_SMRN]
  jnz sk_row
sk_next:
  add dword [D_SMP], SMOKE_SIZE
  dec dword [D_SMN]
  jnz sk_loop
  ret

; a big puff: the largest picture stretched to radius edx (at most SMOKE_BIGR), each row's
; coverage and colours gathered into SBUFC / SBUFK, then blended with ROWC
sk_big:
  cmp edx, SMOKE_BIGR
  jle sk_bigr
  mov edx, SMOKE_BIGR
sk_bigr:
  mov [D_SMR], edx
  mov ebx, [SMASKS+SMOKE_MAXR*4]
  mov eax, [ebx]
  mov [D_SBC], eax
  mov eax, [D_SMK]
  mov eax, [ebx+eax]
  mov [D_SBK], eax
  ; source step: (2 MAXR + 1) / (2 r + 1), 16.16
  lea ecx, [edx*2+1]
  mov eax, (2*SMOKE_MAXR+1) shl 16
  xor edx, edx
  div ecx
  mov [D_SBS], eax
  mov edx, [D_SMR]
  ; columns: from max(0, x - r) to min(width, x + r + 1)
  mov eax, [D_SMX]
  sub eax, edx
  mov [D_SBL], eax
  cmp eax, 0
  jge sb_cl
  xor eax, eax
sb_cl:
  mov [D_SMC], eax
  mov ecx, [D_SMX]
  add ecx, edx
  inc ecx
  cmp ecx, [D_PW]
  jle sb_cr
  mov ecx, [D_PW]
sb_cr:
  sub ecx, eax
  jle sk_next
  mov [D_SBN], ecx
  mov eax, ecx
  and ecx, 7
  mov [D_BY], ecx
  sub eax, ecx
  mov [D_BCOLS], eax
  ; rows: from max(0, y - r) to min(height, y + r + 1)
  mov eax, [D_SMY]
  sub eax, edx
  mov [D_SBT], eax
  cmp eax, 0
  jge sb_rt
  xor eax, eax
sb_rt:
  mov [D_SMROW], eax
  mov ecx, [D_SMY]
  add ecx, edx
  inc ecx
  cmp ecx, [D_PH]
  jle sb_rb
  mov ecx, [D_PH]
sb_rb:
  sub ecx, eax
  jle sk_next
  mov [D_SMRN], ecx
sb_row:
  ; the source row
  mov eax, [D_SMROW]
  sub eax, [D_SBT]
  imul eax, [D_SBS]
  shr eax, 16
  imul eax, eax, 2*SMOKE_MAXR+1
  mov esi, [D_SBC]
  add esi, eax
  mov edx, [D_SBK]
  lea edx, [edx+eax*2]
  ; gather the columns
  push ebp
  mov eax, [D_SMC]
  sub eax, [D_SBL]
  imul eax, [D_SBS]
  mov ecx, [D_SBN]
  xor edi, edi
sb_g:
  mov ebx, eax
  shr ebx, 16
  movzx ebp, byte [esi+ebx]
  mov [SBUFC+edi], ebp
  movzx ebp, word [edx+ebx*2]
  mov [SBUFK+edi*2], bp
  add eax, [D_SBS]
  inc edi
  dec ecx
  jnz sb_g
  pop ebp
  mov eax, [D_SMROW]
  imul eax, eax, PITCH
  add eax, [D_BASE]
  mov ecx, [D_SMC]
  lea edi, [eax+ecx*2]
  mov esi, SBUFC
  mov edx, SBUFK
  call ROWC
  inc dword [D_SMROW]
  dec dword [D_SMRN]
  jnz sb_row
  jmp sk_next
]]

-- The editor's weather test panel (editor.lua): its picture [D_EDPIC] ([D_EDW] x [D_EDH], a dword
-- a pixel: the colour in the screen's format, its strength 0..32 in bits 16..23) at the top right
-- of the map area, blended in (not while Tab hides the game's menu); its place is kept in [D_EDX],
-- [D_EDY] for the clicks, [D_EDSEEN] = 1 while it is shown. Without
-- the WindowProc chain (NOPROC) a click that starts on it is taken here, the editor sees it too.
T.panel = [[
  ; shown this frame (the clicks go to it only then)
  mov dword [D_EDSEEN], 0
  cmp dword [D_EDON], 0
  je pn_ret
  ; hidden with the game's menu (Tab)
  cmp dword [HUDFLAG], 2
  je pn_ret
  mov esi, [D_EDPIC]
  test esi, esi
  jz pn_ret
  mov eax, [D_PW]
  sub eax, [D_EDW]
  sub eax, 8
  jl pn_ret
  mov edx, [D_PH]
  sub edx, [D_EDH]
  sub edx, 16
  jl pn_ret
  mov [D_EDX], eax
  mov dword [D_EDY], 8
  mov dword [D_EDSEEN], 1
if NOPROC > 0
  mov ecx, [MOUSE+0x34]
  test ecx, ecx
  jz pn_draw
  mov ecx, [MOUSE+0x10]
  sub ecx, eax
  cmp ecx, [D_EDW]
  jae pn_draw
  mov ecx, [MOUSE+0x14]
  sub ecx, 8
  cmp ecx, [D_EDH]
  jae pn_draw
  inc ecx
  mov [D_EDHIT], ecx
pn_draw:
end if
  push ebp
  push ebx
  mov edi, [D_BASE]
  add edi, 8*PITCH
  lea edi, [edi+eax*2]
  mov eax, [D_EDH]
  mov [D_SROWS], eax
pn_row:
  push edi
  mov ecx, [D_EDW]
pn_px:
  mov eax, [esi]
  mov edx, eax
  shr edx, 16
  jz pn_next
  and eax, 0xFFFF
  cmp edx, 32
  jae pn_put
  ; colour x strength + ground x (32 - strength), each channel spread apart
  mov ebx, eax
  shl ebx, 16
  or eax, ebx
  and eax, [D_MSPREAD]
  movzx ebx, word [edi]
  mov ebp, ebx
  shl ebp, 16
  or ebp, ebx
  and ebp, [D_MSPREAD]
  imul eax, edx
  mov ebx, 32
  sub ebx, edx
  imul ebp, ebx
  add eax, ebp
  shr eax, 5
  and eax, [D_MSPREAD]
  mov ebx, eax
  shr ebx, 16
  or eax, ebx
pn_put:
  or eax, [D_ABIT]
  mov [edi], ax
pn_next:
  add esi, 4
  add edi, 2
  dec ecx
  jnz pn_px
  pop edi
  add edi, PITCH
  dec dword [D_SROWS]
  jnz pn_row
  pop ebx
  pop ebp
pn_ret:
  ret
]]

-- The WindowProc in winProcHandler's chain (stdcall: priority, hwnd, message, wParam, lParam):
-- a left button press over the editor's test panel is kept for lua ([D_EDHIT] = its row
-- pixel + 1) and not passed on, nor the release that ends it; everything else goes on.
T.winproc = [[
  mov eax, [esp+12]
  cmp eax, 0x202
  je wp_up
  cmp eax, 0x201
  je wp_down
  cmp eax, 0x203
  jne wp_pass
wp_down:
  cmp dword [D_EDSEEN], 0
  je wp_pass
  cmp dword [GAMEMODE], 1
  jne wp_pass
  mov ecx, [MOUSE+0x10]
  sub ecx, [D_EDX]
  cmp ecx, [D_EDW]
  jae wp_pass
  mov ecx, [MOUSE+0x14]
  sub ecx, [D_EDY]
  cmp ecx, [D_EDH]
  jae wp_pass
  inc ecx
  mov [D_EDHIT], ecx
  mov dword [D_EDHELD], 1
  xor eax, eax
  ret 20
wp_up:
  cmp dword [D_EDHELD], 0
  je wp_pass
  mov dword [D_EDHELD], 0
  xor eax, eax
  ret 20
wp_pass:
  mov eax, CALLNEXT
  jmp eax
]]

return T
