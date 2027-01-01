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
  SBN = 0x424, SBL = 0x428, SBP = 0x42C, SBR = 0x430,
  EDON = 0x480, EDPLAY = 0x484, EDX = 0x488, EDY = 0x48C, EDW = 0x490, EDH = 0x494, EDPIC = 0x498,
  EDHIT = 0x49C, EDHELD = 0x4A0, EDSEEN = 0x4A4, EDCW = 0xCC0, MX = 0x4A8, MY = 0x4AC,
  HAZE = 0x4B0, HZN = 0x4B4, HZY = 0x4B8,
  NON = 0x500, NCX = 0x504, NCY = 0x508, NKXD = 0x50C, NKXS = 0x510, NKYD = 0x514, NKYS = 0x518,
  NRU = 0x51C, NSU = 0x520, NRF = 0x524, NSF = 0x528, NRB = 0x52C, NSB = 0x530,
  NSA = 0x538, NRG = 0x53C, NKA = 0x540, NNB = 0x544, NNR = 0x548, NN = 0x54C, NI = 0x550,
  NUP = 0x554, NTS = 0x558, NY = 0x55C, NP = 0x560, ND = 0x564, NSS = 0x568, NSTR = 0x56C,
  NSX = 0x574, NSY = 0x578, NR = 0x57C, NINV = 0x580, NC0 = 0x584, NC1 = 0x588,
  NR0 = 0x58C, NR1 = 0x590, NDY2 = 0x594,
  NRS = 0x598, NRT = 0x5AC, NGX = 0x5B0,
  NGY = 0x5B4, NCX2 = 0x5B8, NCY2 = 0x5BC, NLF = 0x5C0, NMAP = 0x5C8, NCUT = 0x5CC,
  NSC = 0x5D4, NINVS = 0x5D8, NLW = 0x5DC, NLH = 0x5E0, NPX = 0x5E4, NOBR = 0x5E8,
  NTH = 0x5EC, NTX = 0x5F0, NTY = 0x5F4, NTR = 0x5F8, NHI = 0x5FC, NLWB = 0x600, NTMP = 0x610,
  NTZ = 0x618, NTOFF = 0x62C, NTB = 0x630,
  NHC2 = 0x638, NLK = 0x63C, NLWR = 0x640, NLOS = 0x644, NHL = 0x648, NMX = 0x64C, NMY = 0x650,
  NTCY = 0x654, NTFY = 0x65C, NTW = 0x660, NTFACE = 0x664, NTFM = 0x668,
  NLDY = 0x670, NLD2 = 0x674, NRIM = 0x680, NLUMP = 0x684, NRTH = 0x688,
  NRPX = 0x68C, NRPY = 0x690, NZ = 0x694, NLK2 = 0x698, NLSC = 0x69C, NFLAT = 0x6B0, NLZ = 0x780, NHA = 0x784, NHAK = 0x788, NHBK = 0x78C, NHB = 0x798, NTAGD = 0x79C, NTB = 0x7A8, NDRN = 0x7C0, NTBP = 0x7B8, NDX0 = 0x800, NDY0 = 0x804, NDSR = 0x808, NDV = 0x80C,
  NHO = 0x900, NHV = 0x904, NHIT = 0x908, NHLA = 0x90C, WN = 0x910, NWO = 0x914, NTM2 = 0x918, NWB = 0x920, WTY = 0x930, WTE = 0x934, WTX = 0x938, WTC = 0x93C,
  SXR = 0x940, SXX = 0x944, SXY = 0x948, SXH = 0x94C, SXU = 0x954, SXRET = 0x958, SXF = 0x95C, NTBAS = 0x960, WTM = 0x964, WTB = 0x968,
  NLG = 0x980, NLVN = 0x984, NHIT2 = 0x988, NLEV = 0x98C, NLVS = 0x990,
  NVX = 0x9A0, NVY = 0x9A4, NVK = 0x9A8, NUS = 0x9AC, NRE = 0x9B0, NSE = 0x9B4, NRX = 0x9B8, NSXS = 0x9BC, NSS2 = 0x9C0, NFMR = 0x9C4, NFR = 0x9C8,
  NTIDA = 0x9CC, FLYT = 0x9D0, FLYN = 0x9D4, EPX = 0x9D8, EPY = 0x9DC, EPW = 0x9E0, EPH = 0x9E4, EPF = 0x9E8,
  WTF = 0x9EC, NFL = 0x9F0, NFB = 0x9F4, NFM = 0x9F8, NFH = 0xA00, NFQ = 0xA10, NRTX = 0xA20, NRTY = 0xA24, WTK = 0xA2C, NHF = 0xA30, SXL = 0xA34,
  UHX = 0xA38, UHY = 0xA3C, UHW = 0xA40, UHH = 0xA44, UHU = 0xA48, SLN = 0xA4C, SLF = 0xA50, SLC = 0xA54, SLK = 0xA58, SLI = 0xA5C, SLL = 0xA60, SLX = 0xA64, SLY = 0xA68, SLZ = 0xA6C,
  SLQ = 0xAC0, SLP = 0xAD0, SLFX = 0xAD4, SLFY = 0xAD8, UHL = 0xADC, UHS = 0xAE0, NFBR = 0xAE4, EPK = 0xAE8, NPD = 0xAEC, WXF = 0xAF0, WGL = 0xAF8, WGR = 0xAFC, WML = 0xB00, WMR = 0xB04, SLH = 0xB08, SLS = 0xB0C,
  AVX = 0xB10, NLKEY = 0xB14, YK = 0xB40,
  NFOK = 0xAA0, GZF = 0xA70, NFC = 0xA78, NFCW = 0xA7C, SLB = 0xA84,
  NTDIA = 0x814, NELV = 0x81C, NTOP = 0x820, NLB = 0x824, TOHW = 0x828, TOHR = 0x82C, NBLKW = 0x840, NLA = 0x880, NRB1 = 0x884, NTNONE = 0x890, FFLIP = 0x8C8, FX = 0x8CC, FY = 0x8D0, FW = 0x8D4, FH = 0x8D8, FDATA = 0x8DC, FCORE = 0x8E0, FXS = 0x8E4, FWS = 0x8E8, FYS = 0x8EC, FHS = 0x8F0, FL = 0x8F4, FPW = 0x8F8, NEM = 0x6A0, NBLK = 0x6C0, NRAY = 0x700,
  NTBUF = 0xCD0, SHO = 0xD10, SHN = 0xD50,
}
T.DATA_SIZE = 0xD60
-- +NLKEY: the night colours T.nightApply's table of dark pixels was made for (six dwords)
-- +AVX: 0 not looked yet, 1 the processor has no AVX2, 2 it has (T.sheets asks once); +YK the row blends'
-- constants 32 bytes wide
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
-- Layers `from` times longer than wide are streaks (rain): on the screen they are drawn `size`
-- times as wide and `alpha` times as strong, or drops a pixel or two wide do not show.
T.STREAK = { from = 4, size = 1.6, alpha = 2.1 }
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
-- this frame, set by T.sheets: +84 its strength now (0 = not drawn), +88 its blend constants and +92 its
-- colour spread for the screen's mode, +96 texels per screen pixel, +100, +104 the first pixel's
-- texel, +108 the row's world y, +112 the dither row
T.SHEET_SIZE = 0x80
-- the sheets are drawn over this many rows together (even: the terrain strip is made every other row),
-- so those rows come from memory once and not once per sheet
T.SHEET_BAND = 16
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
  ; D_ON: 1 a match's weather, 2 the map editor's, 0 off
  cmp dword [D_ON], 1
  jne fr_other
  cmp dword [GAMEMODE], 1
  je fr_toeditor
fr_go:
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
  cmp dword [D_ON], 1
  jne fr_edit
end if
  cmp dword [D_RESET], 0
  je fr_noreset
  mov edi, [PBASE]
  mov ecx, PARTS_DW
  xor eax, eax
  cld
  rep stosd
  mov [D_RESET], eax
fr_noreset:
if MAPDRAW > 0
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
; the map editor: only while its test panel plays a weather
fr_edit:
  cmp dword [D_ON], 0
  je fr_ret
  cmp dword [D_RESET], 0
  je fr_edreset
  mov edi, [PBASE]
  mov ecx, PARTS_DW
  xor eax, eax
  cld
  rep stosd
  mov [D_RESET], eax
fr_edreset:
  cmp dword [D_EDPLAY], 0
  jne fr_game
end if
fr_ret:
  ret
; The map editor and the matches each keep their own data block and particles: the first frame in
; the editor and the first one back in a match swap the data block and the particles' buffer (and
; step swaps the lua side), so a match goes on from the last match as if the editor had not been
; opened. The tick period the game's scheduler stores stays the current one.
fr_toeditor:
  call fr_swap
  mov dword [D_ON], 2
  jmp fr_go
fr_other:
  cmp dword [D_ON], 2
  jne fr_ret
  cmp dword [GAMEMODE], 1
  je fr_go
  call fr_swap
  jmp fr_go
fr_swap:
  push dword [D_TICK]
  cld
  mov esi, WDATA
  mov edi, SWAP_D
  mov ecx, DATA_DW
  rep movsd
  mov esi, SAVE_D
  mov edi, WDATA
  mov ecx, DATA_DW
  rep movsd
  mov esi, SWAP_D
  mov edi, SAVE_D
  mov ecx, DATA_DW
  rep movsd
  pop dword [D_TICK]
  xor dword [PBASE], PARTS xor SAVE_PARTS
  inc dword [SWAPS]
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
-- screen pixel: their cost does not grow when the picture is shrunk, and their size on the screen
-- hardly changes with the zoom.
T.view = [[
  mov ecx, [SCALE]
  cmp ecx, 0x400
  jb vw_ret
  cmp ecx, 0x40000
  ja vw_ret
  ; a particle's size hardly follows the zoom: 0.9 + zoom / 10, at least 1 (lua's sizeAt)
  mov eax, [ZOOM]
  cmp eax, 0x100000
  ja vw_ret
  xor edx, edx
  mov ecx, 10
  div ecx
  add eax, 0xE666
  cmp eax, 0x10000
  jae vw_zlo
  mov eax, 0x10000
vw_zlo:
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
  cmp dword [SCALE], 0x10000
  jne zf_ze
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
  mov esi, [PBASE]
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
if STEADY > 0
  je pt_plain
  mov edi, [esi+16]
  cmp dword [edi+56], 0
  je pt_storm
else
  jne pt_storm
end if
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
if DEPTH > 0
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
end if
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
  cmp ecx, 128
  jb rw_eight
  cmp dword [D_AVX], 2
  jne rw_eight
  ; long rows sixteen pixels at a time, the same sums as below
  vbroadcasti128 ymm0, [ebx+0]
  vmovdqu [D_YK+0], ymm0
  vbroadcasti128 ymm0, [ebx+16]
  vmovdqu [D_YK+32], ymm0
  vbroadcasti128 ymm0, [ebx+32]
  vmovdqu [D_YK+64], ymm0
  vbroadcasti128 ymm0, [ebx+48]
  vmovdqu [D_YK+96], ymm0
  vbroadcasti128 ymm0, [ebx+64]
  vmovdqu [D_YK+128], ymm0
  vbroadcasti128 ymm0, [ebx+80]
  vmovdqu [D_YK+160], ymm0
  vbroadcasti128 ymm0, [ebx+96]
  vmovdqu [D_YK+192], ymm0
  vbroadcasti128 ymm0, [ebx+112]
  vmovdqu [D_YK+224], ymm0
  vinserti128 ymm6, ymm6, xmm6, 1
  vinserti128 ymm7, ymm7, xmm7, 1
  sub ecx, 16
rw_wide:
  prefetcht0 [edi+PITCH]
  vpmovzxbw ymm1, [esi]
  vpsllw ymm1, ymm1, 9
  vpmulhuw ymm1, ymm1, ymm7
  vptest ymm1, ymm1
  jz rw_wnext
  vmovdqu ymm0, [edi]
  vmovdqu ymm2, [D_YK]
  vpsubw ymm2, ymm2, ymm1
  vpand ymm3, ymm0, [D_YK+32]
  vpmullw ymm3, ymm3, ymm2
  vpmullw ymm4, ymm1, [D_YK+128]
  vpaddw ymm3, ymm3, ymm6
  vpaddw ymm3, ymm3, ymm4
  vpsrlw ymm3, ymm3, 8
  vpsrlw ymm4, ymm0, 5
  vpand ymm4, ymm4, [D_YK+64]
  vpmullw ymm4, ymm4, ymm2
  vpmullw ymm5, ymm1, [D_YK+160]
  vpaddw ymm4, ymm4, ymm6
  vpaddw ymm4, ymm4, ymm5
  vpsrlw ymm4, ymm4, 8
  vpsllw ymm4, ymm4, 5
  vpor ymm3, ymm3, ymm4
  vpsrlw ymm4, ymm0, [ebx+128]
  vpand ymm4, ymm4, [D_YK+96]
  vpmullw ymm4, ymm4, ymm2
  vpmullw ymm1, ymm1, [D_YK+192]
  vpaddw ymm4, ymm4, ymm6
  vpaddw ymm4, ymm4, ymm1
  vpsrlw ymm4, ymm4, 8
  vpsllw ymm4, ymm4, [ebx+128]
  vpor ymm3, ymm3, ymm4
  vpand ymm0, ymm0, [D_YK+224]
  vpor ymm3, ymm3, ymm0
  vmovdqu [edi], ymm3
rw_wnext:
  add esi, 16
  add edi, 32
  sub ecx, 16
  jge rw_wide
  add ecx, 16
  vzeroupper
rw_eight:
  sub ecx, 8
  jl rw_part
rw_quad:
  movq xmm1, qword [esi]
  pxor xmm2, xmm2
  punpcklbw xmm1, xmm2
  psllw xmm1, 9
  pmulhuw xmm1, xmm7
  ; (no strength anywhere: the ground stays as it is)
  pcmpeqb xmm2, xmm1
  pmovmskb eax, xmm2
  cmp eax, 0xFFFF
  je rw_qnext
  movdqu xmm0, [edi]
  movdqa xmm2, [ebx]
  psubw xmm2, xmm1
  movdqa xmm3, xmm0
  pand xmm3, [ebx+16]
  pmullw xmm3, xmm2
  movdqa xmm4, [ebx+64]
  pmullw xmm4, xmm1
  paddw xmm3, xmm6
  paddw xmm3, xmm4
  psrlw xmm3, 8
  movdqa xmm4, xmm0
  psrlw xmm4, 5
  pand xmm4, [ebx+32]
  pmullw xmm4, xmm2
  movdqa xmm5, [ebx+80]
  pmullw xmm5, xmm1
  paddw xmm4, xmm6
  paddw xmm4, xmm5
  psrlw xmm4, 8
  psllw xmm4, 5
  por xmm3, xmm4
  movdqa xmm4, xmm0
  psrlw xmm4, [ebx+128]
  pand xmm4, [ebx+48]
  pmullw xmm4, xmm2
  pmullw xmm1, [ebx+96]
  paddw xmm4, xmm6
  paddw xmm4, xmm1
  psrlw xmm4, 8
  psllw xmm4, [ebx+128]
  por xmm3, xmm4
  pand xmm0, [ebx+112]
  por xmm3, xmm0
  movdqu [edi], xmm3
rw_qnext:
  add esi, 8
  add edi, 16
  sub ecx, 8
  jge rw_quad
rw_part:
  ; a last group of fewer
  add ecx, 8
  jle rw_one
  call rw_group
  add esi, 8
  add edi, 16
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
  mov edx, [D_GK]
  cmp ecx, 128
  jb ra_eight
  cmp dword [D_AVX], 2
  jne ra_eight
  ; long rows sixteen pixels at a time, the same sums as below
  vbroadcasti128 ymm0, [ebx+0]
  vmovdqu [D_YK+0], ymm0
  vbroadcasti128 ymm0, [ebx+16]
  vmovdqu [D_YK+32], ymm0
  vbroadcasti128 ymm0, [ebx+32]
  vmovdqu [D_YK+64], ymm0
  vbroadcasti128 ymm0, [ebx+48]
  vmovdqu [D_YK+96], ymm0
  vbroadcasti128 ymm0, [ebx+64]
  vmovdqu [D_YK+128], ymm0
  vbroadcasti128 ymm0, [ebx+80]
  vmovdqu [D_YK+160], ymm0
  vbroadcasti128 ymm0, [ebx+96]
  vmovdqu [D_YK+192], ymm0
  vbroadcasti128 ymm0, [ebx+112]
  vmovdqu [D_YK+224], ymm0
  vbroadcasti128 ymm0, [edx+0]
  vmovdqu [D_YK+256], ymm0
  vbroadcasti128 ymm0, [edx+16]
  vmovdqu [D_YK+288], ymm0
  vbroadcasti128 ymm0, [edx+32]
  vmovdqu [D_YK+320], ymm0
  vinserti128 ymm6, ymm6, xmm6, 1
  vinserti128 ymm7, ymm7, xmm7, 1
  sub ecx, 16
ra_wide:
  prefetcht0 [edi+PITCH]
  vpmovzxbw ymm1, [esi]
  vpsllw ymm1, ymm1, 9
  vpmulhuw ymm1, ymm1, ymm7
  vptest ymm1, ymm1
  jz ra_wnext
  vmovdqu ymm0, [edi]
  vpand ymm3, ymm0, [D_YK+32]
  vpmullw ymm2, ymm1, [D_YK+256]
  vpsllw ymm4, ymm3, 8
  vpmulhuw ymm4, ymm4, ymm2
  vpaddw ymm4, ymm4, ymm6
  vpsrlw ymm4, ymm4, 8
  vpaddw ymm3, ymm3, ymm4
  vpminsw ymm3, ymm3, [D_YK+32]
  vpsrlw ymm4, ymm0, 5
  vpand ymm4, ymm4, [D_YK+64]
  vpmullw ymm2, ymm1, [D_YK+288]
  vpsllw ymm5, ymm4, 8
  vpmulhuw ymm5, ymm5, ymm2
  vpaddw ymm5, ymm5, ymm6
  vpsrlw ymm5, ymm5, 8
  vpaddw ymm4, ymm4, ymm5
  vpminsw ymm4, ymm4, [D_YK+64]
  vpsllw ymm4, ymm4, 5
  vpor ymm3, ymm3, ymm4
  vpsrlw ymm4, ymm0, [ebx+128]
  vpand ymm4, ymm4, [D_YK+96]
  vpmullw ymm1, ymm1, [D_YK+320]
  vpsllw ymm5, ymm4, 8
  vpmulhuw ymm5, ymm5, ymm1
  vpaddw ymm5, ymm5, ymm6
  vpsrlw ymm5, ymm5, 8
  vpaddw ymm4, ymm4, ymm5
  vpminsw ymm4, ymm4, [D_YK+96]
  vpsllw ymm4, ymm4, [ebx+128]
  vpor ymm3, ymm3, ymm4
  vpand ymm0, ymm0, [D_YK+224]
  vpor ymm3, ymm3, ymm0
  vmovdqu [edi], ymm3
ra_wnext:
  add esi, 16
  add edi, 32
  sub ecx, 16
  jge ra_wide
  add ecx, 16
  vzeroupper
ra_eight:
  sub ecx, 8
  jl ra_part
ra_quad:
  movq xmm1, qword [esi]
  pxor xmm2, xmm2
  punpcklbw xmm1, xmm2
  psllw xmm1, 9
  pmulhuw xmm1, xmm7
  ; (no strength anywhere: the ground stays as it is)
  pcmpeqb xmm2, xmm1
  pmovmskb eax, xmm2
  cmp eax, 0xFFFF
  je ra_qnext
  movdqu xmm0, [edi]
  movdqa xmm3, xmm0
  pand xmm3, [ebx+16]
  movdqa xmm2, [edx]
  pmullw xmm2, xmm1
  movdqa xmm4, xmm3
  psllw xmm4, 8
  pmulhuw xmm4, xmm2
  paddw xmm4, xmm6
  psrlw xmm4, 8
  paddw xmm3, xmm4
  pminsw xmm3, [ebx+16]
  movdqa xmm4, xmm0
  psrlw xmm4, 5
  pand xmm4, [ebx+32]
  movdqa xmm2, [edx+16]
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
  movdqa xmm4, xmm0
  psrlw xmm4, [ebx+128]
  pand xmm4, [ebx+48]
  pmullw xmm1, [edx+32]
  movdqa xmm5, xmm4
  psllw xmm5, 8
  pmulhuw xmm5, xmm1
  paddw xmm5, xmm6
  psrlw xmm5, 8
  paddw xmm4, xmm5
  pminsw xmm4, [ebx+48]
  psllw xmm4, [ebx+128]
  por xmm3, xmm4
  pand xmm0, [ebx+112]
  por xmm3, xmm0
  movdqu [edi], xmm3
ra_qnext:
  add esi, 8
  add edi, 16
  sub ecx, 8
  jge ra_quad
ra_part:
  ; a last group of fewer
  add ecx, 8
  jle ra_one
  call ra_group
  add esi, 8
  add edi, 16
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
  ; (a zoom module's zoom counts the zoomed-out view already: only an unmagnified 100 % is the
  ; game's own, halved there)
  cmp dword [SCALE], 0x10000
  jne sc_zoom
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
if NIGHT_ON = 0
  call DRAW_SMOKE
end if
end if
  ; the map editor: smoke and the fires' shimmer always (they are no weather), the weather only
  ; while its test panel plays one
  cmp dword [GAMEMODE], 1
  jne sc_weather
  cmp dword [D_EDPLAY], 0
  je sc_ednight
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
if NIGHT_ON > 0
  call DRAW_NIGHT
if NSMOKE > 0
  call DRAW_SMOKE
end if
end if
if LIGHTNING > 0
  call DRAW_FLASH
end if
if NDROPS > 0
  call DRAW_LENS
end if
  jmp sc_panel
sc_ednight:
  ; the editor without a weather: the night alone (its test panel's check box), smoke over it
if NIGHT_ON > 0
  call DRAW_NIGHT
if NSMOKE > 0
  call DRAW_SMOKE
end if
end if
sc_panel:
if PANEL > 0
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
-- All sheets draw one band of SHEET_BAND rows before the next, so the screen stays in the cache.
T.sheets = [[
  ; AVX2, and the system keeps its registers?
  cmp dword [D_AVX], 0
  jne ss_begin
  mov dword [D_AVX], 1
  xor eax, eax
  cpuid
  cmp eax, 7
  jb ss_begin
  mov eax, 1
  cpuid
  and ecx, 0x18000000
  cmp ecx, 0x18000000
  jne ss_begin
  xor ecx, ecx
  xgetbv
  and eax, 6
  cmp eax, 6
  jne ss_begin
  mov eax, 7
  xor ecx, ecx
  cpuid
  test ebx, 0x20
  jz ss_begin
  mov dword [D_AVX], 2
ss_begin:
  mov esi, SHEET_DATA
  mov dword [D_SI], NSHEETS
  mov dword [D_SBN], 0
  ; world pixels per screen pixel, for the terrain field
  xor eax, eax
  mov edx, 1
  div dword [D_ZE]
  mov [D_SDW], eax
  ; rows: groups of eight, the rest one by one
  mov eax, [D_PW]
  mov ecx, eax
  and ecx, 7
  mov [D_BY], ecx
  sub eax, ecx
  mov [D_BCOLS], eax
ss_loop:
  mov dword [esi+84], 0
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
  mov edi, eax
  ; the colour
  mov eax, [esi+60]
  mov ecx, [esi+52]
  cmp dword [COLORMODE], 0x565
  je ss_col
  add eax, 0x100
  mov ecx, [esi+56]
ss_col:
  mov [esi+88], eax
  mov [esi+92], ecx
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
  mov eax, [D_SDU]
  mov [esi+96], eax
  mov eax, [D_SU]
  mov [esi+100], eax
  mov eax, [D_SV]
  mov [esi+104], eax
  mov eax, [D_VWY]
  shl eax, 16
  mov [esi+108], eax
  ; its dither rows go on from the sheet's before
  mov eax, [D_DROW]
  mov [esi+112], eax
  mov ecx, [D_PH]
  add [D_DROW], ecx
  ; (below 4 of 1024 not even full coverage changes a pixel)
  cmp edi, 4
  jb ss_next
  mov [esi+84], edi
  inc dword [D_SBN]
ss_next:
  add esi, SHEET_SIZE
  dec dword [D_SI]
  jnz ss_loop
  cmp dword [D_SBN], 0
  je ss_ret
  ; the bands of rows, the first one so long that a multiple of a band is left
  mov eax, [D_PH]
  mov [D_SBL], eax
  mov eax, [D_BASE]
  mov [D_SBP], eax
  push dword [D_DROW]
ss_band:
  mov eax, [D_SBL]
  and eax, SHEET_BAND-1
  jnz ss_blen
  mov eax, SHEET_BAND
ss_blen:
  mov [D_SBR], eax
  mov esi, SHEET_DATA
  mov dword [D_SI], NSHEETS
ss_sheet:
  mov eax, [esi+84]
  test eax, eax
  jz ss_snext
  mov [D_A], eax
  movd xmm7, eax
  pshuflw xmm7, xmm7, 0
  punpcklqdq xmm7, xmm7
  mov eax, [esi+88]
  mov [D_XK], eax
  mov eax, [esi+92]
  mov [D_CSPREAD], eax
  mov eax, [esi+96]
  mov [D_SDU], eax
  mov eax, [esi+100]
  mov [D_SU], eax
  mov eax, [esi+104]
  mov [D_SV], eax
  mov eax, [esi+108]
  mov [D_WY], eax
  mov eax, [esi+112]
  mov [D_DROW], eax
  ; its coverage curve (cover); its blend's gains
  mov eax, [esi+68]
  mov [D_GT], eax
  mov eax, [esi+80]
  mov [D_GK], eax
  mov eax, [D_SBL]
  mov [D_SROWS], eax
  mov edi, [D_SBP]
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
  cmp dword [D_AVX], 2
  jne ss_scalar
  cmp dword [D_SDU], 0x10000
  jbe ss_vec
ss_scalar:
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
  jmp ss_gdone
ss_vec:
  ; sixteen at a time: how far into the texels each of the sixteen is (texels two or more pixels wide:
  ; two and two read the same, as below)
  mov esi, [D_SDU]
  xor edx, edx
  xor ecx, ecx
  cmp esi, 0x8000
  ja ss_vone
@@:
  mov [D_SHO+ecx*4], edx
  mov [D_SHO+ecx*4+4], edx
  lea edx, [edx+esi*2]
  add ecx, 2
  cmp ecx, 16
  jb @b
  jmp ss_vtex
ss_vone:
  mov [D_SHO+ecx*4], edx
  add edx, esi
  inc ecx
  cmp ecx, 16
  jb ss_vone
ss_vtex:
  ; the row's texels through the coverage curve, in one piece where the texture starts anew
  mov edx, [D_PW]
  dec edx
  imul edx, esi
  movzx ecx, bp
  add edx, ecx
  shr edx, 16
  inc edx
  mov [D_SHN], edx
  push edi
  push ebp
  mov edi, TEXLIN
  mov esi, ebp
  shr esi, 16
  and esi, ebx
  mov ebp, [D_GT]
ss_vrun:
  lea ecx, [ebx+1]
  sub ecx, esi
  cmp ecx, [D_SHN]
  jbe @f
  mov ecx, [D_SHN]
@@:
  sub [D_SHN], ecx
  add esi, eax
  push eax
  push ebx
  push ecx
  shr ecx, 2
  jz ss_vrest
@@:
  movzx eax, byte [esi]
  movzx ebx, byte [esi+1]
  movzx eax, byte [ebp+eax]
  movzx ebx, byte [ebp+ebx]
  mov [edi], al
  mov [edi+1], bl
  movzx eax, byte [esi+2]
  movzx ebx, byte [esi+3]
  movzx eax, byte [ebp+eax]
  movzx ebx, byte [ebp+ebx]
  mov [edi+2], al
  mov [edi+3], bl
  add esi, 4
  add edi, 4
  dec ecx
  jnz @b
ss_vrest:
  pop ecx
  and ecx, 3
  jz ss_vrn
@@:
  movzx eax, byte [esi]
  mov al, [ebp+eax]
  mov [edi], al
  inc esi
  inc edi
  dec ecx
  jnz @b
ss_vrn:
  pop ebx
  pop eax
  xor esi, esi
  cmp [D_SHN], esi
  jne ss_vrun
  pop ebp
  pop edi
  movzx edx, bp
  mov esi, [D_SDU]
  shl esi, 4
  mov ecx, [D_PW]
  add ecx, 15
  shr ecx, 4
@@:
  mov eax, edx
  shr eax, 16
  movzx ebx, dx
  vmovd xmm0, ebx
  vpbroadcastd xmm0, xmm0
  vpaddd xmm1, xmm0, xword [D_SHO]
  vpaddd xmm2, xmm0, xword [D_SHO+16]
  vpaddd xmm3, xmm0, xword [D_SHO+32]
  vpaddd xmm4, xmm0, xword [D_SHO+48]
  vpsrld xmm1, xmm1, 16
  vpsrld xmm2, xmm2, 16
  vpsrld xmm3, xmm3, 16
  vpsrld xmm4, xmm4, 16
  vpackssdw xmm1, xmm1, xmm2
  vpackssdw xmm3, xmm3, xmm4
  vpackuswb xmm1, xmm1, xmm3
  vmovdqu xmm0, xword [TEXLIN+eax]
  vpshufb xmm0, xmm0, xmm1
  vmovdqu xword [edi], xmm0
  add edx, esi
  add edi, 16
  dec ecx
  jnz @b
ss_gdone:
  mov esi, [esp]
  mov esi, [esi+64]
  test esi, esi
  jnz ss_field
ss_blend:
  ; the sheet's blend: mixed toward its colour, or brightened by it (+76, gains at +80)
  mov eax, [esp]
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
  mov eax, [D_SBL]
  sub eax, [D_SROWS]
  cmp eax, [D_SBR]
  jb ss_row
  ; on from here in the next band
  mov eax, [D_SV]
  mov [esi+104], eax
  mov eax, [D_WY]
  mov [esi+108], eax
  mov eax, [D_DROW]
  mov [esi+112], eax
ss_snext:
  add esi, SHEET_SIZE
  dec dword [D_SI]
  jnz ss_sheet
  mov eax, [D_SBR]
  mov ecx, eax
  imul ecx, PITCH
  add [D_SBP], ecx
  sub [D_SBL], eax
  jnz ss_band
  pop dword [D_DROW]
ss_ret:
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
  shr ecx, 1
  rep movsd
  adc ecx, ecx
  rep movsw
  mov esi, [D_HROW]
  mov edi, [D_HC]
  mov ecx, [D_PW]
  shr ecx, 1
  rep movsd
  adc ecx, ecx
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
  shr ecx, 1
  rep movsd
  adc ecx, ecx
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

-- Night: the map picture darkened toward a blue, light around units (torches), fires, braziers and
-- burning arrows, tinted warm. A light map of a cell each 8 x 8 pixels is cleared, every light adds
-- its disc to it, then each pixel's colour channels are multiplied by a factor from the dark tint to
-- the light tint by its light (blended between the four cells around it). Lua writes +NON (0 = off),
-- the tile-to-world constants (+NCX, +NCY, +NKXD, +NKXS, +NKYD, +NKYS per micro unit), the lights'
-- radii (world px) and strengths (0..256) and the tints into NK: +0 the lane ramp 0..7, +16, +32,
-- +48 light minus dark for blue, green, red, +64, +80, +96 dark (256 = unchanged), +112 0x00FF, words.
-- Two light maps: the ground map (everything the terrain drawing draws, units included) gets each
-- light at its own place, the object map at its ground place, and only the cells up to its row
-- (what stands behind it). Buildings and trees are lit by the object map at their base: T.nightTag
-- tags each pixel the game's picture routine draws on the map, and T.nightLayer keeps the tags
-- whose pixel was not drawn over later (OBJ).

-- the night's helpers, each its own script (the light passes call them)
T.nightPut = [[
; a light: on the ground map at screen place eax, edx (a flat oval as the ground lies in the view), cut
; where the tiles' heights block it from its place [D_NMX], [D_NMY] (micro) at height [D_NHL]; and on
; the wall maps at its ground place [D_NGX], [D_NGY] (each facing lit by how it faces the light);
; radius ecx (world px), strength ebx. [D_NHF]: how far [D_NHL] is over the light's ground
nt_put:
if NIGHT_MAPS > 0
  call NIGHT_DREC
end if
  ; its feet's height over the map's zero (screen px; the flattened view: the ground's), for what
  ; lies flat up high
  push eax
  push edx
  mov eax, [D_NHL]
  sub eax, [D_NHF]
  cmp dword [D_NFLAT], 0
  je @f
  mov eax, 8
@@:
  mov eax, [LIFTX+eax*4]
  imul dword [D_ZE]
  shrd eax, edx, 16
  mov [D_NHV], eax
  ; up on a structure (a wall, a tower)?
  mov eax, [D_NLZ]
  sub eax, [D_NLF]
  cmp eax, [D_NELV]
  pop edx
  pop eax
  jle np_low
  ; on the top map (what lies flat about as high) and the top's wall maps, its radius 3/4; nothing of
  ; it on the ground below
  mov dword [D_NHIT], 1
  push ecx
  lea ecx, [ecx+ecx*2]
  shr ecx, 2
  call nt_rays
  push dword [D_NLZ]
  push dword [D_NHV]
  pop dword [D_NLZ]
  mov dword [D_NMAP], TOPMAP
  mov dword [D_NHO], HMAP-TOPMAP
  mov dword [D_NCUT], 0
  mov dword [D_NLOS], 1
  mov dword [D_NLA], D_NBLK
  call NIGHT_SPLAT
  pop dword [D_NLZ]
  mov dword [D_NMAP], LMAPL+NMSZ*4
  call np_walls
  pop ecx
  ret
np_low:
  call nt_rays
  push dword [D_NLZ]
  push dword [D_NHV]
  pop dword [D_NLZ]
  mov dword [D_NMAP], LMAP
  mov dword [D_NHO], HMAP+NMSZ*2-LMAP
  mov dword [D_NCUT], 0
  mov dword [D_NLOS], 1
  mov dword [D_NLA], D_NBLK
  call NIGHT_SPLAT
  pop dword [D_NLZ]
  mov dword [D_NMAP], LMAPL
np_walls:
  mov dword [D_NLA], D_NBLKW
  mov dword [D_NHO], HMAP+NMSZ-LMAPL
  mov dword [D_NCUT], 1
  mov eax, [D_NGX]
  mov edx, [D_NGY]
  mov dword [D_NPD], 0
  cmp dword [D_NMAP], LMAPL+NMSZ*4
  jne @f
  call np_front
@@:
  call NIGHT_SPLAT
  push eax
  mov eax, [D_NPD]
  add [D_NLZ], eax
  pop eax
  cmp dword [D_NLVN], 0
  je @f
  call np_levels
@@:
  mov dword [D_NLOS], 0
  mov eax, [D_NLF]
  mov [D_NLZ], eax
  ret

; a light up on a wall whose neighbouring ground is higher than under it: as if from that ground, or the
; wall's outer face would seem to stand behind it. Its place edx and height [D_NLZ] by [D_NPD] less
np_front:
  cmp dword [D_NFLAT], 0
  jne nf_ret
  pushad
  xor ebx, ebx
  xor esi, esi
nf_l:
  movsx eax, byte [nf_d+esi*2]
  movsx edx, byte [nf_d+esi*2+1]
  mov ecx, [D_NMX]
  sar ecx, 3
  add eax, ecx
  mov ecx, [D_NMY]
  sar ecx, 3
  add edx, ecx
  cmp edx, 400
  jae nf_n
  imul edx, 12
  add edx, ROWT
  cmp eax, [edx+4]
  jl nf_n
  cmp eax, [edx+8]
  jg nf_n
  add eax, [edx]
  movzx eax, byte [HEIGHTS+eax]
  cmp eax, ebx
  jbe nf_n
  mov ebx, eax
nf_n:
  inc esi
  cmp esi, 12
  jb nf_l
  mov ecx, [D_NLG]
  add ecx, 40
  cmp ebx, ecx
  jbe @f
  mov ebx, ecx
@@:
  sub ecx, 40
  cmp ebx, ecx
  jbe nf_x
  mov eax, [LIFT+ebx*4]
  sub eax, [LIFT+ecx*4]
  imul dword [D_ZE]
  shrd eax, edx, 16
  cmp eax, [D_NLZ]
  jle @f
  mov eax, [D_NLZ]
@@:
  mov [D_NPD], eax
  sub [D_NLZ], eax
nf_x:
  popad
  sub edx, [D_NPD]
nf_ret:
  ret
nf_d db 1, 0, -1, 0, 0, 1, 0, -1, 2, 0, -2, 0, 0, 2, 0, -2, 3, 0, -3, 0, 0, 3, 0, -3

; what stands beside the light on lower or higher ground (nt_rays' list [D_NLVS]) sees it from there:
; the light at its place on that ground (if it is higher), as high as it is over it, on wall maps of its own, each cell
; with its ground's height (screen px + 1)
np_levels:
  cmp dword [D_NFLAT], 0
  jne nq_ret
  push esi
  push dword [D_NLZ]
  mov dword [D_NHIT2], 1
  mov dword [D_NMAP], LMAPL+NMSZ*8
  xor esi, esi
nq_level:
  mov edx, [D_NLVS+esi*4]
  mov edx, [LIFT+edx*4]
  push edx
  mov eax, [D_NLG]
  mov eax, [LIFT+eax*4]
  sub eax, edx
  imul dword [D_ZE]
  shrd eax, edx, 16
  mov edx, [esp+4]
  add edx, eax
  ; (ground the light does not even reach up to gets none of it: a cliff's top from its foot)
  cmp edx, 1
  jge @f
  pop eax
  jmp nq_skip
@@:
  mov [D_NLZ], edx
  mov edx, [D_NGY]
  add edx, eax
  mov dword [D_NR0], 1
  mov dword [D_NR1], 0
  mov eax, [D_NGX]
  call NIGHT_SPLAT
  pop eax
  imul dword [D_ZE]
  shrd eax, edx, 16
  inc eax
  push ecx
  mov edx, [D_NR0]
nq_row:
  cmp edx, [D_NR1]
  jg nq_done
  mov edi, edx
  imul edi, [D_NNB]
  mov ecx, [D_NC0]
  add edi, ecx
  lea edi, [HMAP+NMSZ*10+edi*2]
nq_cell:
  cmp ecx, [D_NC1]
  jg nq_next
  cmp word [edi], 0
  jne @f
  mov [edi], ax
@@:
  add edi, 2
  inc ecx
  jmp nq_cell
nq_next:
  inc edx
  jmp nq_row
nq_done:
  pop ecx
nq_skip:
  inc esi
  cmp esi, [D_NLVN]
  jb nq_level
  pop dword [D_NLZ]
  pop esi
nq_ret:
  ret

; tile eax on a light's ray: does something stand there on other ground than the light's (a wall, a
; building without a height map, a tall piece)? Its ground's height to [D_NLVS]
nr_level:
  movzx ecx, byte [HEIGHTS+eax]
  movzx edx, byte [LIVEH+eax]
  lea edi, [ecx+8]
  cmp edx, edi
  ja nv_add
  movzx edx, word [BIDMAP+eax*2]
  test edx, edx
  jz nv_tall
  cmp edx, 2000
  jae nv_tall
if NIGHT_MAPS > 0
  mov edi, edx
  shl edi, 5
  cmp dword [BREC+edi], 0
  jne nv_ret
end if
  imul edx, 0x32C
  movsx ecx, word [BUILDINGS+edx+0xEC]
  cmp ecx, 255
  ja nv_ret
  jmp nv_add
nv_tall:
  mov edx, [D_TOHR]
  cmp byte [edx+eax], 12
  jb nv_ret
nv_add:
  mov edx, ecx
  sub edx, [D_NLG]
  add edx, 4
  cmp edx, 8
  jbe nv_ret
  mov edx, [D_NLVN]
nv_known:
  dec edx
  js nv_new
  mov edi, [D_NLVS+edx*4]
  sub edi, ecx
  add edi, 8
  cmp edi, 16
  ja nv_known
  ret
nv_new:
  mov edx, [D_NLVN]
  cmp edx, 4
  jae nv_ret
  mov [D_NLVS+edx*4], ecx
  inc dword [D_NLVN]
nv_ret:
  ret

; 16 rays from the light over the tiles (8 world px a step, as far as its radius ecx), each stopped
; by the first tile higher than the light + 20: [D_NBLK] the squared screen distance there (or none)
nt_rays:
  pushad
  lea ebp, [ecx+7]
  shr ebp, 3
  cmp ebp, 40
  jbe @f
  mov ebp, 40
@@:
  mov eax, [D_NHL]
  add eax, 20
  mov [D_NRTH], eax
  ; the building the light stands on (it does not block it)
  mov dword [D_NLB], 0
  mov dword [D_NLVN], 0
  mov dword [D_NLG], 8
  mov edx, [D_NMY]
  sar edx, 3
  cmp edx, 400
  jae nr_lb
  imul edx, 12
  add edx, ROWT
  mov eax, [D_NMX]
  sar eax, 3
  cmp eax, [edx+4]
  jl nr_lb
  cmp eax, [edx+8]
  jg nr_lb
  add eax, [edx]
  movzx edx, byte [HEIGHTS+eax]
  mov [D_NLG], edx
  movzx eax, word [BIDMAP+eax*2]
  mov [D_NLB], eax
nr_lb:
  xor ebx, ebx
nr_ray:
  mov eax, [D_NMX]
  shl eax, 8
  mov [D_NRPX], eax
  mov eax, [D_NMY]
  shl eax, 8
  mov [D_NRPY], eax
  xor esi, esi
  mov dword [D_NRB1], 0
  mov eax, [D_NMX]
  sar eax, 3
  mov [D_NRTX], eax
  mov eax, [D_NMY]
  sar eax, 3
  mov [D_NRTY], eax
nr_step:
  inc esi
  cmp esi, ebp
  ja nr_none
  mov eax, [D_NRAY+ebx*8]
  add [D_NRPX], eax
  mov eax, [D_NRAY+ebx*8+4]
  add [D_NRPY], eax
  mov edx, [D_NRPY]
  sar edx, 11
  cmp edx, 400
  jae nr_none
  ; past a corner: a wall running diagonally closes it (both tiles beside the step too high)
  mov eax, [D_NRPX]
  sar eax, 11
  cmp eax, [D_NRTX]
  je nr_same
  cmp edx, [D_NRTY]
  je nr_same
  push eax
  push edx
  mov edx, [D_NRTY]
  call nr_high
  pop edx
  pop eax
  jbe nr_same
  push eax
  push edx
  mov eax, [D_NRTX]
  call nr_high
  pop edx
  pop eax
  ja nr_wall
nr_same:
  mov [D_NRTX], eax
  mov [D_NRTY], edx
  imul edx, 12
  add edx, ROWT
  mov eax, [D_NRPX]
  sar eax, 11
  cmp eax, [edx+4]
  jl nr_none
  cmp eax, [edx+8]
  jg nr_none
  add eax, [edx]
  call nr_level
  ; a wall or hill higher than the light: stops both
  movzx ecx, byte [LIVEH+eax]
  cmp ecx, [D_NRTH]
  ja nr_wall
  ; a tall piece (a building as the game last drew it, not the one the light stands on): stops
  ; the ground map's light only (a building's own walls face its lights)
  cmp dword [D_NRB1], 0
  jne nr_step
  mov edi, [D_TOHR]
  movzx edi, byte [edi+eax]
  cmp edi, 24
  jb nr_step
  movzx edx, word [BIDMAP+eax*2]
  test edx, edx
  jz @f
  cmp edx, [D_NLB]
  je nr_step
@@:
  movzx edx, byte [HEIGHTS+eax]
  add edx, edi
  cmp edx, [D_NRTH]
  jbe nr_step
  mov [D_NRB1], esi
  jmp nr_step
nr_wall:
  mov eax, esi
  mov ecx, 16
  call nr_dist
  mov [D_NBLKW+ebx*4], eax
  mov eax, [D_NRB1]
  test eax, eax
  jnz @f
  mov eax, esi
@@:
  mov ecx, 2
  call nr_dist
  mov [D_NBLK+ebx*4], eax
  jmp nr_next
nr_none:
  mov dword [D_NBLKW+ebx*4], 0x7FFFFFFF
  mov eax, 0x7FFFFFFF
  cmp dword [D_NRB1], 0
  je @f
  mov eax, [D_NRB1]
  mov ecx, 2
  call nr_dist
@@:
  mov [D_NBLK+ebx*4], eax
nr_next:
  inc ebx
  cmp ebx, 16
  jb nr_ray
  popad
  ret

; is tile eax, edx (0..399) higher than the light ("ja")? keeps ebx, esi, edi, ebp
nr_high:
  imul edx, 12
  add edx, ROWT
  cmp eax, [edx+4]
  jl nr_hno
  cmp eax, [edx+8]
  jg nr_hno
  add eax, [edx]
  movzx ecx, byte [LIVEH+eax]
  cmp ecx, [D_NRTH]
  ret
nr_hno:
  xor eax, eax
  ret

; step eax + ecx world px -> its squared screen distance
nr_dist:
  shl eax, 3
  add eax, ecx
  imul dword [D_ZE]
  shrd eax, edx, 16
  imul eax, eax
  ret
]]

-- flames near screen place eax, edx (ecx world px to each side, twice that above it): the cells where
-- fire colours keep their colour (FMAP, a word a cell like the light map; T.nightApply)
T.nightMark = [[
  pushad
  mov esi, eax
  mov edi, edx
  mov eax, ecx
  imul dword [D_ZE]
  shrd eax, edx, 16
  mov ecx, eax
  mov ebp, edi
  sub ebp, eax
  sub ebp, eax
  sar ebp, 3
  jns @f
  xor ebp, ebp
@@:
  add edi, eax
  sar edi, 3
  cmp edi, [D_NNR]
  jl @f
  mov edi, [D_NNR]
  dec edi
@@:
  mov eax, esi
  sub eax, ecx
  sar eax, 3
  jns @f
  xor eax, eax
@@:
  add esi, ecx
  sar esi, 3
  cmp esi, [D_NNB]
  jl @f
  mov esi, [D_NNB]
  dec esi
@@:
nm_row:
  cmp ebp, edi
  jg nm_ret
  mov ebx, ebp
  imul ebx, [D_NNB]
  lea ebx, [FMAP+ebx*2]
  mov edx, eax
@@:
  cmp edx, esi
  jg @f
  mov word [ebx+edx*2], 1
  inc edx
  jmp @b
@@:
  inc ebp
  jmp nm_row
nm_ret:
  popad
  ret
]]

T.nightFlick = [[
; strength ebx x a slow flicker of two waves (74..99 %), each light at its own phase ([D_NI])
nt_flick:
  push eax
  push ecx
  mov ecx, [D_CLK]
  shr ecx, 3
  mov eax, [D_NI]
  imul eax, 53
  add ecx, eax
  and ecx, 0xFF
  mov eax, [SINE+ecx*4]
  sar eax, 12
  mov ecx, [D_CLK]
  imul ecx, 5
  shr ecx, 4
  add ecx, [D_NI]
  add ecx, 64
  and ecx, 0xFF
  mov ecx, [SINE+ecx*4]
  sar ecx, 12
  add eax, ecx
  add eax, 222
  imul ebx, eax
  shr ebx, 8
  pop ecx
  pop eax
  ret
]]

T.nightWorld = [[
; eax, edx micro x, y, ebx the height (0..767) -> eax, edx the world place, as drawn (keeps the others)
nt_world:
  push ecx
  mov ecx, eax
  sub ecx, edx
  mov [D_ND], ecx
  add eax, edx
  mov [D_NSS], eax
  mov eax, [D_ND]
  imul eax, [D_NKXD]
  mov ecx, [D_NSS]
  imul ecx, [D_NKXS]
  add eax, ecx
  add eax, [D_NCX]
  mov edx, [D_ND]
  imul edx, [D_NKYD]
  mov ecx, [D_NSS]
  imul ecx, [D_NKYS]
  add edx, ecx
  add edx, [D_NCY]
  ; the flattened view (both flags set, as renderMap tests them): every place at the ground's 8
  cmp dword [D_NFLAT], 0
  je @f
  sub edx, 8
  pop ecx
  ret
@@:
  sub edx, [LIFTX+ebx*4]
  pop ecx
  ret
]]

T.nightScreen = [[
; eax, edx world place -> eax, edx pixels from the map area's top-left (keeps the others)
nt_screen:
  push ecx
  push ebx
  mov ecx, edx
  sub eax, [D_VWX]
  imul dword [D_ZE]
  shrd eax, edx, 16
  mov ebx, eax
  mov eax, ecx
  sub eax, [D_VWY]
  imul dword [D_ZE]
  shrd eax, edx, 16
  mov edx, eax
  mov eax, ebx
  pop ebx
  pop ecx
  ret
]]

-- the night: the light maps from the units, workshops and fires; then the picture is lit
-- T.night's sizes for this frame (zoom-dependent)
T.nightSetup = [[
  ; this frame: a torch's height (22 world px: held at the chest)
  mov eax, 22
  imul dword [D_ZE]
  shrd eax, edx, 16
  mov [D_NLF], eax
  ; people are lit from there: 86 / 256 less at their feet
  lea ecx, [eax+1]
  mov eax, 86*65536
  xor edx, edx
  div ecx
  mov [D_SLK], eax
  ; flames and lit windows fade as the view moves away: full at 100 %, gone at 60 %
  mov eax, [D_ZE]
  sub eax, 39322
  jns @f
  xor eax, eax
@@:
  cmp eax, 26214
  jbe @f
  mov eax, 26214
@@:
  imul eax, 10
  shr eax, 10
  mov [D_GZF], eax
  ; the wall maps' light height (squared, a float): 5 world px, how far from it a wall's lit part is on
  ; the whole (22 up is the torch, its foot and its top are farther); walls fade up high (full up to 8
  ; world px, then evenly down to 35 % over 160); the colour format's luminance shift
  mov eax, 5
  imul dword [D_ZE]
  shrd eax, edx, 16
  imul eax, eax
  cvtsi2ss xmm0, eax
  movss [D_NHC2], xmm0
  ; a light reaches up to 84 world px above its height (on what stands upright) and down to 120 below; lights 32 up count
  ; as up on a structure
  mov eax, 84
  imul dword [D_ZE]
  shrd eax, edx, 16
  cmp eax, 8
  jge @f
  mov eax, 8
@@:
  mov [D_NHA], eax
  mov ecx, eax
  mov eax, 256*65536
  xor edx, edx
  div ecx
  mov [D_NHAK], eax
  mov eax, 120
  imul dword [D_ZE]
  shrd eax, edx, 16
  cmp eax, 8
  jge @f
  mov eax, 8
@@:
  mov [D_NHB], eax
  mov ecx, eax
  mov eax, 256*65536
  xor edx, edx
  div ecx
  mov [D_NHBK], eax
  mov eax, 24
  imul dword [D_ZE]
  shrd eax, edx, 16
  mov [D_NELV], eax
  ; what lies flat up high (NK, words): its height's share of the zoom; full light from lights up to
  ; 10 world px below it, none from 36; full up to 16 above it, none from 80
  mov eax, [D_ZE]
  shr eax, 3
  cmp eax, 0xFFFF
  jbe @f
  mov eax, 0xFFFF
@@:
  mov edi, NK+288
  call nu_put
  mov ecx, 10
  mov esi, 26
  mov edi, NK+304
  call nu_fade
  mov ecx, 16
  mov esi, 64
  mov edi, NK+368
  call nu_fade
  mov eax, 0xC0C0
  mov edi, NK+416
  call nu_put
  mov eax, 256
  mov edi, NK+432
  call nu_put
  mov eax, [D_NLF]
  mov [D_NLZ], eax
  mov eax, NK+160
  cmp dword [COLORMODE], 0x565
  je @f
  add eax, 16
@@:
  mov [D_NLUMP], eax
  ret
; ecx, esi world px: where a fade begins and its length -> [edi], + 16 (at least 5), + 32 (2^18 / that)
nu_fade:
  mov eax, ecx
  imul dword [D_ZE]
  shrd eax, edx, 16
  call nu_put
  mov eax, esi
  imul dword [D_ZE]
  shrd eax, edx, 16
  cmp eax, 5
  jge @f
  mov eax, 5
@@:
  cmp eax, 511
  jle @f
  mov eax, 511
@@:
  add edi, 16
  call nu_put
  mov ecx, eax
  mov eax, 0x40000
  xor edx, edx
  div ecx
  add edi, 16
nu_put:
  movd xmm0, eax
  pshuflw xmm0, xmm0, 0
  punpcklqdq xmm0, xmm0
  movdqa [edi], xmm0
  ret
]]

T.night = [[
  cmp dword [D_NON], 0
  je nt_ret
  ; the view the map picture was drawn from (a zoom module may show the last one again for a frame or
  ; two while the view moves on)
  push dword [D_VWX]
  push dword [D_VWY]
  cmp dword [D_NVK], 0
  je @f
  mov eax, [D_NVX]
  mov [D_VWX], eax
  mov eax, [D_NVY]
  mov [D_VWY], eax
@@:
  call nt_all
  pop dword [D_VWY]
  pop dword [D_VWX]
nt_ret:
  ret
nt_all:
if NIGHT_MAPS > 0
  mov dword [M_NL], 0
end if
  mov eax, [D_PW]
  shr eax, 3
  add eax, 9
  and eax, -8
  mov [D_NNB], eax
  ; and rows below the picture, as far as the foot of a wall seen in it can lie (213 px of the map
  ; picture, the most a tag tells)
  mov ecx, [D_NLSC]
  cmp ecx, 0x4000
  jb @f
  cmp ecx, 0x100000
  jbe nt_sc0
@@:
  mov ecx, 0x10000
nt_sc0:
  mov eax, 213*8192
  xor edx, edx
  div ecx
  cmp eax, 64
  jbe @f
  mov eax, 64
@@:
  mov ecx, [D_PH]
  shr ecx, 3
  lea ecx, [ecx+eax+4]
  mov [D_NNR], ecx
  mov eax, [D_NNB]
  imul ecx, eax
  shr ecx, 1
  mov [D_NN], ecx
  mov edi, LMAP
  xor eax, eax
  cld
  rep stosd
  mov ecx, [D_NN]
  mov edi, LMAPL
  rep stosd
  mov ecx, [D_NN]
  mov edi, LMAPL+NMSZ
  rep stosd
  mov ecx, [D_NN]
  mov edi, LMAPL+NMSZ*2
  rep stosd
  mov ecx, [D_NN]
  mov edi, LMAPL+NMSZ*3
  rep stosd
  mov ecx, [D_NN]
  mov edi, FMAP
  rep stosd
  mov ecx, [D_NN]
  mov edi, HMAP+NMSZ
  rep stosd
  mov ecx, [D_NN]
  mov edi, HMAP+NMSZ*2
  rep stosd
  ; the maps of the lights up on structures, if there were any
  cmp dword [D_NHIT], 0
  je nt_cl
  mov [D_NHIT], eax
  mov edx, LMAPL+NMSZ*4
@@:
  mov edi, edx
  mov ecx, [D_NN]
  rep stosd
  add edx, NMSZ
  cmp edx, LMAPL+NMSZ*8
  jb @b
  mov ecx, [D_NN]
  mov edi, HMAP
  rep stosd
  mov ecx, [D_NN]
  mov edi, HMAP+NMSZ*5
  rep stosd
  mov ecx, [D_NN]
  mov edi, TOPMAP
  rep stosd
nt_cl:
  ; and those of the lights on other ground
  cmp dword [D_NHIT2], 0
  je nt_cl2
  mov dword [D_NHIT2], 0
  xor eax, eax
  mov edx, LMAPL+NMSZ*8
@@:
  mov edi, edx
  mov ecx, [D_NN]
  rep stosd
  add edx, NMSZ
  cmp edx, LMAPL+NMSZ*12
  jb @b
  mov ecx, [D_NN]
  mov edi, HMAP+NMSZ*9
  rep stosd
  mov ecx, [D_NN]
  mov edi, HMAP+NMSZ*10
  rep stosd
nt_cl2:
  call NIGHT_SETUP
  mov dword [D_NLOS], 0
  mov dword [D_NFC], 0
  ; the map picture's scale (its pixels per screen pixel, 16.16), as the night layer last saw it
  ; (a zoom module may skip drawing the map some frames and reset its scale then), and back
  mov ecx, [D_NLSC]
  cmp ecx, 0x4000
  jb @f
  cmp ecx, 0x100000
  jbe nt_sc
@@:
  mov ecx, 0x10000
nt_sc:
  mov [D_NSC], ecx
  xor eax, eax
  mov edx, 1
  div ecx
  mov [D_NINVS], eax
  ; the units (T.night's nt_carry: which of them carry a light)
  mov ecx, [UNITS]
  cmp ecx, UNIT_CAP
  jbe @f
  mov ecx, UNIT_CAP
@@:
  mov [D_NN], ecx
  mov dword [D_NI], 1
  inc dword [D_NFR]
  mov esi, UNITS+0x614+0x490
nt_unit:
  mov eax, [D_NI]
  cmp eax, [D_NN]
  jae nt_blds
  movzx eax, word [esi+0x8C]
  test eax, eax
  jz nt_unext
  cmp eax, 3
  je nt_unext
  ; the priest in his church (its lights burn while he says mass)
  cmp word [esi+0x8E], 33
  jne @f
  cmp word [esi+0x2C0], 2
  je nt_uin
@@:
  ; not drawn: vanished (in a gatehouse)
  cmp dword [esi+0x68], 0
  jne nt_unext
  movzx eax, word [esi+0x2C0]
  sub eax, 0x6F
  cmp eax, 5
  ja nt_uvis
  ; dying or dead (states 0x6F..0x74): its torch is out for good, only burning ones burn down
  movzx eax, word [esi+0x8E]
  cmp eax, 80
  jae nt_unext
  cmp byte [NTYPES+eax], 5
  je nt_uvis
  mov eax, [D_NI]
  mov byte [NTLEV+eax], 0
  jmp nt_unext
nt_uin:
  ; inside its workplace: that building glows
  movzx eax, word [esi+0x338]
  test eax, eax
  jz nt_unext
  cmp eax, 2000
  jae nt_unext
  mov byte [NOCC+eax], 1
  jmp nt_unext
nt_uvis:
  movzx ecx, word [esi+0x8E]
  cmp ecx, 80
  jae nt_unext
  movzx edx, byte [NTYPES+ecx]
  cmp edx, 1
  je nt_unext
  mov [D_NTB], edx
  mov eax, [esi+0xD4]
  cmp eax, NTILES
  jae nt_unext
if NIGHT_MAPS > 0
  ; on top of a tower or gatehouse (MANT 1: not in its passage), or in a keep (2): it is manned
  movzx edx, word [BIDMAP+eax*2]
  cmp edx, 2000
  jae @f
  imul ebx, edx, 0x32C
  movzx ebx, word [BUILDINGS+ebx+0xD2]
  cmp ebx, 255
  ja @f
  movzx ebx, byte [MANT+ebx]
  test ebx, ebx
  jz @f
  cmp ebx, 2
  je nt_uman
  cmp word [esi+0xBC], 0
  je @f
  cmp byte [esi+UPASS], 0
  jne @f
nt_uman:
  mov byte [NOCC+edx], 1
  ; (under a roof that is shown closed: the building's own lights show it)
  cmp byte [BRF+edx], 0
  jne nt_unext
@@:
end if
  mov edx, [D_NTB]
  call nt_carry
  jc nt_unext
  mov eax, [esi+0xD4]
  ; its ground: the tile's base height (without a wall)
  movzx ebx, byte [HEIGHTS+eax]
  movsx eax, word [esi+0xB6]
  movsx edx, word [esi+0xB8]
  call NIGHT_WORLD
  call NIGHT_SCREEN
  mov [D_NGX], eax
  mov [D_NGY], edx
  ; its height: terrain + building height (up on towers), at least the tile's live height (up on a
  ; wall), 0..767
  movsx eax, word [esi+0xBA]
  cmp eax, 767
  jbe @f
  xor eax, eax
@@:
  movsx edx, word [esi+0xBC]
  cmp edx, 767
  jbe @f
  xor edx, edx
@@:
  add eax, edx
  mov edx, [esi+0xD4]
  movzx ebx, byte [LIVEH+edx]
  cmp eax, ebx
  jbe @f
  mov ebx, eax
@@:
  cmp ebx, 767
  jbe @f
  mov ebx, 767
@@:
  mov [D_NHL], ebx
  movsx eax, word [esi+0xB6]
  movsx edx, word [esi+0xB8]
  mov [D_NMX], eax
  mov [D_NMY], edx
  call NIGHT_WORLD
  call NIGHT_SCREEN
  mov [D_NCX2], eax
  mov [D_NCY2], edx
  ; its light's height over its ground (screen px): how high it stands + the torch
  mov eax, [D_NGY]
  sub eax, edx
  jns @f
  xor eax, eax
@@:
  add eax, [D_NLF]
  mov [D_NLZ], eax
  ; at its feet: a flat oval
  mov ebx, [D_NUS]
  call NIGHT_FLICK
  ; (what it is lit by itself: T.nightSlots)
  mov ecx, [D_NFR]
  shl ecx, 8
  imul eax, ebx, 46
  shr eax, 6
  cmp eax, 128
  jbe @f
  mov eax, 128
@@:
  or ecx, eax
  mov eax, [D_NI]
  mov [NCAR+eax*4], ecx
  mov eax, [D_NCX2]
  mov edx, [D_NCY2]
  mov ecx, [D_NRT]
  call NIGHT_PUT
nt_unext:
  add esi, 0x490
  inc dword [D_NI]
  jmp nt_unit
nt_blds:
if NIGHT_MAPS > 0
  ; the buildings someone is in or on (NOCC, anew each frame): NWS 255, and falling by one every other
  ; frame after, so their lights stay on for some seconds more
  mov eax, [D_NFR]
  and eax, 1
  imul eax, 0x01010101
  movd xmm1, eax
  pshufd xmm1, xmm1, 0
  pxor xmm2, xmm2
  pcmpeqb xmm4, xmm4
  xor edx, edx
@@:
  movdqu xmm0, [NOCC+edx]
  movdqu [NOCC+edx], xmm2
  pcmpeqb xmm0, xmm2
  pxor xmm0, xmm4
  movdqu xmm3, [NWS+edx]
  psubusb xmm3, xmm1
  por xmm3, xmm0
  movdqu [NWS+edx], xmm3
  add edx, 16
  cmp edx, 2000
  jb @b
end if
nt_ents:
  jmp NIGHT_ENTS

; does unit esi (number [D_NI], kind edx) carry a light: its radius to [D_NRT], strength to [D_NUS];
; carry set: none. Fire units always, siege engines while manned; of the others one in so many (NTNAT),
; and one of each group that has none of those (NTHOLD; looked at every eighth frame), so a lone
; worker has a torch and a troop a few. It comes up and goes out over half a second (NTLEV).
nt_carry:
  mov edi, [D_NI]
  movzx eax, word [esi+0x2C0]
  sub eax, 0x6E
  cmp eax, 6
  jbe nc_end
  cmp edx, 2
  je nc_slave
  cmp edx, 5
  je nc_burn
  mov ecx, [D_NRU]
  mov ebx, [D_NSU]
  cmp edx, 3
  je nc_always
  cmp edx, 4
  je nc_eng
  ; a torch: its cell of 8 x 8 tiles
  mov edi, [D_NI]
  movsx eax, word [esi+0xB6]
  movsx ebx, word [esi+0xB8]
  cmp eax, 3200
  jae nc_no
  cmp ebx, 3200
  jae nc_no
  shr eax, 6
  shr ebx, 6
  shl ebx, 6
  lea ebx, [ebx+eax+65]
  shl ebx, 4
  add ebx, NTCELL
  mov eax, [D_NFR]
  cmp byte [NTNAT+edi], 0
  je nc_look
  mov [ebx], eax
  jmp nc_up
nc_look:
  lea ecx, [eax+edi]
  test ecx, 7
  jnz nc_held
  ; one of a group: is there a torch in the cells around, by number, or another's?
  xor ebp, ebp
nc_cell:
  mov ecx, [nc_off+ebp*4]
  mov edx, [D_NFR]
  sub edx, [ebx+ecx]
  cmp edx, 2
  jbe nc_none
  mov edx, [D_NFR]
  sub edx, [ebx+ecx+8]
  cmp edx, 2
  ja nc_cn
  mov edx, [ebx+ecx+4]
  cmp edx, edi
  je nc_cn
  cmp byte [NTHOLD+edi], 0
  je nc_none
  cmp edx, edi
  jb nc_none
nc_cn:
  inc ebp
  cmp ebp, 9
  jb nc_cell
  mov byte [NTHOLD+edi], 1
  jmp nc_held
nc_none:
  mov byte [NTHOLD+edi], 0
nc_held:
  cmp byte [NTHOLD+edi], 0
  je nc_down
  mov eax, [D_NFR]
  mov [ebx+8], eax
  mov [ebx+4], edi
nc_up:
  movzx eax, byte [NTLEV+edi]
  add eax, 10
  cmp eax, 255
  jbe nc_lev
  mov eax, 255
  jmp nc_lev
nc_down:
  movzx eax, byte [NTLEV+edi]
  sub eax, 10
  jns nc_lev
  xor eax, eax
nc_lev:
  mov [NTLEV+edi], al
  test eax, eax
  jz nc_no
  mov ebx, [D_NSU]
  imul ebx, eax
  shr ebx, 8
  mov ecx, [D_NRU]
  jmp nc_full
nc_eng:
  ; someone of its crew in it
  mov eax, [esi+0x314]
  or eax, [esi+0x318]
  or ax, [esi+0x3B4]
  or ax, [esi+0x3B6]
  jz nc_no
  mov ecx, [D_NRE]
  mov ebx, [D_NSE]
  jmp nc_full
nc_end:
  ; fading from sight (0x6E: a corpse, or someone going into a building) or a fallen one burning down:
  ; its light only goes out, it never comes up again
  cmp eax, 1
  sbb ecx, ecx
  and ecx, 7
  add ecx, 3
  movzx eax, byte [NTLEV+edi]
  sub eax, ecx
  jns @f
  xor eax, eax
@@:
  mov [NTLEV+edi], al
  test eax, eax
  jz nc_no
  mov ecx, [D_NRU]
  mov ebx, [D_NSU]
  cmp edx, 2
  jne @f
  mov ecx, [D_NRS]
  mov ebx, [D_NSS2]
@@:
  cmp edx, 5
  jne @f
  mov ecx, [D_NRX]
  mov ebx, [D_NSXS]
@@:
  imul ebx, eax
  shr ebx, 8
  jmp nc_full
nc_burn:
  mov ecx, [D_NRX]
  mov ebx, [D_NSXS]
  jmp nc_always
nc_slave:
  mov ecx, [D_NRS]
  mov ebx, [D_NSS2]
nc_always:
  mov byte [NTLEV+edi], 255
nc_full:
  mov [D_NRT], ecx
  mov [D_NUS], ebx
  clc
  ret
nc_no:
  stc
  ret
align 4
nc_off dd 0, 16, -16, 1024, -1024, 1040, -1040, 1008, -1008

]]

-- T.night's entities: fires, braziers and burning arrows (then the picture is lit)
T.nightEnts = [[
  mov ecx, [ENTS+4]
  cmp ecx, ENT_MAX
  jbe @f
  mov ecx, ENT_MAX
@@:
  mov [D_NN], ecx
  mov dword [D_NI], 1
  mov esi, ENTS+0x14+0xE8
ne_ent:
  mov eax, [D_NI]
  cmp eax, [D_NN]
  jae ne_done
  cmp word [esi+0x28], 0
  je ne_next
  mov eax, [esi+0x4C]
  cmp eax, NTILES
  jae ne_next
  movzx ecx, word [esi+0x2A]
  cmp ecx, 9
  je ne_fire
  cmp ecx, 14
  je ne_brazier
  cmp ecx, 1
  je ne_arrow
  cmp ecx, 24
  je ne_arrow
  ; a ballista's bolt burns with +0xD0 set, an arrow with +0xBC
  cmp ecx, 20
  jne ne_next
  cmp word [esi+0xD0], 0
  je ne_next
  jmp ne_abur
ne_arrow:
  cmp word [esi+0xBC], 0
  je ne_next
ne_abur:
  ; it burns: its flame keeps its colour where it flies, and it lights the ground below it the more,
  ; the lower it flies
  movzx edx, byte [HEIGHTS+eax]
  call ne_height
  mov [D_NUP], ebx
  add ebx, edx
  movsx eax, word [esi+0x38]
  movsx edx, word [esi+0x3A]
  call ne_place
  mov ecx, 16
  call NIGHT_MARK
  mov ebx, [D_NUP]
  imul ebx, [D_NKA]
  neg ebx
  add ebx, 256
  jle ne_next
  imul ebx, [D_NSA]
  shr ebx, 8
  mov [D_NTS], ebx
  mov eax, [esi+0x4C]
  movzx ebx, byte [HEIGHTS+eax]
  movsx eax, word [esi+0x38]
  movsx edx, word [esi+0x3A]
  call ne_place
  mov ecx, [D_NRG]
  mov ebx, [D_NTS]
  call ne_ground
  jmp ne_next
ne_fire:
  ; the flames of one building, or on open ground those within 4 tiles of its first, burn as one fire
  ; (FCL, 48 bytes each: its building, the sums and number of its flames' places, their span, the first's
  ; tile and place)
  movzx ecx, word [BIDMAP+eax*2]
  movsx ebx, word [esi+0x38]
  movsx edx, word [esi+0x3A]
  mov edi, FCL
  mov ebp, [D_NFC]
ne_fk:
  dec ebp
  js ne_fnew
  cmp [edi], ecx
  jne ne_fkn
  test ecx, ecx
  jnz ne_fjoin
  push eax
  mov eax, ebx
  sub eax, [edi+36]
  add eax, 32
  cmp eax, 64
  ja @f
  mov eax, edx
  sub eax, [edi+40]
  add eax, 32
  cmp eax, 64
@@:
  pop eax
  jbe ne_fjoin
ne_fkn:
  add edi, 48
  jmp ne_fk
ne_fnew:
  cmp dword [D_NFC], 48
  jae ne_next
  inc dword [D_NFC]
  mov [edi], ecx
  mov [edi+4], ebx
  mov [edi+8], edx
  mov dword [edi+12], 1
  mov [edi+16], ebx
  mov [edi+20], ebx
  mov [edi+24], edx
  mov [edi+28], edx
  mov [edi+32], eax
  mov [edi+36], ebx
  mov [edi+40], edx
  jmp ne_next
ne_fjoin:
  add [edi+4], ebx
  add [edi+8], edx
  inc dword [edi+12]
  cmp ebx, [edi+16]
  jge @f
  mov [edi+16], ebx
@@:
  cmp ebx, [edi+20]
  jle @f
  mov [edi+20], ebx
@@:
  cmp edx, [edi+24]
  jge @f
  mov [edi+24], edx
@@:
  cmp edx, [edi+28]
  jle @f
  mov [edi+28], edx
@@:
  jmp ne_next
; the fires, each with a light as large as what burns
ne_fires:
  mov dword [D_NFCW], 0
ne_fl:
  mov esi, [D_NFCW]
  cmp esi, [D_NFC]
  jae ne_fret
  imul esi, 48
  add esi, FCL
if NIGHT_MAPS > 0
  mov dword [M_KIND], 1
end if
  mov eax, [esi+4]
  cdq
  idiv dword [esi+12]
  mov [D_NMX], eax
  mov eax, [esi+8]
  cdq
  idiv dword [esi+12]
  mov [D_NMY], eax
  mov ecx, [esi+32]
  mov [D_NI], ecx
  movzx ebx, byte [LIVEH+ecx]
  mov [D_NHL], ebx
  movzx ebx, byte [HEIGHTS+ecx]
  mov edx, eax
  mov eax, [D_NMX]
  call ne_place
  mov [D_NGX], eax
  mov [D_NGY], edx
  ; its strength by its flames: 0.7 for one, full from six
  mov eax, [esi+12]
  cmp eax, 6
  jbe @f
  mov eax, 6
@@:
  imul eax, 15
  add eax, 166
  imul eax, [D_NSF]
  shr eax, 8
  mov ebx, eax
  call NIGHT_FLICK
  ; its radius: 5/8 of a fire's, 2 world px more a micro unit of its span and 6 a flame, at most 3/2
  mov ecx, [esi+20]
  sub ecx, [esi+16]
  mov edx, [esi+28]
  sub edx, [esi+24]
  cmp ecx, edx
  jge @f
  mov ecx, edx
@@:
  add ecx, ecx
  mov edx, [esi+12]
  imul edx, 6
  add ecx, edx
  mov eax, [D_NRF]
  mov edx, eax
  shr edx, 1
  add edx, eax
  imul eax, 5
  shr eax, 3
  add ecx, eax
  cmp ecx, edx
  jbe @f
  mov ecx, edx
@@:
  mov eax, [D_NGX]
  mov edx, [D_NGY]
  push esi
  call NIGHT_PUT
  pop esi
  inc dword [D_NFCW]
  jmp ne_fl
ne_fret:
if NIGHT_MAPS > 0
  mov dword [M_KIND], 0
end if
  ret
; the fires of the camp grounds before the keeps (buildings of type 55), while their flames show (the
; pictures 12..29 of anim_buildings2 over them, 30: only the pit)
ne_camps:
if NIGHT_MAPS > 0
  mov dword [M_KIND], 1
end if
  mov dword [D_NI], 1
  mov esi, BUILDINGS+0x32C
nk_b:
  cmp word [esi+0xD2], 55
  jne nk_next
  cmp word [esi+0xD0], 0
  je nk_next
  cmp word [esi+0x26], 0
  je nk_next
  mov eax, [esi+0x1C]
  sub eax, 12
  cmp eax, 17
  ja nk_next
  movzx eax, word [esi+0xEE]
  movzx edx, word [esi+0xF0]
  mov ecx, [esi+0xF8]
  cmp eax, 0x400
  jae nk_next
  cmp edx, 0x400
  jae nk_next
  cmp ecx, 16
  ja nk_next
  shl ecx, 2
  lea eax, [ecx+eax*8]
  lea edx, [ecx+edx*8]
  movsx ebx, word [esi+0xEC]
  test ebx, ebx
  jns @f
  xor ebx, ebx
@@:
  cmp ebx, 255
  jbe @f
  mov ebx, 255
@@:
  mov [D_NMX], eax
  mov [D_NMY], edx
  mov [D_NHL], ebx
  call ne_place
  mov [D_NGX], eax
  mov [D_NGY], edx
  push dword [D_NLF]
  pop dword [D_NLZ]
  mov ecx, 24
  call NIGHT_MARK
  mov ebx, [D_NSF]
  call NIGHT_FLICK
  mov eax, [D_NGX]
  mov edx, [D_NGY]
  mov ecx, [D_NRF]
  lea ecx, [ecx*3]
  shr ecx, 2
  push esi
  call NIGHT_PUT
  pop esi
nk_next:
  add esi, 0x32C
  inc dword [D_NI]
  cmp dword [D_NI], 2000
  jb nk_b
if NIGHT_MAPS > 0
  mov dword [M_KIND], 0
end if
  ret
ne_brazier:
  movzx edx, byte [LIVEH+eax]
  mov [D_NHL], edx
  movzx edx, byte [HEIGHTS+eax]
  push edx
  mov ebx, edx
  movsx eax, word [esi+0x38]
  movsx edx, word [esi+0x3A]
  mov [D_NMX], eax
  mov [D_NMY], edx
  call ne_place
  mov [D_NGX], eax
  mov [D_NGY], edx
  pop edx
  call ne_height
  add ebx, edx
  cmp ebx, 767
  jbe @f
  mov ebx, 767
@@:
  ; (up on a tower: higher than its tile)
  cmp ebx, [D_NHL]
  jbe @f
  mov [D_NHL], ebx
@@:
  movsx eax, word [esi+0x38]
  movsx edx, word [esi+0x3A]
  call ne_place
  ; its light's height over its ground (screen px): up on a wall, it lights the wall's top
  push eax
  mov eax, [D_NGY]
  sub eax, edx
  jns @f
  xor eax, eax
@@:
  add eax, [D_NLF]
  mov [D_NLZ], eax
  pop eax
  mov ebx, [D_NSB]
  call NIGHT_FLICK
  mov ecx, [D_NRB]
  call NIGHT_PUT
ne_next:
  add esi, 0xE8
  inc dword [D_NI]
  jmp ne_ent
ne_done:
  call ne_fires
  call ne_camps
if NIGHT_MAPS > 0
  call NIGHT_DLIT
end if
  call NIGHT_SLOTS
  call NIGHT_FLY
  jmp NIGHT_APPLY

; ebx = the entity's height over the ground edx (0..767)
ne_height:
  movsx ebx, word [esi+0x3C]
  test ebx, ebx
  jns @f
  xor ebx, ebx
@@:
  cmp ebx, 767
  jbe @f
  mov ebx, 767
@@:
  sub ebx, edx
  jns @f
  xor ebx, ebx
@@:
  ret

; micro eax, edx at height ebx -> the screen place
ne_place:
  mov [D_NHLA], ebx
  call NIGHT_WORLD
  call NIGHT_SCREEN
  ret

; the ground map only: screen place eax, edx, radius ecx, strength ebx
ne_ground:
  mov dword [D_NMAP], LMAP
  mov dword [D_NCUT], 0
  mov dword [D_NLOS], 0
  mov dword [D_NHO], HMAP+NMSZ*2-LMAP
  push eax
  push edx
  mov eax, [D_NHLA]
  mov eax, [LIFTX+eax*4]
  imul dword [D_ZE]
  shrd eax, edx, 16
  mov [D_NLZ], eax
  pop edx
  pop eax
  call NIGHT_SPLAT
  push dword [D_NLF]
  pop dword [D_NLZ]
  ret
]]

-- T.nightApply's sums: +0 makes the table of dark pixels anew when it has to, +5 lights eight pixels,
-- +10 the same where flames may be, +15 gathers eight pixels' tags, +20 the ground's light across them
T.nightMath = [[
  jmp near nt_lut
  jmp near nt_math
  jmp near nt_fire
  jmp near nt_gath
  jmp near nt_across
; the tags and lights (OBJ, MLIT) of the map picture's pixels under the eight at eax, in its row edx
; -> xmm0, xmm2 (eight bytes each)
nt_gath:
  mov ebp, [XMAP+eax*4]
  prefetcht0 [edx+ebp+MLIT-OBJ+SURF_W]
  push ebx
  push ecx
  lea ebp, [XMAP+eax*4]
  mov eax, [ebp+0]
  mov ecx, [ebp+4]
  movzx ebx, byte [edx+eax]
  mov bh, [edx+ecx]
  pinsrw xmm0, ebx, 0
  movzx ebx, byte [edx+eax+MLIT-OBJ]
  mov bh, [edx+ecx+MLIT-OBJ]
  pinsrw xmm2, ebx, 0
  mov eax, [ebp+8]
  mov ecx, [ebp+12]
  movzx ebx, byte [edx+eax]
  mov bh, [edx+ecx]
  pinsrw xmm0, ebx, 1
  movzx ebx, byte [edx+eax+MLIT-OBJ]
  mov bh, [edx+ecx+MLIT-OBJ]
  pinsrw xmm2, ebx, 1
  mov eax, [ebp+16]
  mov ecx, [ebp+20]
  movzx ebx, byte [edx+eax]
  mov bh, [edx+ecx]
  pinsrw xmm0, ebx, 2
  movzx ebx, byte [edx+eax+MLIT-OBJ]
  mov bh, [edx+ecx+MLIT-OBJ]
  pinsrw xmm2, ebx, 2
  mov eax, [ebp+24]
  mov ecx, [ebp+28]
  movzx ebx, byte [edx+eax]
  mov bh, [edx+ecx]
  pinsrw xmm0, ebx, 3
  movzx ebx, byte [edx+eax+MLIT-OBJ]
  mov bh, [edx+ecx+MLIT-OBJ]
  pinsrw xmm2, ebx, 3
  pop ecx
  pop ebx
  movq xmm0, xmm0
  ret
; the eight pixels at edi by the light xmm1, where xmm6 lets flames be: bright fire colours (red > 27,
; red > 3 x blue, green >= red / 2) keep their colour
nt_fire:
  movdqu [D_NWB], xmm6
  mov edx, [D_NLUMP]
  movdqu xmm0, [edi]
  movdqa xmm3, xmm0
  pand xmm3, [ebx+16]
  movdqa xmm4, xmm0
  psrlw xmm4, 5
  pand xmm4, [ebx+32]
  movdqa xmm5, xmm0
  psrlw xmm5, [ebx+128]
  pand xmm5, [ebx+48]
  pmullw xmm3, [NK+224]
  movdqa xmm2, xmm5
  pcmpgtw xmm2, xmm3
  movdqa xmm6, xmm5
  pcmpgtw xmm6, [NK+240]
  pand xmm2, xmm6
  psrlw xmm4, [edx]
  psllw xmm4, 1
  paddw xmm4, [NK+144]
  pcmpgtw xmm4, xmm5
  pand xmm2, xmm4
  movdqu xmm6, [D_NWB]
  pand xmm2, xmm6
  movdqu [D_NEM], xmm2
  call nt_math
  movdqu xmm2, [D_NEM]
  movdqu xmm0, [edi]
  pand xmm0, xmm2
  pandn xmm2, xmm3
  por xmm2, xmm0
  movdqu [edi], xmm2
  ret
; the ground's light across the eight pixels, from this cell (esi) to the next -> xmm1
nt_across:
  movzx eax, word [esi]
  movzx edx, word [esi+2]
  sub edx, eax
  movd xmm1, eax
  pshuflw xmm1, xmm1, 0
  punpcklqdq xmm1, xmm1
  movd xmm3, edx
  pshuflw xmm3, xmm3, 0
  punpcklqdq xmm3, xmm3
  pmullw xmm3, [NK]
  psraw xmm3, 3
  paddw xmm1, xmm3
  ret
; the eight pixels xmm0 by the light xmm1 -> xmm3: greyed toward their luminance the darker they lie,
; then dark + (light - dark) x the light share per channel. Rounded down at full night, to the nearest
; as it falls and lifts (+448), so the picture eases in instead of losing a shade at once
nt_math:
  mov edx, [D_NLUMP]
  movdqa xmm3, xmm0
  pand xmm3, [ebx+16]
  movdqa xmm4, xmm0
  psrlw xmm4, 5
  pand xmm4, [ebx+32]
  movdqa xmm5, xmm0
  psrlw xmm5, [ebx+128]
  pand xmm5, [ebx+48]
  ; luminance (5 bits): (5 r + 8 g + 3 b) / 16
  movdqa xmm6, xmm4
  psrlw xmm6, [edx]
  movdqa xmm7, xmm5
  pmullw xmm7, [NK+208]
  psllw xmm6, 3
  paddw xmm7, xmm6
  movdqa xmm6, xmm3
  pmullw xmm6, [NK+224]
  paddw xmm7, xmm6
  psrlw xmm7, 4
  ; grey share: (128 - light) x the greying / 128
  movdqa xmm6, [NK+128]
  psubw xmm6, xmm1
  pmullw xmm6, [NK+256]
  psrlw xmm6, 7
  movdqa xmm2, xmm7
  psubw xmm2, xmm3
  pmullw xmm2, xmm6
  paddw xmm2, [NK+448]
  psraw xmm2, 8
  paddw xmm3, xmm2
  movdqa xmm2, xmm7
  psubw xmm2, xmm5
  pmullw xmm2, xmm6
  paddw xmm2, [NK+448]
  psraw xmm2, 8
  paddw xmm5, xmm2
  movdqa xmm2, xmm7
  psllw xmm2, [edx]
  psubw xmm2, xmm4
  pmullw xmm2, xmm6
  paddw xmm2, [NK+448]
  psraw xmm2, 8
  paddw xmm4, xmm2
  ; what is bluer or greener than red (water) throws a warm light back warm: some of it into the red
  movdqa xmm2, xmm4
  psrlw xmm2, [edx]
  pmaxsw xmm2, xmm3
  psubusw xmm2, xmm5
  pmullw xmm2, xmm1
  psrlw xmm2, 5
  pmullw xmm2, [NK+528]
  psrlw xmm2, 8
  paddw xmm5, xmm2
  ; blue x (dark + (light - dark) x light share)
  movdqa xmm2, [NK+16]
  pmullw xmm2, xmm1
  psraw xmm2, 7
  paddw xmm2, [NK+64]
  pmullw xmm3, xmm2
  paddw xmm3, [NK+448]
  psrlw xmm3, 8
  pminsw xmm3, [ebx+16]
  ; green
  movdqa xmm2, [NK+32]
  pmullw xmm2, xmm1
  psraw xmm2, 7
  paddw xmm2, [NK+80]
  pmullw xmm4, xmm2
  paddw xmm4, [NK+448]
  psrlw xmm4, 8
  pminsw xmm4, [ebx+32]
  psllw xmm4, 5
  por xmm3, xmm4
  ; red
  movdqa xmm2, [NK+48]
  pmullw xmm2, xmm1
  psraw xmm2, 7
  paddw xmm2, [NK+96]
  pmullw xmm5, xmm2
  paddw xmm5, [NK+448]
  psrlw xmm5, 8
  pminsw xmm5, [ebx+48]
  psllw xmm5, [ebx+128]
  por xmm3, xmm5
  movdqa xmm2, xmm0
  pand xmm2, [ebx+112]
  por xmm3, xmm2
  ret

; the table of what every colour becomes without any light (NLUT), new when the night's colours or the
; screen's mode have changed (ebx: its constants)
nt_lut:
  push ebp
  mov eax, [NK+64]
  mov ecx, [NK+80]
  mov edx, [NK+96]
  mov esi, [NK+256]
  mov edi, [NK+448]
  cmp eax, [D_NLKEY]
  jne nt_lnew
  cmp ecx, [D_NLKEY+4]
  jne nt_lnew
  cmp edx, [D_NLKEY+8]
  jne nt_lnew
  cmp esi, [D_NLKEY+12]
  jne nt_lnew
  cmp edi, [D_NLKEY+16]
  jne nt_lnew
  cmp ebx, [D_NLKEY+20]
  je nt_lok
nt_lnew:
  mov [D_NLKEY], eax
  mov [D_NLKEY+4], ecx
  mov [D_NLKEY+8], edx
  mov [D_NLKEY+12], esi
  mov [D_NLKEY+16], edi
  mov [D_NLKEY+20], ebx
  mov edi, NLUT
  xor ebp, ebp
@@:
  movd xmm0, ebp
  pshuflw xmm0, xmm0, 0
  punpcklqdq xmm0, xmm0
  paddw xmm0, [NK]
  pxor xmm1, xmm1
  call nt_math
  movdqu [edi], xmm3
  add edi, 16
  add ebp, 8
  cmp ebp, 0x10000
  jb @b
nt_lok:
  pop ebp
  ret
]]

-- of T.nightApply (a script of its own: the assembler's room): what walls, trees and rocks get. +0 counts
-- where the wall maps have any light, +5 lights a group's pixels of walls and trees
T.nightFace = [[
  jmp near nt_count
  jmp near nt_reach

; NCNT: for each cell of the wall maps, how many rows above it have light in any of them, there or in
; the next column (a row more than the maps have)
nt_count:
  cld
  mov dword [NV+384], 0
  xor ecx, ecx
@@:
  lea eax, [ecx*4-35]
  imul eax, [D_NINVS]
  sar eax, 16
  mov [NV+256+ecx*2], ax
  inc ecx
  cmp ecx, 64
  jb @b
  mov eax, [D_NHA]
  mov edi, NV+128
  call nv_put
  mov eax, [D_NHB]
  mov edi, NV+144
  call nv_put
  mov eax, [D_NHAK]
  mov edi, NV+160
  call nv_put
  mov eax, [D_NHAK]
  shr eax, 16
  mov edi, NV+176
  call nv_put
  mov eax, [D_NHBK]
  mov edi, NV+192
  call nv_put
  mov eax, [D_NHBK]
  shr eax, 16
  mov edi, NV+208
  call nv_put
  mov eax, [D_NNR]
  sub eax, 2
  mov edi, NV+224
  call nv_put
  cmp dword [D_NHA], 0x4000
  jae nc_big
  cmp dword [D_NHB], 0x4000
  jae nc_big
  cmp word [NK+304], 0x1000
  jae nc_big
  cmp word [NK+368], 0x1000
  jae nc_big
  cmp word [NK+320], 0x400
  jae nc_big
  cmp word [NK+384], 0x400
  jae nc_big
  mov dword [NV+384], 1
nc_big:
  mov edi, NCNT
  mov ecx, [D_NNB]
  shr ecx, 1
  xor eax, eax
  rep stosd
  mov esi, LMAPL
  mov edx, NCNT
  mov ecx, [D_NNR]
  imul ecx, [D_NNB]
  shr ecx, 3
  pxor xmm7, xmm7
nc_l:
  pxor xmm0, xmm0
  movdqu xmm1, [esi+NMSZ*0]
  por xmm0, xmm1
  movdqu xmm1, [esi+NMSZ*0+2]
  por xmm0, xmm1
  movdqu xmm1, [esi+NMSZ*1]
  por xmm0, xmm1
  movdqu xmm1, [esi+NMSZ*1+2]
  por xmm0, xmm1
  movdqu xmm1, [esi+NMSZ*2]
  por xmm0, xmm1
  movdqu xmm1, [esi+NMSZ*2+2]
  por xmm0, xmm1
  movdqu xmm1, [esi+NMSZ*3]
  por xmm0, xmm1
  movdqu xmm1, [esi+NMSZ*3+2]
  por xmm0, xmm1
  cmp dword [D_NHIT], 0
  je @f
  movdqu xmm1, [esi+NMSZ*4]
  por xmm0, xmm1
  movdqu xmm1, [esi+NMSZ*4+2]
  por xmm0, xmm1
  movdqu xmm1, [esi+NMSZ*5]
  por xmm0, xmm1
  movdqu xmm1, [esi+NMSZ*5+2]
  por xmm0, xmm1
  movdqu xmm1, [esi+NMSZ*6]
  por xmm0, xmm1
  movdqu xmm1, [esi+NMSZ*6+2]
  por xmm0, xmm1
  movdqu xmm1, [esi+NMSZ*7]
  por xmm0, xmm1
  movdqu xmm1, [esi+NMSZ*7+2]
  por xmm0, xmm1
@@:
  cmp dword [D_NHIT2], 0
  je @f
  movdqu xmm1, [esi+NMSZ*8]
  por xmm0, xmm1
  movdqu xmm1, [esi+NMSZ*8+2]
  por xmm0, xmm1
  movdqu xmm1, [esi+NMSZ*9]
  por xmm0, xmm1
  movdqu xmm1, [esi+NMSZ*9+2]
  por xmm0, xmm1
  movdqu xmm1, [esi+NMSZ*10]
  por xmm0, xmm1
  movdqu xmm1, [esi+NMSZ*10+2]
  por xmm0, xmm1
  movdqu xmm1, [esi+NMSZ*11]
  por xmm0, xmm1
  movdqu xmm1, [esi+NMSZ*11+2]
  por xmm0, xmm1
@@:
  pcmpeqw xmm0, xmm7
  paddw xmm0, [NK+144]
  movdqu xmm1, [edx]
  paddw xmm0, xmm1
  movdqu [edi], xmm0
  add esi, 16
  add edx, 16
  add edi, 16
  dec ecx
  jnz nc_l
  ret

; the group's pixels with a facing (D_NTMP: a wall's, a tree's), to D_NLWB, and done: when none of the
; rows they look their light up in has any, they are dark at once (only a tree's may still take the rim of
; the ground's light behind it); else all of one facing and row together (nv_lit). What does not fit in
; words stays for T.nightApply's pixel by pixel way, which gives the same. All registers but esp
nt_reach:
  mov eax, [D_NPX]
  add eax, 8
  cmp eax, [D_PW]
  ja nr_ret
  movq xmm0, [D_NTMP]
  movdqa xmm1, xmm0
  pand xmm1, [NK+544]
  pxor xmm2, xmm2
  pcmpeqb xmm2, xmm1
  movdqa xmm3, xmm1
  pcmpeqb xmm3, [NK+544]
  por xmm2, xmm3
  pcmpeqb xmm0, [NK+496]
  por xmm2, xmm0
  pmovmskb eax, xmm2
  cmp eax, 0xFFFF
  je nr_ret
  ; the lowest and the highest of them over their ground
  movdqa xmm3, xmm1
  por xmm3, xmm2
  movdqa xmm4, xmm2
  pandn xmm4, xmm1
  movdqa xmm5, xmm3
  psrlq xmm5, 32
  pminub xmm3, xmm5
  movdqa xmm5, xmm4
  psrlq xmm5, 32
  pmaxub xmm4, xmm5
  movdqa xmm5, xmm3
  psrlq xmm5, 16
  pminub xmm3, xmm5
  movdqa xmm5, xmm4
  psrlq xmm5, 16
  pmaxub xmm4, xmm5
  movdqa xmm5, xmm3
  psrlq xmm5, 8
  pminub xmm3, xmm5
  movdqa xmm5, xmm4
  psrlq xmm5, 8
  pmaxub xmm4, xmm5
  movd eax, xmm3
  call nr_row
  mov edi, eax
  movd eax, xmm4
  call nr_row
  mov edx, [D_NNB]
  mov cx, [NCNT+edi*2]
  lea eax, [eax+edx*2]
  cmp cx, [NCNT+eax*2]
  jne nv_lit
  ; the ground's light on them
  movdqa xmm0, xmm2
  punpcklbw xmm0, xmm0
  movdqu xmm5, [D_NLWB]
  pandn xmm0, xmm5
  pxor xmm3, xmm3
  pcmpeqb xmm0, xmm3
  pmovmskb eax, xmm0
  cmp eax, 0xFFFF
  je nr_done
  ; (facing 0 stays: the rim)
  movq xmm0, [D_NTMP]
  pand xmm0, [NK+560]
  pcmpeqb xmm0, xmm3
  por xmm2, xmm0
nr_done:
  movq xmm0, [D_NTMP]
  pand xmm0, xmm2
  movq [D_NTMP], xmm0
  punpcklbw xmm2, xmm2
  pand xmm2, xmm5
  movdqu [D_NLWB], xmm2
nr_ret:
  ret
; the row in the wall maps of a tag's height al, as nt_ok reckons it -> eax the cell there
nr_row:
  movzx eax, al
  lea eax, [eax*4-35]
  imul eax, [D_NINVS]
  sar eax, 16
  add eax, [D_NY]
  jns @f
  xor eax, eax
@@:
  sar eax, 3
  mov ecx, [D_NNR]
  sub ecx, 2
  cmp eax, ecx
  jle @f
  mov eax, ecx
@@:
  imul eax, [D_NNB]
  mov ecx, [D_NPX]
  shr ecx, 3
  add eax, ecx
  ret

; the low word of eax eight times -> [edi]
nv_put:
  movd xmm0, eax
  pshuflw xmm0, xmm0, 0
  punpcklqdq xmm0, xmm0
  movdqa [edi], xmm0
  ret

; NV: +0 how high each pixel is over its ground, +16 its share of the next row, +32 its row x 4 | facing,
; +48 its foot's height, +64 the light found so far, +80 the pixels without a facing, +96 those of the row
; and facing at hand, +112 their light
nv_lit:
  cmp dword [NV+384], 0
  je nr_ret
  mov [NV+396], esp
  movdqa xmm0, xmm2
  punpcklbw xmm0, xmm0
  movdqa [NV+80], xmm0
  pmovmskb eax, xmm2
  not eax
  and eax, 0xFF
  mov [NV+388], eax
  movq [NV+392+16], xmm1
  movzx eax, byte [NV+408+0]
  pinsrw xmm3, [NV+256+eax*2], 0
  movzx eax, byte [NV+408+1]
  pinsrw xmm3, [NV+256+eax*2], 1
  movzx eax, byte [NV+408+2]
  pinsrw xmm3, [NV+256+eax*2], 2
  movzx eax, byte [NV+408+3]
  pinsrw xmm3, [NV+256+eax*2], 3
  movzx eax, byte [NV+408+4]
  pinsrw xmm3, [NV+256+eax*2], 4
  movzx eax, byte [NV+408+5]
  pinsrw xmm3, [NV+256+eax*2], 5
  movzx eax, byte [NV+408+6]
  pinsrw xmm3, [NV+256+eax*2], 6
  movzx eax, byte [NV+408+7]
  pinsrw xmm3, [NV+256+eax*2], 7
  movdqa [NV], xmm3
  movd xmm4, [D_NY]
  pshuflw xmm4, xmm4, 0
  punpcklqdq xmm4, xmm4
  paddw xmm3, xmm4
  pxor xmm5, xmm5
  pmaxsw xmm3, xmm5
  movdqa xmm4, xmm3
  psrlw xmm3, 3
  pand xmm4, [NK+624]
  movdqa xmm6, xmm3
  pcmpgtw xmm6, [NV+224]
  pminsw xmm3, [NV+224]
  movdqa xmm7, xmm6
  pandn xmm7, xmm4
  pand xmm6, [NK+640]
  por xmm7, xmm6
  movdqa [NV+16], xmm7
  movq xmm0, [D_NTMP]
  punpcklbw xmm0, xmm5
  psrlw xmm0, 6
  psllw xmm3, 2
  por xmm3, xmm0
  movdqa [NV+32], xmm3
  movq xmm0, [D_NTM2]
  punpcklbw xmm0, xmm5
  psllw xmm0, 4
  pmulhuw xmm0, [NK+288]
  movdqa [NV+48], xmm0
  movdqa [NV+64], xmm5
  mov ebx, [D_NNB]
  add ebx, ebx
nv_next:
  bsf ecx, [NV+388]
  jz nv_end
  movzx edx, word [NV+32+ecx*2]
  movd xmm0, edx
  pshuflw xmm0, xmm0, 0
  punpcklqdq xmm0, xmm0
  pcmpeqw xmm0, [NV+32]
  movdqa xmm1, [NV+80]
  pandn xmm1, xmm0
  movdqa [NV+96], xmm1
  packsswb xmm1, xmm1
  pmovmskb ecx, xmm1
  not ecx
  and [NV+388], ecx
  mov ebp, edx
  shr ebp, 2
  imul ebp, [D_NNB]
  mov ecx, [D_NPX]
  shr ecx, 3
  add ebp, ecx
  add ebp, ebp
  and edx, 3
  mov [NV+404], edx
  mov esi, [nv_maps+edx*4]
  add esi, ebp
  mov [NV+400], esi
  lea edi, [ebp+HMAP+NMSZ]
  call nv_wl
  movdqa xmm1, xmm0
  pxor xmm2, xmm2
  pcmpeqb xmm1, xmm2
  pmovmskb eax, xmm1
  cmp eax, 0xFFFF
  movdqa [NV+112], xmm0
  je nv_lev
  ; less from lights on much lower or higher ground
  lea esi, [ebp+HMAP+NMSZ*2]
  call nv_bil
  movdqa xmm3, [NV+48]
  psubw xmm3, xmm0
  pxor xmm2, xmm2
  pcmpgtw xmm2, xmm3
  pxor xmm3, xmm2
  psubw xmm3, xmm2
  movdqa xmm4, [NK+368]
  pand xmm4, xmm2
  movdqa xmm5, xmm2
  pandn xmm5, [NK+304]
  por xmm4, xmm5
  psubw xmm3, xmm4
  pxor xmm4, xmm4
  pmaxsw xmm3, xmm4
  movdqa xmm4, [NK+384]
  pand xmm4, xmm2
  movdqa xmm5, xmm2
  pandn xmm5, [NK+320]
  por xmm4, xmm5
  pminsw xmm3, xmm4
  psllw xmm3, 6
  movdqa xmm4, [NK+400]
  pand xmm4, xmm2
  movdqa xmm5, xmm2
  pandn xmm5, [NK+336]
  por xmm4, xmm5
  pmulhuw xmm3, xmm4
  movdqa xmm1, [NK+576]
  psubw xmm1, xmm3
  pxor xmm4, xmm4
  pmaxsw xmm1, xmm4
  pmullw xmm1, [NV+112]
  psrlw xmm1, 8
  movdqa [NV+112], xmm1
nv_lev:
  ; the lights on other ground, seen from this one: where the map's ground is the pixel's
  cmp dword [D_NHIT2], 0
  je nv_hi
  lea esi, [ebp+HMAP+NMSZ*10]
  movzx eax, word [esi]
  test eax, eax
  jnz @f
  movzx eax, word [esi+2]
  test eax, eax
  jnz @f
  movzx eax, word [esi+ebx]
  test eax, eax
  jnz @f
  movzx eax, word [esi+ebx+2]
@@:
  dec eax
  js nv_hi
  cmp eax, 0x1000
  jae nv_bad
  movd xmm1, eax
  pshuflw xmm1, xmm1, 0
  punpcklqdq xmm1, xmm1
  psubw xmm1, [NV+48]
  paddw xmm1, [NK+592]
  movdqa xmm2, [NK+608]
  pcmpgtw xmm2, xmm1
  pcmpgtw xmm1, [NK+512]
  pand xmm1, xmm2
  movdqa [NV+240], xmm1
  pmovmskb eax, xmm1
  test eax, eax
  jz nv_hi
  mov esi, [NV+400]
  add esi, NMSZ*8
  lea edi, [ebp+HMAP+NMSZ*9]
  call nv_wl
  pand xmm0, [NV+240]
  pmaxsw xmm0, [NV+112]
  movdqa [NV+112], xmm0
nv_hi:
  ; and those standing up high
  cmp dword [D_NHIT], 0
  je nv_rim
  mov esi, [NV+400]
  add esi, NMSZ*4
  lea edi, [ebp+HMAP+NMSZ*5]
  call nv_wl
  pmaxsw xmm0, [NV+112]
  movdqa [NV+112], xmm0
nv_rim:
  ; a tree's top (nothing drawn 3 rows above it): the ground's light there, a rim
  cmp dword [NV+404], 0
  jne nv_has
  movdqu xmm1, [D_NLWB]
  pand xmm1, [NV+96]
  pxor xmm2, xmm2
  pcmpeqb xmm1, xmm2
  pmovmskb eax, xmm1
  cmp eax, 0xFFFF
  je nv_has
  mov esi, [D_NOBR]
  sub esi, 3*SURF_W
  cmp esi, OBJ
  jb nv_has
  xor ecx, ecx
nv_rl:
  cmp word [NV+96+ecx*2], 0
  je nv_rn
  mov eax, [D_NPX]
  add eax, ecx
  cmp dword [D_NSC], 0x10000
  je @f
  mov eax, [XMAP+eax*4]
@@:
  cmp byte [esi+eax], 0
  jne nv_rn
  movsx edx, word [NV+ecx*2]
  cmp edx, [D_NHA]
  jge nv_rn
  movzx edx, word [D_NLWB+ecx*2]
  imul edx, [D_NRIM]
  shr edx, 8
  movzx eax, word [NV+112+ecx*2]
  cmp edx, eax
  jbe nv_rn
  mov [NV+112+ecx*2], dx
nv_rn:
  inc ecx
  cmp ecx, 8
  jb nv_rl
nv_has:
  movdqa xmm0, [NV+112]
  pand xmm0, [NV+96]
  por xmm0, [NV+64]
  movdqa [NV+64], xmm0
  jmp nv_next
nv_end:
  movdqa xmm0, [NV+80]
  movdqu xmm1, [D_NLWB]
  pand xmm1, xmm0
  por xmm1, [NV+64]
  movdqu [D_NLWB], xmm1
  packsswb xmm0, xmm0
  movq xmm1, [D_NTMP]
  pand xmm1, xmm0
  movq [D_NTMP], xmm1
  ret
; too big for words: the group as it was, pixel by pixel
nv_bad:
  mov esp, [NV+396]
  ret
align 4
nv_maps dd LMAPL+NMSZ*2, LMAPL, LMAPL+NMSZ, LMAPL+NMSZ*3
; a wall map at esi and its lights' heights at edi (this cell; ebx a row of cells) for the eight pixels, as
; T.nightApply's nt_wl -> xmm0
nv_wl:
  mov eax, [esi]
  or eax, [esi+ebx]
  jz nv_none
  test eax, 0xFF00FF00
  jnz nv_bad
  call nv_bil
  movdqa xmm6, xmm0
  mov esi, edi
  call nv_bil
  movdqa xmm1, [NV]
  psubw xmm1, xmm0
  pxor xmm2, xmm2
  movdqa xmm3, xmm1
  pcmpgtw xmm3, xmm2
  pcmpgtw xmm2, xmm1
  pxor xmm1, xmm2
  psubw xmm1, xmm2
  movdqa xmm4, [NV+128]
  pand xmm4, xmm3
  movdqa xmm5, xmm3
  pandn xmm5, [NV+144]
  por xmm4, xmm5
  pcmpgtw xmm4, xmm1
  pand xmm6, xmm4
  movdqa xmm4, [NV+160]
  pand xmm4, xmm3
  movdqa xmm5, xmm3
  pandn xmm5, [NV+192]
  por xmm4, xmm5
  pmulhuw xmm4, xmm1
  movdqa xmm5, [NV+176]
  pand xmm5, xmm3
  pandn xmm3, [NV+208]
  por xmm5, xmm3
  pmullw xmm5, xmm1
  paddw xmm4, xmm5
  movdqa xmm0, [NK+576]
  psubw xmm0, xmm4
  pmullw xmm0, xmm6
  psrlw xmm0, 8
  ret
nv_none:
  pxor xmm0, xmm0
  ret
; the word map at esi blended across by the pixel and down by NV+16, as nt_bil -> xmm0
nv_bil:
  mov eax, [esi]
  or eax, [esi+ebx]
  test eax, 0xF000F000
  jnz nv_bad
  movd xmm0, [esi]
  movd xmm2, [esi+ebx]
  pshuflw xmm1, xmm0, 0x55
  punpcklqdq xmm1, xmm1
  pshuflw xmm0, xmm0, 0
  punpcklqdq xmm0, xmm0
  psubw xmm1, xmm0
  pmullw xmm1, [NK]
  psraw xmm1, 3
  paddw xmm0, xmm1
  pshuflw xmm3, xmm2, 0x55
  punpcklqdq xmm3, xmm3
  pshuflw xmm2, xmm2, 0
  punpcklqdq xmm2, xmm2
  psubw xmm3, xmm2
  pmullw xmm3, [NK]
  psraw xmm3, 3
  paddw xmm2, xmm3
  psubw xmm2, xmm0
  pmullw xmm2, [NV+16]
  psraw xmm2, 3
  paddw xmm0, xmm2
  ret
]]

-- T.night's last part: the picture darkened and lit, each pixel by the ground map, or by the object
-- map at its base when a building or tree drew it
T.nightApply = [[
nt_apply:
  cmp dword [D_PW], 8
  jb nt_ret
  ; the map picture's column under each screen column (when it is resampled)
  cmp dword [D_NSC], 0x10000
  je nt_x1
  cmp dword [D_NLW], 0
  je nt_x1
  mov ecx, [D_PW]
  add ecx, 8
  xor esi, esi
  mov edi, [D_NLW]
  dec edi
@@:
  mov eax, esi
  mul dword [D_NSC]
  shrd eax, edx, 16
  cmp eax, edi
  jbe nt_xok
  mov eax, edi
nt_xok:
  mov [XMAP+esi*4], eax
  inc esi
  cmp esi, ecx
  jb @b
nt_x1:
  mov ebx, NXK
  cmp dword [COLORMODE], 0x565
  je @f
  add ebx, 0x100
@@:
  call NIGHT_MATH
  call NIGHT_FACE
  mov dword [D_NY], 0
  mov eax, [D_BASE]
  mov [D_NP], eax
nt_row:
  mov eax, [D_NY]
  cmp eax, [D_PH]
  jae nt_ret
  ; this row's light: the cell rows above and below it, blended
  mov ecx, eax
  and ecx, 7
  shr eax, 3
  imul eax, [D_NNB]
  lea esi, [LMAP+eax*2]
  mov eax, [D_NNB]
  lea edx, [esi+eax*2]
  mov eax, 8
  sub eax, ecx
  movd xmm6, eax
  pshuflw xmm6, xmm6, 0
  punpcklqdq xmm6, xmm6
  movd xmm7, ecx
  pshuflw xmm7, xmm7, 0
  punpcklqdq xmm7, xmm7
  mov edi, LROW
  lea ecx, [esi+FMAP-LMAP-LROW]
  mov [D_NFMR], ecx
  mov ecx, [D_NNB]
  shr ecx, 3
@@:
  movdqu xmm0, [esi]
  movdqu xmm1, [edx]
  pmullw xmm0, xmm6
  pmullw xmm1, xmm7
  paddw xmm0, xmm1
  psrlw xmm0, 3
  movdqu [edi], xmm0
  add esi, 16
  add edx, 16
  add edi, 16
  dec ecx
  jnz @b
  ; the map picture's row under it: which pixels a building or tree drew
  mov dword [D_NOBR], 0
  mov dword [D_NPX], 0
  cmp dword [D_NLW], 0
  je @f
  mov eax, [D_NY]
  mul dword [D_NSC]
  shrd eax, edx, 16
  cmp eax, [D_NLH]
  jae @f
  imul eax, SURF_W
  add eax, OBJ
  mov [D_NOBR], eax
@@:
  ; the next row, the screen's and the map picture's under it, comes from memory meanwhile
  mov esi, [D_NP]
  add esi, PITCH
  mov ecx, [D_PW]
  shr ecx, 5
  inc ecx
@@:
  prefetcht0 [esi]
  add esi, 64
  dec ecx
  jnz @b
  cmp dword [D_NOBR], 0
  je nt_nopre
  mov eax, [D_NY]
  inc eax
  mul dword [D_NSC]
  shrd eax, edx, 16
  imul eax, SURF_W
  lea esi, [eax+OBJ]
  mov ecx, [D_NLW]
  shr ecx, 6
  inc ecx
@@:
  prefetcht0 [esi]
  add esi, 64
  dec ecx
  jnz @b
nt_nopre:
  ; its pixels, eight at a time: the light across them from this cell to the next
  mov edi, [D_NP]
  mov esi, LROW
  mov ecx, [D_PW]
  add ecx, 7
  shr ecx, 3
nt_group:
  mov edx, [D_NOBR]
  test edx, edx
  jz nt_plain
  mov eax, [D_NPX]
  cmp dword [D_NSC], 0x10000
  jne nt_gather
  mov ebp, [edx+eax]
  or ebp, [edx+eax+4]
  jz nt_plain
  movq xmm0, [edx+eax]
  movq xmm2, [edx+eax+MLIT-OBJ]
  jmp nt_objs
nt_gather:
  ; anything drawn there at all (the picture's pixels under these eight lie within 8, 16 or 32)?
  mov ebp, [XMAP+eax*4]
  add ebp, edx
  cmp dword [D_NSC], 0x10000
  jae @f
  movq xmm0, [ebp]
  jmp nt_gany
@@:
  cmp dword [D_NSC], 0x40000
  ja nt_gall
  movdqu xmm0, [ebp]
  cmp dword [D_NSC], 0x20000
  jbe nt_gany
  movdqu xmm2, [ebp+16]
  por xmm0, xmm2
nt_gany:
  pxor xmm2, xmm2
  pcmpeqb xmm0, xmm2
  pmovmskb ebp, xmm0
  cmp ebp, 0xFFFF
  je nt_plain
nt_gall:
  call NIGHT_MATH+15
  pxor xmm3, xmm3
  pcmpeqb xmm3, xmm0
  pmovmskb eax, xmm3
  cmp eax, 0xFFFF
  jne nt_objs
nt_plain:
  ; only ground: dark (the table), or the light across it from this cell to the next
  cmp dword [esi], 0
  je nt_dark
  call NIGHT_MATH+20
  movdqu xmm0, [edi]
  call NIGHT_MATH+5
  movdqu [edi], xmm3
  jmp nt_next
nt_objs:
  movq [D_NTMP], xmm0
  movq [D_NTM2], xmm2
  call NIGHT_MATH+20
  movdqu [D_NLWB], xmm1
  pushad
  ; where flames may be: on burning people and in fires (0xBF), and near flames (FMAP) in the air (0xC1)
  ; and on mapped buildings (0xFF)
  movq xmm0, [D_NTMP]
  movdqa xmm2, xmm0
  pcmpeqb xmm2, [NK+480]
  punpcklbw xmm2, xmm2
  movdqu [D_NFOK], xmm2
  movdqa xmm3, xmm0
  pcmpeqb xmm0, [NK+496]
  pcmpeqb xmm3, [NK+512]
  por xmm0, xmm3
  punpcklbw xmm0, xmm0
  por xmm0, xmm2
  movdqu [D_NFOK+16], xmm0
  ; the pixels of buildings with a height map have their own light (MLIT): all eight at once
  pmovmskb eax, xmm3
  test eax, eax
  jz nt_nomap
  mov edx, [D_NPX]
  add edx, 8
  cmp edx, [D_PW]
  ja nt_nomap
  movq xmm4, [D_NTM2]
  pxor xmm5, xmm5
  punpcklbw xmm4, xmm5
  movdqa xmm5, xmm3
  punpcklbw xmm5, xmm5
  pand xmm4, xmm5
  pandn xmm5, xmm1
  por xmm4, xmm5
  movdqu [D_NLWB], xmm4
  movq xmm4, [D_NTMP]
  pandn xmm3, xmm4
  movq [D_NTMP], xmm3
  cmp eax, 0xFF
  je nt_odone
nt_nomap:
  ; what lies flat up high (0xC0: a wall's walkway, a plateau; its height / 2 in MLIT): the ground
  ; map's light where it is drawn, from lights about as high, and the lights' standing up there
  movq xmm0, [D_NTMP]
  pcmpeqb xmm0, [NK+416]
  pmovmskb eax, xmm0
  test al, al
  jz nt_opix
  punpcklbw xmm0, xmm0
  movdqu [D_NWB], xmm0
  mov ebp, [D_NY]
  mov eax, ebp
  and ebp, 7
  shr eax, 3
  imul eax, [D_NNB]
  mov edx, [D_NPX]
  shr edx, 3
  add eax, edx
  add eax, eax
  mov [D_NTOP], eax
  movq xmm5, [D_NTM2]
  pxor xmm4, xmm4
  punpcklbw xmm5, xmm4
  psllw xmm5, 4
  pmulhuw xmm5, [NK+288]
  movdqu [D_NFH], xmm5
  pxor xmm3, xmm3
  movdqu [D_NEM], xmm3
  mov esi, LMAP
  mov edx, HMAP+NMSZ*2
  call nt_slope
  cmp dword [D_NHIT], 0
  je @f
  mov esi, TOPMAP
  mov edx, HMAP
  call nt_slope
@@:
  movdqu xmm3, [D_NEM]
nt_fput:
  movdqu xmm0, [D_NWB]
  movdqu xmm4, [D_NLWB]
  pand xmm3, xmm0
  pandn xmm0, xmm4
  por xmm3, xmm0
  movdqu [D_NLWB], xmm3
nt_opix:
  ; the other pixels a building, wall or tree drew: the wall map of their facing at their ground
  ; place (their height above it from the tag), by their height against the lights'
  mov eax, [D_NTMP]
  or eax, [D_NTMP+4]
  jz nt_odone
  call NIGHT_FACE+5
  mov eax, [D_NTMP]
  or eax, [D_NTMP+4]
  jz nt_odone
  xor ecx, ecx
nt_ok:
  movzx edx, byte [D_NTMP+ecx]
  test edx, edx
  jz nt_onext
  cmp edx, 0xC0
  je nt_onext
  mov eax, [D_NPX]
  add eax, ecx
  cmp eax, [D_PW]
  jae nt_onext
  ; a person, a flag, a brazier: the light of its place (SLT: T.nightSlots), less toward its feet
  lea ebx, [edx+1]
  test bl, 0x3F
  jnz nt_oair
  cmp edx, 0xFF
  je nt_oair
  shr edx, 6
  shl edx, 8
  movzx ebx, byte [D_NTM2+ecx]
  add edx, ebx
  mov edx, [SLT+edx*4]
  mov eax, edx
  sar eax, 16
  sub eax, [D_NY]
  jns @f
  xor eax, eax
@@:
  cmp eax, [D_NLF]
  jbe @f
  mov eax, [D_NLF]
@@:
  imul eax, [D_SLK]
  shr eax, 16
  add eax, 170
  movzx ebx, dx
  imul ebx, eax
  shr ebx, 8
  jmp nt_oput
nt_oair:
  ; in the air: its own light (none: the ground's)
  cmp edx, 0xC1
  jne @f
  mov edx, [D_NY]
  shr edx, 3
  imul edx, [D_NNB]
  shr eax, 3
  add edx, eax
  movzx ebx, word [FLYMAP+edx*2]
  dec ebx
  js nt_onext
  jmp nt_oput
@@:
  ; part of a building with a height map, but off its picture (a flag's tip): nothing behind it counts
  xor ebx, ebx
  test edx, 0x3F
  jz nt_oput
  ; a building with a height map: its pixel's own light
  cmp edx, 0xFF
  jne @f
  movzx ebx, byte [D_NTM2+ecx]
  jmp nt_oput
@@:
  mov ebx, edx
  shr ebx, 6
  mov [D_NWO], ebx
  mov esi, LMAPL+NMSZ*2
  cmp ebx, 1
  jne @f
  mov esi, LMAPL
@@:
  cmp ebx, 2
  jne @f
  mov esi, LMAPL+NMSZ
@@:
  cmp ebx, 3
  jne @f
  mov esi, LMAPL+NMSZ*3
@@:
  and edx, 63
  shl edx, 2
  sub edx, 35
  imul edx, [D_NINVS]
  sar edx, 16
  mov [D_NZ], edx
  add edx, [D_NY]
  jns @f
  xor edx, edx
@@:
  mov ebp, edx
  and ebp, 7
  sar edx, 3
  mov ebx, [D_NNR]
  sub ebx, 2
  cmp edx, ebx
  jle @f
  mov edx, ebx
  mov ebp, 8
@@:
  imul edx, [D_NNB]
  mov ebx, eax
  shr ebx, 3
  add edx, ebx
  mov edi, eax
  and edi, 7
  add edx, edx
  add esi, edx
  add edx, HMAP+NMSZ
  push edx
  push esi
  call nt_wl
  mov ebx, eax
  pop esi
  pop edx
  test ebx, ebx
  jz nt_ohig
  ; none from lights on much lower ground (its foot's height in MLIT), or much higher
  push esi
  lea esi, [edx+NMSZ]
  call nt_bil
  pop esi
  push edx
  movzx edx, byte [D_NTM2+ecx]
  shl edx, 4
  push eax
  movzx eax, word [NK+288]
  imul edx, eax
  pop eax
  shr edx, 16
  sub edx, eax
  push esi
  mov esi, NK+304
  jns @f
  neg edx
  mov esi, NK+368
@@:
  movzx eax, word [esi]
  sub edx, eax
  jle nt_osame
  movzx eax, word [esi+16]
  cmp edx, eax
  jbe @f
  mov edx, eax
@@:
  movzx eax, word [esi+32]
  imul edx, eax
  shr edx, 10
  mov eax, 256
  sub eax, edx
  jns @f
  xor eax, eax
@@:
  imul ebx, eax
  shr ebx, 8
nt_osame:
  pop esi
  pop edx
nt_ohig:
  ; the lights on other ground, seen from this one: where the map's ground is this pixel's
  cmp dword [D_NHIT2], 0
  je nt_olev
  push esi
  push edx
  lea esi, [edx+NMSZ*9]
  mov eax, [D_NNB]
  movzx edx, word [esi]
  test edx, edx
  jnz @f
  movzx edx, word [esi+2]
  test edx, edx
  jnz @f
  movzx edx, word [esi+eax*2]
  test edx, edx
  jnz @f
  movzx edx, word [esi+eax*2+2]
@@:
  dec edx
  js nt_olno
  movzx esi, byte [D_NTM2+ecx]
  shl esi, 4
  movzx eax, word [NK+288]
  imul esi, eax
  shr esi, 16
  sub edx, esi
  add edx, 12
  cmp edx, 24
  ja nt_olno
  mov edx, [esp]
  mov esi, [esp+4]
  add esi, NMSZ*8
  add edx, NMSZ*8
  push ebx
  call nt_wl
  pop ebx
  cmp eax, ebx
  jbe nt_olno
  mov ebx, eax
nt_olno:
  pop edx
  pop esi
nt_olev:
  ; and the lights standing up high
  cmp dword [D_NHIT], 0
  je nt_ohi
  add esi, NMSZ*4
  add edx, NMSZ*4
  push ebx
  call nt_wl
  pop ebx
  cmp eax, ebx
  jbe nt_ohi
  mov ebx, eax
nt_ohi:
  ; a tree's top (nothing drawn 3 rows above it) also takes the ground light there, a rim
  cmp dword [D_NWO], 0
  jne nt_oput
  mov eax, [D_NPX]
  add eax, ecx
  cmp dword [D_NSC], 0x10000
  je @f
  mov eax, [XMAP+eax*4]
@@:
  mov esi, [D_NOBR]
  sub esi, 3*SURF_W
  cmp esi, OBJ
  jb nt_oput
  cmp byte [esi+eax], 0
  jne nt_oput
  mov edx, [D_NZ]
  cmp edx, [D_NHA]
  jge nt_oput
  movzx edx, word [D_NLWB+ecx*2]
  imul edx, [D_NRIM]
  shr edx, 8
  cmp edx, ebx
  jbe nt_oput
  mov ebx, edx
nt_oput:
  mov [D_NLWB+ecx*2], bx
nt_onext:
  inc ecx
  cmp ecx, 8
  jb nt_ok
nt_odone:
  popad
  movdqu xmm1, [D_NLWB]
nt_lit:
  ; flames there?
  mov eax, [D_NFMR]
  movzx eax, word [eax+esi]
  neg eax
  sbb eax, eax
  and eax, 16
  movdqu xmm6, [D_NFOK+eax]
  pmovmskb eax, xmm6
  test eax, eax
  jz @f
  call NIGHT_MATH+10
  jmp nt_next
@@:
  pxor xmm2, xmm2
  pcmpeqb xmm2, xmm1
  pmovmskb eax, xmm2
  cmp eax, 0xFFFF
  je nt_dark
  movdqu xmm0, [edi]
  call NIGHT_MATH+5
  movdqu [edi], xmm3
  jmp nt_next
nt_dark:
  ; without any light: what each colour becomes, from the table
  mov eax, [edi+0]
  movzx edx, ax
  shr eax, 16
  movzx edx, word [NLUT+edx*2]
  movzx eax, word [NLUT+eax*2]
  shl eax, 16
  or eax, edx
  mov [edi+0], eax
  mov eax, [edi+4]
  movzx edx, ax
  shr eax, 16
  movzx edx, word [NLUT+edx*2]
  movzx eax, word [NLUT+eax*2]
  shl eax, 16
  or eax, edx
  mov [edi+4], eax
  mov eax, [edi+8]
  movzx edx, ax
  shr eax, 16
  movzx edx, word [NLUT+edx*2]
  movzx eax, word [NLUT+eax*2]
  shl eax, 16
  or eax, edx
  mov [edi+8], eax
  mov eax, [edi+12]
  movzx edx, ax
  shr eax, 16
  movzx edx, word [NLUT+edx*2]
  movzx eax, word [NLUT+eax*2]
  shl eax, 16
  or eax, edx
  mov [edi+12], eax
nt_next:
  add edi, 16
  add esi, 2
  add dword [D_NPX], 8
  dec ecx
  jnz nt_group
  mov eax, [D_NP]
  add eax, PITCH
  mov [D_NP], eax
  inc dword [D_NY]
  jmp nt_row
nt_ret:
if NIGHT_MAPS > 0
  call NIGHT_GLOW
end if
  ret


; the word map at esi (a cell), blended toward the next cell across by edi / 8 and the next row by
; ebp / 8 -> eax
nt_bil:
  push ebx
  push edx
  movzx eax, word [esi]
  movzx edx, word [esi+2]
  sub edx, eax
  imul edx, edi
  sar edx, 3
  add eax, edx
  mov ebx, [D_NNB]
  lea esi, [esi+ebx*2]
  movzx ebx, word [esi]
  movzx edx, word [esi+2]
  sub edx, ebx
  imul edx, edi
  sar edx, 3
  add ebx, edx
  sub ebx, eax
  imul ebx, ebp
  sar ebx, 3
  add eax, ebx
  pop edx
  pop ebx
  ret
; a wall map at esi (a cell) and its lights' heights at edx, blended as nt_bil: the light for a pixel
; [D_NZ] up -> eax: none 110 world px above the lights, fading to none 120 below them
nt_wl:
  mov ebx, [D_NNB]
  mov eax, [esi]
  or eax, [esi+ebx*2]
  jz nw_ret
  call nt_bil
  mov ebx, eax
  mov esi, edx
  call nt_bil
  mov edx, [D_NZ]
  sub edx, eax
  jle nw_bel
  cmp edx, [D_NHA]
  jge nw_none
  imul edx, [D_NHAK]
  jmp nw_fade
nw_bel:
  neg edx
  cmp edx, [D_NHB]
  jge nw_none
  imul edx, [D_NHBK]
nw_fade:
  shr edx, 16
  mov eax, 256
  sub eax, edx
  imul eax, ebx
  shr eax, 8
nw_ret:
  ret
nw_none:
  xor eax, eax
  ret

; a word map at esi (this group's cell), row share ebp / 8: eight pixels across to the next -> xmm3
nt_lanes:
  push esi
  xor edi, edi
  call nt_bil
  pop esi
  push eax
  mov edi, 8
  call nt_bil
  pop edx
  sub eax, edx
  movd xmm3, eax
  pshuflw xmm3, xmm3, 0
  punpcklqdq xmm3, xmm3
  movd xmm4, edx
  pshuflw xmm4, xmm4, 0
  punpcklqdq xmm4, xmm4
  pmullw xmm3, [NK]
  psraw xmm3, 3
  paddw xmm3, xmm4
  ret

; the light map esi (its lights' heights at edx) on the eight pixels lying flat at the heights D_NFH
; (D_NWB: which): each takes the light where its place would be drawn at the lights' height, so a slope
; is lit across its steps; full about as high, none far above or below them -> the brighter in D_NEM
nt_slope:
  mov [D_NFL], esi
  mov esi, [D_NTOP]
  add esi, edx
  mov ecx, [D_NNB]
  mov eax, [esi]
  or eax, [esi+ecx*2]
  jz nf_out
  movzx eax, word [esi]
  movzx edx, word [esi+2]
  movzx ebx, word [esi+ecx*2]
  movzx ecx, word [esi+ecx*2+2]
  ; (all four cells have one: blended, else the highest)
  test eax, eax
  jz nf_max
  test edx, edx
  jz nf_max
  test ebx, ebx
  jz nf_max
  test ecx, ecx
  jz nf_max
  mov edi, 4
  mov ebp, [D_NY]
  and ebp, 7
  call nt_bil
  jmp nf_h
nf_max:
  cmp eax, edx
  jae @f
  mov eax, edx
@@:
  cmp eax, ebx
  jae @f
  mov eax, ebx
@@:
  cmp eax, ecx
  jae nf_h
  mov eax, ecx
nf_h:
  mov [D_NFB], eax
  movdqu xmm0, [D_NWB]
  pmovmskb eax, xmm0
  mov [D_NFM], eax
nf_one:
  bsf ecx, [D_NFM]
  jz nf_out
  and ecx, 14
  movzx eax, word [D_NFH+ecx]
  movd xmm2, eax
  pshuflw xmm2, xmm2, 0
  punpcklqdq xmm2, xmm2
  movdqu xmm3, [D_NFH]
  pcmpeqw xmm2, xmm3
  movdqu xmm3, [D_NWB]
  pand xmm2, xmm3
  movdqu [D_NFQ], xmm2
  pmovmskb ecx, xmm2
  not ecx
  and [D_NFM], ecx
  sub eax, [D_NFB]
  mov ebx, eax
  mov ecx, NK+304
  jns @f
  neg ebx
  mov ecx, NK+368
@@:
  movzx edx, word [ecx]
  sub ebx, edx
  jns @f
  xor ebx, ebx
@@:
  movzx edx, word [ecx+16]
  cmp ebx, edx
  jae nf_one
  movzx edx, word [ecx+32]
  imul ebx, edx
  shr ebx, 10
  mov ecx, 256
  sub ecx, ebx
  add eax, [D_NY]
  jns @f
  xor eax, eax
@@:
  mov edx, [D_NNR]
  lea edx, [edx*8-9]
  cmp eax, edx
  jle @f
  mov eax, edx
@@:
  mov ebp, eax
  and ebp, 7
  shr eax, 3
  imul eax, [D_NNB]
  mov edx, [D_NPX]
  shr edx, 3
  add eax, edx
  mov esi, [D_NFL]
  lea esi, [esi+eax*2]
  mov ebx, [D_NNB]
  mov edx, [esi]
  or edx, [esi+ebx*2]
  jz nf_one
  call nt_lanes
  movd xmm4, ecx
  pshuflw xmm4, xmm4, 0
  punpcklqdq xmm4, xmm4
  pmullw xmm3, xmm4
  psrlw xmm3, 8
  movdqu xmm4, [D_NFQ]
  pand xmm3, xmm4
  movdqu xmm4, [D_NEM]
  pmaxsw xmm3, xmm4
  movdqu [D_NEM], xmm3
  jmp nf_one
nf_out:
  ret
]]

T.nightSplat = [[
; a light at screen place eax, edx (px from the map area's top-left), radius ecx (world px),
; strength ebx (0..256) into the light map [D_NMAP]: a flat oval, as the ground lies (a row counts
; twice as far as a column). [D_NLOS]
; set: not past where the light's rays stopped; lights add up less and less (BLEND: 129 x 129); [D_NCUT] set: the four wall maps (LMAPL left
; facing, + NMSZ right facing, + 2 NMSZ round, + 3 NMSZ facing the view), each by how it faces the
; light
nt_splat:
  pushad
  mov [D_NSTR], ebx
  mov [D_NSX], eax
  mov [D_NSY], edx
  mov eax, ecx
  imul dword [D_ZE]
  shrd eax, edx, 16
  cmp eax, 4
  jl ns_ret
  mov [D_NR], eax
  mov ecx, eax
  imul ecx, ecx
  mov eax, 64*65536
  xor edx, edx
  div ecx
  mov [D_NINV], eax
  mov eax, [D_NSX]
  sub eax, [D_NR]
  add eax, 7
  sar eax, 3
  jns @f
  xor eax, eax
@@:
  mov [D_NC0], eax
  mov eax, [D_NSX]
  add eax, [D_NR]
  sar eax, 3
  mov ecx, [D_NNB]
  dec ecx
  cmp eax, ecx
  jle @f
  mov eax, ecx
@@:
  mov [D_NC1], eax
  cmp eax, [D_NC0]
  jl ns_ret
  mov eax, [D_NSY]
  sub eax, [D_NR]
  add eax, 7
  sar eax, 3
  jns @f
  xor eax, eax
@@:
  mov [D_NR0], eax
  mov eax, [D_NSY]
  add eax, [D_NR]
  sar eax, 3
  mov ecx, [D_NNR]
  dec ecx
  cmp eax, ecx
  jle @f
  mov eax, ecx
@@:
  mov [D_NR1], eax
  cmp eax, [D_NR0]
  jl ns_ret
  mov ebp, [D_NR0]
ns_row:
  mov eax, ebp
  shl eax, 3
  sub eax, [D_NSY]
  add eax, eax
  mov [D_NLDY], eax
  imul eax, eax
  mov [D_NDY2], eax
  mov edi, ebp
  imul edi, [D_NNB]
  add edi, [D_NC0]
  shl edi, 1
  add edi, [D_NMAP]
  mov esi, [D_NC0]
ns_cell:
  mov eax, esi
  shl eax, 3
  sub eax, [D_NSX]
  imul eax, eax
  add eax, [D_NDY2]
  mul dword [D_NINV]
  shrd eax, edx, 16
  ; the height of the light there, also past where it falls to nothing (no step at its edge)
  mov edx, [D_NHO]
  cmp word [edi+edx], 0
  jne @f
  mov ecx, [D_NLZ]
  mov [edi+edx], cx
@@:
  cmp eax, 64
  jae ns_next
  mov eax, [FALL+eax*4]
  imul eax, [D_NSTR]
  shr eax, 9
  cmp dword [D_NCUT], 0
  jne ns_faces
  cmp dword [D_NLOS], 0
  je ns_add
  ; the ground map: not past where the ray in its direction stopped
  mov ecx, esi
  shl ecx, 3
  sub ecx, [D_NSX]
  mov edx, [D_NLDY]
  call ns_los
  test eax, eax
  jz ns_next
  jmp ns_add
ns_faces:
  ; the wall maps: none past where a wall or hill stopped the ray toward the cell's ground place
  cmp dword [D_NLOS], 0
  je ns_fl
  mov ecx, esi
  shl ecx, 3
  sub ecx, [D_NSX]
  mov edx, ebp
  shl edx, 3
  sub edx, [D_NSY]
  add edx, edx
  call ns_los
  test eax, eax
  jz ns_next
ns_fl:
  ; the light (Lx, Ly) from the cell's ground place, Ly toward the view, both as the flat ground;
  ; left facing (Ly - Lx), right facing (Ly + Lx) over the distance (with the light's height), a
  ; little wrapped; round: the better of both
  push eax
  mov ecx, [D_NSX]
  mov edx, esi
  shl edx, 3
  sub ecx, edx
  mov edx, [D_NSY]
  mov eax, ebp
  shl eax, 3
  sub edx, eax
  add edx, edx
  cvtsi2ss xmm0, ecx
  cvtsi2ss xmm1, edx
  movss xmm2, xmm0
  mulss xmm2, xmm2
  movss xmm3, xmm1
  mulss xmm3, xmm3
  addss xmm2, xmm3
  addss xmm2, [D_NHC2]
  rsqrtss xmm2, xmm2
  mulss xmm2, [D_NLK]
  movss xmm3, xmm1
  subss xmm3, xmm0
  mulss xmm3, xmm2
  addss xmm3, [D_NLWR]
  cvttss2si ecx, xmm3
  movss xmm3, xmm1
  addss xmm3, xmm0
  mulss xmm3, xmm2
  addss xmm3, [D_NLWR]
  cvttss2si edx, xmm3
  movss xmm3, xmm1
  mulss xmm3, xmm2
  mulss xmm3, [D_NLK2]
  addss xmm3, [D_NLWR]
  movss [D_NTMP], xmm3
  pop eax
  test ecx, ecx
  jns @f
  xor ecx, ecx
@@:
  cmp ecx, 256
  jbe @f
  mov ecx, 256
@@:
  test edx, edx
  jns @f
  xor edx, edx
@@:
  cmp edx, 256
  jbe @f
  mov edx, 256
@@:
  mov ebx, ecx
  cmp edx, ebx
  jbe @f
  mov ebx, edx
@@:
  imul ecx, eax
  shr ecx, 8
  imul edx, eax
  shr edx, 8
  imul ebx, eax
  shr ebx, 8
  push eax
  push ecx
  push edx
  mov eax, ebx
  movzx ecx, word [edi+NMSZ*2]
  lea edx, [edi+HMAP+NMSZ-LMAPL]
  call ns_h
  pop edx
  pop ecx
  pop eax
  push ebp
  cvttss2si ebp, dword [D_NTMP]
  test ebp, ebp
  jns @f
  xor ebp, ebp
@@:
  cmp ebp, 256
  jbe @f
  mov ebp, 256
@@:
  imul ebp, eax
  shr ebp, 8
  imul eax, ebp, 129
  movzx ebp, word [edi+NMSZ*3]
  mov al, [BLEND+eax+ebp]
  mov [edi+NMSZ*3], al
  pop ebp
  imul ecx, ecx, 129
  movzx eax, word [edi]
  mov al, [BLEND+eax+ecx]
  mov [edi], al
  imul edx, edx, 129
  movzx eax, word [edi+NMSZ]
  mov al, [BLEND+eax+edx]
  mov [edi+NMSZ], al
  imul ebx, ebx, 129
  movzx eax, word [edi+NMSZ*2]
  mov al, [BLEND+eax+ebx]
  mov [edi+NMSZ*2], al
  jmp ns_next
ns_add:
  movzx ecx, word [edi]
  mov edx, [D_NHO]
  add edx, edi
  call ns_h
  cmp eax, 128
  jbe @f
  mov eax, 128
@@:
  imul eax, eax, 129
  movzx edx, word [edi]
  mov al, [BLEND+eax+edx]
  mov [edi], al
ns_next:
  add edi, 2
  inc esi
  cmp esi, [D_NC1]
  jle ns_cell
  inc ebp
  cmp ebp, [D_NR1]
  jle ns_row
ns_ret:
  popad
  ret

; light eax at a cell ecx, edx from the light (x, twice y: the flat ground): past where the ray in its
; direction stopped ([D_NLA]: 16 squared distances, blended between the two nearest) it fades out
; over an eighth of that -> eax (0: none); keeps esi, edi, ebp
ns_los:
  push eax
  mov eax, ecx
  imul eax, eax
  mov ebx, edx
  imul ebx, ebx
  add eax, ebx
  mov [D_NLD2], eax
  cmp eax, 256
  jb nl_lit
  mov eax, ecx
  sar eax, 31
  mov ebx, ecx
  xor ebx, eax
  sub ebx, eax
  push edx
  mov eax, edx
  sar eax, 31
  xor edx, eax
  sub edx, eax
  cmp edx, ebx
  jbe @f
  mov ebx, edx
@@:
  mov eax, 0x100000
  xor edx, edx
  div ebx
  mov ebx, eax
  pop edx
  mov eax, ecx
  imul eax, ebx
  sar eax, 16
  add eax, 16
  mov ecx, eax
  mov eax, edx
  imul eax, ebx
  sar eax, 16
  add eax, 16
  imul eax, 33
  add eax, ecx
  movzx eax, byte [ANG+eax]
  mov ecx, eax
  and ecx, 15
  shr eax, 4
  mov edx, [D_NLA]
  mov ebx, [edx+eax*4]
  cmp ebx, 0x1000000
  jbe @f
  mov ebx, 0x1000000
@@:
  inc eax
  and eax, 15
  mov eax, [edx+eax*4]
  cmp eax, 0x1000000
  jbe @f
  mov eax, 0x1000000
@@:
  sub eax, ebx
  imul eax, ecx
  sar eax, 4
  add ebx, eax
  mov eax, [D_NLD2]
  cmp eax, ebx
  jbe nl_lit
  cmp ebx, 512
  jb nl_shad
  mov ecx, ebx
  shr ecx, 3
  add ecx, ebx
  sub ecx, eax
  jle nl_shad
  mov eax, ecx
  xor edx, edx
  shld edx, eax, 11
  shl eax, 11
  div ebx
  pop ecx
  imul eax, ecx
  shr eax, 8
  ret
nl_shad:
  pop eax
  xor eax, eax
  ret
nl_lit:
  pop eax
  ret

; the cell's light height [edx] (word, screen px) blended toward this light's [D_NLZ] by its share
; eax against what the cell had, ecx
ns_h:
  push eax
  movzx eax, word [edx]
  cmp eax, [D_NLZ]
  pop eax
  je nh_ret
  pushad
  mov ebx, edx
  lea esi, [eax+ecx]
  test esi, esi
  jz nh_out
  movzx edx, word [ebx]
  imul ecx, edx
  imul eax, [D_NLZ]
  add eax, ecx
  xor edx, edx
  div esi
  cmp eax, 0xFFFF
  jbe @f
  mov eax, 0xFFFF
@@:
  mov [ebx], ax
nh_out:
  popad
nh_ret:
  ret
]]

-- the game's picture routine (x, y, w, h, TGX data at [ebp+8..+0x18], ecx its target), entered past
-- its frame: while the night is on, each pixel it draws on the map is tagged in TAGS (a word a map
-- picture pixel): q (6 bits, its rows up from its ground / 4 + 1) << 10, its facing << 8 (0 round, 1
-- left, 2 right) and a hash of the colour, so a pixel drawn over later (a unit) no longer matches
T.nightTag = [[
  cmp dword [D_NON], 0
  je nb_go
  cmp dword [ecx+4], 1
  jne nb_go
  pushad
  xor eax, eax
  mov [D_NTNONE], eax
  mov eax, [ebp+0x14]
  test eax, eax
  jle nb_done
  cmp eax, 4096
  ja nb_done
  mov [D_NTH], eax
  mov dword [D_NTOFF], 0
  mov dword [D_NTFM], 0
  mov dword [D_NTFACE], 0
  mov dword [D_NTDIA], 0
  mov dword [D_NTIDA], 0
  mov esi, [ebp+0x18]
  test esi, esi
  jz nb_done
if SPRITES > 0
  ; a picture with a map of its own (rocks, merlons, piles, crops): tagged by it once it is drawn
  mov eax, esi
  call NIGHT_SPR
  test eax, eax
  jz nb_nomap
  movzx ecx, word [eax+6]
  cmp ecx, [ebp+0x10]
  jne nb_nomap
  mov ecx, [ebp+0x14]
  cmp cx, [eax+8]
  ja nb_nomap
  mov [D_SXR], eax
  mov [D_SXH], ecx
  mov edx, [ebp+8]
  mov [D_SXX], edx
  mov edx, [ebp+0xC]
  mov [D_SXY], edx
  mov dword [D_NTAGD], 1
  ; its tile's piece height, for the rays
  sub ecx, 7
  jns @f
  xor ecx, ecx
@@:
  cmp ecx, 255
  jbe @f
  mov ecx, 255
@@:
  mov edx, [ebp]
  cmp dword [ebp+4], TILECALL
  je @f
  mov edx, NTILES
  test word [eax+4], 4
  jnz @f
  mov edx, [ebp+0x2C]
@@:
  cmp edx, NTILES
  jae @f
  mov edi, [D_TOHW]
  mov [edi+edx], cl
@@:
  mov edx, [G_LIFT]
  mov [D_SXL], edx
  xor edx, edx
  test word [eax+4], 4
  jz nb_msu
  mov ecx, [ebp+4]
  sub ecx, TILECALL
  jnz nb_dia
  ; (its tile: renderMap's ebp for a tile's own piece)
  mov eax, [ebp]
  cmp eax, NTILES
  jae nb_msu
  call NIGHT_SPR+25
  mov edx, eax
  jmp nb_dz
nb_dia:
  ; a piece that fills a diagonal wall's notch: its tile (renderMap's [esp+0x10]) is the ground beside
  ; the wall, the piece itself as high as it is drawn (its top's back corner: row h - 98 of a face, 1, -7
  ; and 0 of the halves of a wall's top, pictures 45 to 47)
  cmp dword [FLAT1], 0
  je @f
  cmp dword [FLAT2], 0
  jne nb_msu
@@:
  mov edi, [ebp+0x2C]
  cmp ecx, 0x400
  jb @f
  mov edi, [ebp+0x44]
@@:
  cmp edi, NTILES
  jae nb_msu
  movzx ecx, word [eax+2]
  movzx edx, word [eax+8]
  sub edx, 98
  sub ecx, 45
  cmp ecx, 2
  ja @f
  movsx edx, byte [nb_dy+ecx]
@@:
  mov eax, [G_Y]
  add eax, [G_DY]
  sub eax, [D_SXY]
  sub eax, edx
  jns @f
  xor eax, eax
@@:
  mov [D_SXL], eax
  movzx edx, byte [HEIGHTS+edi]
  sub eax, [LIFT+edx*4]
  jns @f
  xor eax, eax
@@:
  mov edx, eax
  jmp nb_msu
nb_dz:
  cmp dword [ISZOOM2], 0
  je nb_msu
  add edx, edx
nb_msu:
  mov [D_SXU], edx
  mov eax, [ebp+4]
  mov [D_SXRET], eax
  mov dword [ebp+4], NIGHT_SPR+20
  jmp nb_done
nb_nomap:
end if
  mov edx, [ebp+8]
  mov eax, [ebp+0xC]
  xor ecx, ecx
  cmp dword [ISZOOM2], 0
  je @f
  ; the zoomed-out view: every second row and column, at half the place
  inc ecx
  sar edx, 1
  sar eax, 1
@@:
  mov [D_NTZ], ecx
  mov [D_NTX], edx
  mov [D_NTY], eax
  mov dword [D_NTR], 0
  ; a brazier (body_brazier) or the camp fire's flames (anim_buildings2, 12..29) burn by themselves
  ; (the last two slots)
  mov eax, [FIRSTPIC+0x8A*4]
  lea edx, [eax+7]
  call nb_within
  mov ecx, 0xFF
  jbe nb_own
  mov eax, [FIRSTPIC+0x16*4]
  test eax, eax
  jz nb_notown
  lea edx, [eax+28]
  add eax, 11
  call nb_within
  mov ecx, 0xFE
  ja nb_notown
nb_own:
  mov [D_NTBAS], ecx
  mov dword [D_NTFACE], 0xFE
  mov dword [D_NTFM], 6
  jmp nb_start
nb_notown:
  mov ecx, [ebp+4]
  sub ecx, TGXBLIT
  cmp ecx, 0x90000
  jb nb_other
  cmp ecx, 0xA0000
  jae nb_other
  ; renderMap drew this frame (what is drawn after the layers, the game's markers, does not count)
  mov dword [D_NTAGD], 1
  ; (its ground's height / 2: this tile's)
  mov eax, [G_LIFT]
  call NIGHT_SPR+30
  ; renderMap's tile piece (its ebp, saved at [ebp], the tile): a building's when the tile carries
  ; one (each tile's strip of a building, faced by the whole building)
  cmp dword [ebp+4], TILECALL
  jne nb_bcall
  mov eax, [ebp]
  cmp eax, NTILES
  jae @f
  mov ecx, [D_NTH]
  sub ecx, 7
  jns nb_toh
  xor ecx, ecx
nb_toh:
  cmp ecx, 255
  jbe nb_toh2
  mov ecx, 255
nb_toh2:
  mov edx, [D_TOHW]
  mov [edx+eax], cl
@@:
  ; (buildings come through the other call)
  jmp nb_piece
nb_bcall:
  cmp ecx, 0x9E000
  jb nb_piece
  ; a building's piece (renderMap's call 0x9E000..0xA0000 past the routine, both exes; its esi,
  ; saved at [ebp-0x30], the building's index): faced by the building's footprint
  mov eax, [ebp-0x30]
  test eax, eax
  jz nb_piece
  cmp eax, 2000
  jae nb_piece
if NIGHT_MAPS > 0
  ; its back corner's piece (the only one 30 wide): where the picture is drawn, for its height map
  cmp dword [ebp+0x10], 30
  jne @f
  mov ecx, eax
  shl ecx, 4
  add ecx, DHOOK
  mov edx, [ebp+8]
  mov [ecx], edx
  mov edx, [ebp+0xC]
  add edx, [ebp+0x14]
  mov [ecx+4], edx
  mov edx, [D_NDRN]
  mov [ecx+8], edx
@@:
end if
if NIGHT_MAPS > 0
  ; found by its height map last frame: all it draws is marked as this very building's (0x200, its
  ; index in MLIT), so nothing hidden behind another one can take that one's pixels
  mov ecx, eax
  shl ecx, 5
  mov ecx, [BREC+ecx+R_SEEN]
  test ecx, ecx
  jz @f
  cmp ecx, [D_NDRN]
  jne @f
  mov dword [D_NTFM], 4
  mov [D_NTBAS], eax
  mov dword [D_NTDIA], 1
  cmp dword [D_NTH], 32
  jb nb_start
@@:
end if
  ; its low pieces (a floor, a yard, a field's crops) stay ground; a tall one also tags its tile's
  ; diamond (the structure's foot)
  cmp dword [D_NTH], 32
  jb nb_flat
  mov dword [D_NTDIA], 1
  ; its tile (renderMap's [esp+0x10], under the routine's 5 arguments), when it carries this
  ; building: the piece's height there, for the rays
  mov edx, [ebp+0x2C]
  cmp edx, NTILES
  jae nb_bc2
  movzx ecx, word [BIDMAP+edx*2]
  cmp ecx, eax
  jne nb_bc2
  mov ecx, [D_NTH]
  sub ecx, 7
  cmp ecx, 255
  jbe @f
  mov ecx, 255
@@:
  mov edi, [D_TOHW]
  mov [edi+edx], cl
nb_bc2:
  cmp dword [D_NTFM], 4
  je nb_start
  imul eax, 0x32C
  add eax, BUILDINGS
nb_bptr:
  mov [D_NTBP], eax
  sub eax, BUILDINGS
  jb nb_piece
  cmp eax, 2000*0x32C
  jae nb_piece
  xor edx, edx
  mov ecx, 0x32C
  div ecx
  test edx, edx
  jnz nb_piece
  push esi
  mov esi, [D_NTBP]
  mov ecx, [esi+0xF8]
  test ecx, ecx
  jz nb_bbad
  cmp ecx, 16
  ja nb_bbad
  movzx eax, word [esi+0xEE]
  movzx edx, word [esi+0xF0]
  cmp eax, 0x400
  jae nb_bbad
  cmp edx, 0x400
  jae nb_bbad
  movsx ebx, word [esi+0xEC]
  test ebx, ebx
  jns @f
  xor ebx, ebx
@@:
  cmp ebx, 255
  jbe @f
  mov ebx, 255
@@:
  push eax
  mov eax, [LIFT+ebx*4]
  call NIGHT_SPR+30
  pop eax
  shl eax, 3
  shl edx, 3
  shl ecx, 2
  add eax, ecx
  add edx, ecx
  call NIGHT_WORLD
  call NIGHT_SCREEN
  pop esi
  ; its middle's row on the map picture; its front corner s x 8 rows lower
  mov eax, edx
  imul dword [SCALE]
  shrd eax, edx, 16
  add eax, [CAMY]
  mov [D_NTFY], eax
  mov eax, [D_NTBP]
  mov eax, [eax+0xF8]
  mov ecx, [D_NTZ]
  shl eax, 3
  shr eax, cl
  add [D_NTFY], eax
  add eax, eax
  mov [D_NTW], eax
  mov dword [D_NTFM], 1
  jmp nb_start
nb_bbad:
  pop esi
nb_piece:
  ; renderMap's other pieces (a wall's tile): facing the view (a wall's picture runs on across its
  ; tiles), its ground the front edge of its diamond (front corner w / 4 below the picture); low ones
  ; (the ground's details) stay ground
  cmp dword [D_NTH], 20
  jb nb_flat
  mov eax, [ebp+0x10]
  mov edx, [D_NTH]
  dec edx
  cmp dword [D_NTZ], 0
  je @f
  shr eax, 1
  shr edx, 1
@@:
  mov ecx, eax
  shr ecx, 1
  mov [D_NTW], ecx
  shr eax, 2
  add edx, eax
  add edx, [D_NTY]
  ; a tile's piece on a wall: its ground is below the wall
  cmp dword [ebp+4], TILECALL
  jne nb_pg
  mov eax, [ebp]
  cmp eax, NTILES
  jae nb_pg
  call NIGHT_WALL+15
  ; (no wall there: foam on the water, the ground's details)
  test eax, eax
  jnz @f
  cmp dword [D_NTH], 64
  jb nb_flat
@@:
  add edx, eax
  mov ecx, [D_NTZ]
  shl eax, cl
  neg eax
  add eax, [G_LIFT]
  call NIGHT_SPR+30
nb_pg:
  mov [D_NTFY], edx
  mov dword [D_NTFM], 2
  jmp nb_start
nb_flat:
  ; what lies on its tile: on raised ground marked as that ground is (0x300, its height / 2 in MLIT)
  mov eax, [G_LIFT]
  mov ecx, [LIFT+8*4]
  add ecx, 4
  cmp eax, ecx
  jle nb_done
  cmp dword [FLAT1], 0
  je @f
  cmp dword [FLAT2], 0
  jne nb_done
@@:
  mov dword [D_NTFM], 5
  jmp nb_start

; is the picture at esi one of those numbered eax..edx (below or equal: yes)?
nb_within:
  test eax, eax
  jz nw_no
  mov ecx, esi
  sub ecx, [PICBASE]
  cmp ecx, [PICOFF+eax*4]
  jb nw_no
  cmp ecx, [PICOFF+edx*4]
  ret
nw_no:
  or ecx, 1
  ret

nb_other:
  ; the goods in a granary (anim_goods) or an armoury (that or anim_shields): each picture has one
  ; light, that of the floor it stands on (a slot: T.nightSlots), not that of what it covers.
  ; Building Overlays draws them in strips, several times, and says which pile's they are
if GOODSMARK > 0
  cmp dword [GOODSMARK], 0
  je nb_nomark
  mov eax, [ebp+0xC]
  add eax, [ebp+0x14]
  call NIGHT_UNIT+25
  jmp nb_gslot
nb_nomark:
end if
  mov eax, [FIRSTPIC+0x1C*4]
  lea edx, [eax+191]
  call nb_within
  jbe @f
  mov eax, [FIRSTPIC+0x68*4]
  lea edx, [eax+15]
  call nb_within
  ja nb_nogood
@@:
  push ebp
  xor ebp, ebp
  xor eax, eax
  call NIGHT_UNIT+10
  pop ebp
  test eax, eax
  js nb_nogood
  mov ecx, [D_NTZ]
  mov edx, [ebp+0x10]
  shr edx, 1
  shr edx, cl
  add edx, [D_NTX]
  sub edx, [CAMX]
  mov [SLU+eax*8+2], dx
  mov edx, [D_NTH]
  shr edx, cl
  add edx, [D_NTY]
  sub edx, [CAMY]
  mov [SLU+eax*8+4], dx
  mov word [SLU+eax*8+6], 1
nb_gslot:
  test eax, eax
  js nb_nogood
  movzx ecx, al
  mov [D_NTBAS], ecx
  shr eax, 8
  add eax, 0xFC
  mov [D_NTFACE], eax
  mov dword [D_NTFM], 6
  jmp nb_start
nb_nogood:
if NIGHT_MAPS > 0
  ; one of the pictures the game draws over a building with a height map: that building's
  mov eax, [M_OVB]
  test eax, eax
  jnz nb_ovb
if GOODSMARK > 0
  ; ... or one of the strips Building Overlays draws again over what came later
  mov eax, [GOODSMARK+12]
  dec eax
  cmp eax, 2000
  jae nb_noovb
  mov ecx, eax
  shl ecx, 5
  mov ecx, [BREC+ecx+R_SEEN]
  test ecx, ecx
  jz nb_noovb
  cmp ecx, [D_NDRN]
  jne nb_noovb
  inc eax
else
  jmp nb_noovb
end if
nb_ovb:
  dec eax
  mov [D_NTBAS], eax
  mov dword [D_NTFM], 4
  jmp nb_start
nb_noovb:
end if
  mov eax, [G_LIFT]
  call NIGHT_SPR+30
  ; another picture drawn on an object (an overlay or flag on a building): anchored on the first of
  ; four pixels under it (its bottom row's middle, quarter and three quarters, then 7/8 up its
  ; middle) that is tagged and still of its colour, a unit standing in front taken as none; then
  ; each of its pixels keeps the tag of the object's pixel it covers, else the anchor's (place and
  ; facing); without an anchor its own (round, as a tree), low ones (the ground's details) none
  xor ebx, ebx
nb_anc:
  mov eax, [ebp+0x10]
  movzx ecx, byte [nb_ax+ebx]
  imul eax, ecx
  shr eax, 3
  mov ecx, eax
  mov eax, [D_NTH]
  movzx edx, byte [nb_ay+ebx]
  imul eax, edx
  shr eax, 3
  dec eax
  jns @f
  xor eax, eax
@@:
  mov edi, eax
  mov edx, eax
  cmp dword [D_NTZ], 0
  je @f
  shr ecx, 1
  shr edx, 1
@@:
  add ecx, [D_NTX]
  add edx, [D_NTY]
  cmp ecx, SURF_W
  jae nb_anext
  cmp edx, SURF_ROWS
  jae nb_anext
  mov eax, edx
  imul eax, SURF_W
  add eax, ecx
  mov [D_NTCY], eax
  movzx eax, word [TAGS+eax*2]
  cmp eax, 0xFC00
  jae nb_anext
  cmp eax, 0x200
  jb nb_anext
  cmp eax, 0x300
  jb @f
  cmp eax, 0x400
  jb nb_anext
@@:
  imul edx, PITCH
  add edx, [SURFPTR]
  movzx edx, word [edx+ecx*2]
  mov ecx, edx
  shr ecx, 8
  xor ecx, edx
  xor ecx, eax
  and ecx, 0xFF
  jnz nb_anext
  cmp eax, 0x300
  jae @f
  ; on a building known by its height map: the rest of it is that building's too
  mov ecx, [D_NTCY]
  mov edx, [CAMY]
  imul edx, SURF_W
  sub ecx, edx
  sub ecx, [CAMX]
  js nb_anext
  movzx ecx, byte [MLIT+ecx]
  mov [D_NTBAS], ecx
  mov dword [D_NTIDA], 1
@@:
  mov ecx, eax
  shr ecx, 8
  and ecx, 3
  mov [D_NTFACE], ecx
  shr eax, 10
  shl eax, 2
  sub eax, 35
  ; its bottom row's height: the anchor's less the rows from it down
  mov ecx, [D_NTH]
  sub ecx, edi
  cmp dword [D_NTZ], 0
  je @f
  shr ecx, 1
@@:
  sub eax, ecx
  mov [D_NTOFF], eax
  mov dword [D_NTFM], 3
  jmp nb_start
nb_anext:
  inc ebx
  cmp ebx, 4
  jb nb_anc
  ; no anchor: still each pixel over an object's keeps its tag; the others their own (round, as a
  ; tree), or for a low picture (the ground's details) none
  mov dword [D_NTFM], 3
  mov dword [D_NTFACE], 0
  mov dword [D_NTOFF], 0
  cmp dword [D_NTH], 20
  jae nb_start
  mov dword [D_NTNONE], 1
nb_start:
  ; a tall tile piece: its tile's diamond (the structure's foot) as the piece
  cmp dword [D_NTDIA], 0
  je @f
  call NIGHT_TAGH+5
@@:
  call NIGHT_TAGH
nb_done:
  popad
nb_go:
  cmp dword [ebp+0x14], 0
  jg BLIT_GO
  jmp BLIT_OUT
nb_dy db 1, -7, 0
nb_ax db 4, 2, 6, 4
nb_ay db 8, 8, 8, 7

]]

-- T.nightTag's marking (its own script, for fasm's 64 KB): +0 the picture at esi, +5 the tile's
-- diamond under it. All a picture's pixels in one row get the same tag but for their colours' hashes
-- (only one drawn on an object looks at what is under each), so they are marked eight at a time
T.nightTagHelp = [[
  jmp near nb_rows
  jmp near nb_diamond

; every pixel the picture at esi (TGX data, [D_NTH] rows) draws
nb_rows:
  call nb_rowset
  xor ebx, ebx
nb_tok:
  movzx eax, byte [esi]
  inc esi
  mov ecx, eax
  and ecx, 0x1F
  inc ecx
  and eax, 0xE0
  jz nb_lit
  cmp eax, 0x20
  je nb_skip
  cmp eax, 0x40
  je nb_rep
  ; a row's end
  xor ebx, ebx
  inc dword [D_NTR]
  mov eax, [D_NTR]
  cmp eax, [D_NTH]
  jae nb_ret
  call nb_rowset
  jmp nb_tok
nb_ret:
  ret
nb_skip:
  add ebx, ecx
  jmp nb_tok
nb_lit:
  ; ecx colours
  push esi
  push ecx
  test edi, edi
  jz nb_lnext
  mov eax, ebx
  cmp dword [D_NTZ], 0
  je nb_lgo
  ; the zoomed-out view: those of the even columns
  test eax, 1
  jz @f
  inc eax
  add esi, 2
  dec ecx
@@:
  shr eax, 1
  inc ecx
  shr ecx, 1
  jz nb_lnext
  push eax
  xor edx, edx
@@:
  movzx eax, word [esi+edx*4]
  mov [D_NTBUF+edx*2], ax
  inc edx
  cmp edx, ecx
  jb @b
  pop eax
  mov esi, D_NTBUF
nb_lgo:
  call nb_run
nb_lnext:
  pop ecx
  pop esi
  add ebx, ecx
  lea esi, [esi+ecx*2]
  jmp nb_tok
nb_rep:
  ; ecx times one colour
  movzx eax, word [esi]
  add esi, 2
  test edi, edi
  jz nb_skip
  push esi
  push ecx
  movd xmm0, eax
  pshuflw xmm0, xmm0, 0
  punpcklqdq xmm0, xmm0
  movdqu [D_NTBUF], xmm0
  movdqu [D_NTBUF+16], xmm0
  movdqu [D_NTBUF+32], xmm0
  movdqu [D_NTBUF+48], xmm0
  mov eax, ebx
  cmp dword [D_NTZ], 0
  je @f
  ; (even columns: from ceil(ebx / 2) to below ceil((ebx + ecx) / 2))
  inc eax
  shr eax, 1
  lea ecx, [ecx+ebx+1]
  shr ecx, 1
  sub ecx, eax
@@:
  mov esi, D_NTBUF
  call nb_run
  pop ecx
  pop esi
  add ebx, ecx
  jmp nb_tok

; row [D_NTR] of the picture: edi = its tag row (column 0), 0 when it is not drawn (keeps esi)
nb_rowset:
  xor edi, edi
  mov edx, [D_NTR]
  mov ecx, [D_NTH]
  sub ecx, edx
  cmp dword [D_NTZ], 0
  je @f
  test edx, 1
  jnz nb_ret
  shr ecx, 1
  shr edx, 1
@@:
  add ecx, [D_NTOFF]
  add edx, [D_NTY]
  cmp edx, SURF_ROWS
  jae nb_ret
; row edx of the map picture, ecx rows up from the picture's ground: edi = its tag row, [D_NHI] what its
; tags hold over the hashes, [D_NTCY] itself, [D_NDSR] its colours, [D_NDV] its place in MLIT
nb_rowhi:
  mov [D_NTCY], edx
  mov eax, [D_NTFM]
  cmp eax, 1
  je nh_face
  cmp eax, 2
  je nh_face
  cmp eax, 4
  je nh_map
  cmp eax, 5
  je nh_flat
  cmp eax, 6
  je nh_place
  cmp dword [D_NTIDA], 0
  jne nh_map
  ; its own height and facing
  call nh_q
  mov eax, [D_NTFACE]
  shl eax, 8
  or ecx, eax
  jmp nh_set
nh_map:
  mov ecx, 0x200
  jmp nh_set
nh_flat:
  mov ecx, 0x300
  jmp nh_set
nh_place:
  mov ecx, [D_NTFACE]
  shl ecx, 8
  jmp nh_set
nh_face:
  ; faced, its ground the middle row of its footprint all across (no steps between a building's columns
  ; or a wall's pieces): a building's its front corner (all its pictures stand on its front tile, so
  ; lights beside or behind it do not reach it), a wall piece's the middle row of its diamond
  mov ecx, [D_NTW]
  shr ecx, 1
  neg ecx
  add ecx, [D_NTFY]
  sub ecx, edx
  call nh_q
  cmp eax, 2
  jne nh_set
  ; (a wall's piece faces the view)
  or ecx, 0x300
nh_set:
  mov [D_NHI], ecx
  mov eax, edx
  sub eax, [CAMY]
  imul eax, SURF_W
  sub eax, [CAMX]
  add eax, MLIT
  mov [D_NDV], eax
  mov eax, edx
  imul eax, PITCH
  add eax, [SURFPTR]
  mov [D_NDSR], eax
  imul edx, SURF_W*2
  lea edi, [TAGS+edx]
  ret
; ecx rows up -> its six bits of a tag
nh_q:
  add ecx, 35
  cmp ecx, 4
  jge @f
  mov ecx, 4
@@:
  shr ecx, 2
  cmp ecx, 62
  jbe @f
  mov ecx, 62
@@:
  shl ecx, 10
  ret

; tags ecx pixels (their colours at esi) from the picture's column eax on, in the row set up (edi);
; +nb_span: from the map picture's column eax on. Keeps ebx, ebp, edi
nb_run:
  add eax, [D_NTX]
nb_span:
  test ecx, ecx
  jle nb_ret
  test eax, eax
  jns @f
  add ecx, eax
  jle nb_ret
  add eax, eax
  sub esi, eax
  xor eax, eax
@@:
  mov edx, SURF_W
  sub edx, eax
  jle nb_ret
  cmp ecx, edx
  jle @f
  mov ecx, edx
@@:
  push ebx
  push ebp
  push edi
  lea edi, [edi+eax*2]
  mov ebx, [D_NDSR]
  lea ebx, [ebx+eax*2]
  ; MLIT begins with the view's first row and column: none before
  mov edx, [D_NDV]
  add edx, eax
  mov ebp, ecx
  cmp edx, MLIT
  jae @f
  lea eax, [edx+ecx]
  cmp eax, MLIT
  ja ns_one
  xor edx, edx
@@:
  cmp ecx, 8
  jb ns_one
  movd xmm7, [D_NHI]
  pshuflw xmm7, xmm7, 0
  punpcklqdq xmm7, xmm7
  movd xmm5, [D_NTBAS]
  punpcklbw xmm5, xmm5
  pshuflw xmm5, xmm5, 0
  pcmpeqw xmm6, xmm6
  psrlw xmm6, 8
  cmp dword [D_NTFM], 3
  je ns_inh8
ns_8:
  movdqu xmm0, [esi]
  movdqa xmm1, xmm0
  psrlw xmm1, 8
  pxor xmm0, xmm1
  pand xmm0, xmm6
  por xmm0, xmm7
  movdqu [edi], xmm0
  add esi, 16
  add edi, 16
  test edx, edx
  jz @f
  ; the height / 2 of its ground (or its building, its slot), for lights from lower or higher ground
  movq [edx], xmm5
  add edx, 8
@@:
  sub ecx, 8
  cmp ecx, 8
  jae ns_8
  test ecx, ecx
  jz ns_ret
  ; the last ones, with some of those before again
  lea esi, [esi+ecx*2-16]
  lea edi, [edi+ecx*2-16]
  test edx, edx
  jz @f
  lea edx, [edx+ecx-8]
@@:
  mov ecx, 8
  jmp ns_8
ns_one:
  cmp dword [D_NTFM], 3
  je ns_inh1
@@:
  movzx eax, word [esi]
  add esi, 2
  mov ebx, eax
  shr ebx, 8
  xor eax, ebx
  movzx eax, al
  or eax, [D_NHI]
  mov [edi], ax
  add edi, 2
  cmp edx, MLIT
  jb ns_o1
  mov eax, [D_NTBAS]
  mov [edx], al
ns_o1:
  inc edx
  dec ecx
  jnz @b
ns_ret:
  pop edi
  pop ebp
  pop ebx
  ret

; drawn on an object: each pixel keeps the place and facing of the object's pixel under it (tagged and
; still of its colour), else its own ([D_NTNONE]: none). What lies flat up high (0x300) only a low
; picture lies as it does
ns_inh8:
  ; the hashes of the colours under them against their tags'
  movdqu xmm2, [edi]
  movdqu xmm3, [ebx]
  movdqa xmm1, xmm3
  psrlw xmm1, 8
  pxor xmm3, xmm1
  pand xmm3, xmm6
  movdqa xmm1, xmm2
  pand xmm1, xmm6
  pcmpeqw xmm3, xmm1
  movdqa xmm4, xmm2
  psrlw xmm4, 8
  pxor xmm1, xmm1
  pcmpeqw xmm1, xmm4
  pandn xmm1, xmm3
  cmp dword [D_NTNONE], 0
  jne ns_i1
  movdqa xmm3, xmm6
  psrlw xmm3, 6
  pcmpeqw xmm4, xmm3
  pandn xmm4, xmm1
  jmp ns_i2
ns_i1:
  movdqa xmm4, xmm1
ns_i2:
  ; xmm4: which keep it
  movdqu xmm0, [esi]
  movdqa xmm1, xmm0
  psrlw xmm1, 8
  pxor xmm0, xmm1
  pand xmm0, xmm6
  movdqa xmm1, xmm6
  pandn xmm1, xmm2
  pand xmm1, xmm4
  por xmm0, xmm1
  cmp dword [D_NTNONE], 0
  jne ns_i3
  movdqa xmm3, xmm4
  pandn xmm3, xmm7
  por xmm0, xmm3
  test edx, edx
  jz ns_i4
  packsswb xmm4, xmm4
  movq xmm1, [edx]
  pand xmm1, xmm4
  pandn xmm4, xmm5
  por xmm1, xmm4
  movq [edx], xmm1
  jmp ns_i4
ns_i3:
  pand xmm0, xmm4
ns_i4:
  movdqu [edi], xmm0
  add esi, 16
  add edi, 16
  add ebx, 16
  test edx, edx
  jz @f
  add edx, 8
@@:
  sub ecx, 8
  cmp ecx, 8
  jae ns_inh8
  test ecx, ecx
  jz ns_ret
ns_inh1:
  push ecx
  movzx ecx, word [esi]
  add esi, 2
  mov eax, ecx
  shr eax, 8
  xor ecx, eax
  movzx ecx, cl
  movzx eax, word [edi]
  cmp eax, 0x100
  jb ns_own
  push ecx
  movzx ecx, word [ebx]
  mov ebp, ecx
  shr ebp, 8
  xor ecx, ebp
  xor ecx, eax
  test ecx, 0xFF
  pop ecx
  jnz ns_own
  and eax, 0xFF00
  cmp eax, 0x300
  jne @f
  cmp dword [D_NTNONE], 0
  je ns_own
@@:
  or ecx, eax
  jmp ns_put
ns_own:
  cmp dword [D_NTNONE], 0
  je @f
  xor ecx, ecx
  jmp ns_put
@@:
  or ecx, [D_NHI]
  cmp edx, MLIT
  jb ns_put
  mov eax, [D_NTBAS]
  mov [edx], al
ns_put:
  mov [edi], cx
  add edi, 2
  add ebx, 2
  inc edx
  pop ecx
  dec ecx
  jnz ns_inh1
  jmp ns_ret

; the tile's diamond under this piece (30 x 16, its top 7 rows above the piece's bottom, its left at
; renderMap's x; the game draws it before, with another routine): tagged by the colours there
nb_diamond:
  pushad
  mov eax, [ebp+0xC]
  add eax, [ebp+0x14]
  sub eax, 7
  mov [D_NDY0], eax
  mov eax, [DRAWX]
  mov [D_NDX0], eax
  xor ebp, ebp
nd_row:
  ; the pixels with |2 x - 29| at most ebx in it
  lea ecx, [ebp*4-30]
  mov eax, ecx
  sar eax, 31
  xor ecx, eax
  sub ecx, eax
  mov ebx, 31
  sub ebx, ecx
  mov edx, [D_NDY0]
  mov eax, ebp
  cmp dword [D_NTZ], 0
  je @f
  test ebp, 1
  jnz nd_rnext
  sar edx, 1
  shr eax, 1
  sub ebx, 2
@@:
  test ebx, ebx
  js nd_rnext
  add edx, eax
  cmp edx, SURF_ROWS
  jae nd_rnext
  xor ecx, ecx
  call nb_rowhi
  mov eax, 29
  sub eax, ebx
  shr eax, 1
  lea ecx, [ebx+1]
  mov edx, [D_NDX0]
  cmp dword [D_NTZ], 0
  je @f
  ; (the even ones)
  lea ecx, [eax+ecx+1]
  shr ecx, 1
  inc eax
  shr eax, 1
  sub ecx, eax
  sar edx, 1
@@:
  add eax, edx
  mov esi, [D_NDSR]
  lea esi, [esi+eax*2]
  call nb_span
nd_rnext:
  inc ebp
  cmp ebp, 16
  jb nd_row
  popad
  ret
]]

-- the small pictures with a map of their own (W.night.sprites: rocks, trees, bushes, merlons, piles of
-- goods, crops; SPRM the file in memory, SPRH its records by the address of the picture's data):
-- +0 the record of the picture at eax -> eax (0: none; keeps the others); +5 tags picture [D_SXR] at
-- [D_SXX], [D_SXY] ([D_SXH] rows; it stands at height [D_SXT], [D_SXU] of that a wall) by the colours
-- there; +10 in place of renderMap's call for a tree; +15 the diamond of the tile being drawn (inside
-- T.nightWall's pushad); +20 where the picture routine returns to (T.nightTag); +25 how far tile
-- eax's wall stands over its ground; +30 height eax / 2 to [D_NTBAS]
T.nightSprite = [[
  jmp near sp_find
  jmp near sp_draw
  jmp near sp_tree
  jmp near sp_dia
  jmp near sp_after
  jmp near wh_rise
sp_bas:
  cmp dword [FLAT1], 0
  je @f
  cmp dword [FLAT2], 0
  je @f
  mov eax, [LIFT+8*4]
@@:
  sar eax, 1
  jns @f
  xor eax, eax
@@:
  cmp eax, 255
  jbe @f
  mov eax, 255
@@:
  mov [D_NTBAS], eax
  ret
wh_rise:
  push edx
  xor edx, edx
  cmp dword [FLAT1], 0
  je @f
  cmp dword [FLAT2], 0
  jne wr_x
@@:
  movzx edx, byte [HEIGHTS+eax]
  movzx eax, byte [LIVEH+eax]
  cmp eax, edx
  jbe wr_0
  mov eax, [LIFT+eax*4]
  sub eax, [LIFT+edx*4]
  mov edx, eax
  cmp dword [ISZOOM2], 0
  je wr_x
  shr edx, 1
  jmp wr_x
wr_0:
  xor edx, edx
wr_x:
  mov eax, edx
  pop edx
  ret

if SPRITES > 0
sp_find:
  push ecx
  push edx
  mov ecx, eax
  imul eax, eax, 0x9E3779B1
  shr eax, 19
@@:
  mov edx, [SPRH+eax*8]
  cmp edx, ecx
  je sp_hit
  test edx, edx
  jz sp_none
  inc eax
  and eax, 8191
  jmp @b
sp_hit:
  mov edx, [SPRH+eax*8+4]
sp_none:
  mov eax, edx
  pop edx
  pop ecx
  ret

sp_tree:
  cmp dword [D_NON], 0
  je ANIMBLIT
  pop dword [D_SXRET]
  mov eax, [esp]
  mov [D_SXX], eax
  mov eax, [esp+4]
  mov [D_SXY], eax
  mov eax, [esp+12]
  mov [D_SXH], eax
  mov eax, [esp+16]
  call sp_find
  mov [D_SXR], eax
  call ANIMBLIT
  push dword [D_SXRET]
  cmp dword [D_SXR], 0
  je sp_tret
  pushad
  mov dword [D_NTAGD], 1
  mov dword [D_SXU], 0
  mov eax, [G_LIFT]
  mov [D_SXL], eax
  call sp_draw
  popad
sp_tret:
  ret

sp_after:
  push dword [D_SXRET]
  pushad
  call sp_draw
  popad
  ret

sp_dia:
  mov eax, [GMPIC]
  mov eax, [PICOFF+eax*4]
  add eax, [PICBASE]
  call sp_find
  test eax, eax
  jz sp_dx
  mov [D_SXR], eax
  xor edx, edx
  test word [eax+4], 4
  jz @f
  mov eax, [esp+12]
  cmp eax, NTILES
  jae @f
  call wh_rise
  mov edx, eax
  cmp dword [ISZOOM2], 0
  je @f
  add edx, edx
@@:
  mov [D_SXU], edx
  mov eax, [G_X]
  mov [D_SXX], eax
  mov eax, [G_Y]
  sub eax, [G_LIFT]
  add eax, [G_DY]
  mov [D_SXY], eax
  mov dword [D_SXH], 16
  mov dword [D_NTAGD], 1
  mov eax, [G_LIFT]
  mov [D_SXL], eax
  jmp sp_draw
sp_dx:
  ret

; (every register may change)
sp_draw:
  mov ebx, [D_SXR]
  mov eax, [D_SXL]
  mov edx, [LIFT+8*4]
  cmp dword [FLAT1], 0
  je @f
  cmp dword [FLAT2], 0
  je @f
  mov eax, edx
@@:
  ; what lies flat: as the tile's top (above the lowland its height / 2, else plain ground)
  add edx, 4
  xor ecx, ecx
  cmp eax, edx
  jle @f
  mov ecx, 3
@@:
  mov edi, SPK+64
  xchg eax, ecx
  call sp_put
  mov eax, ecx
  shr eax, 1
  mov edi, SPK+80
  call sp_put
  ; the rest: the height / 2 of its ground
  mov eax, ecx
  sub eax, [D_SXU]
  sar eax, 1
  mov edi, SPK+96
  call sp_put
  ; its rows up in 4s for the tag: q = b / 4 + [D_SXF]
  movzx ecx, word [ebx+10]
  mov eax, [D_SXU]
  sub eax, ecx
  cmp dword [ISZOOM2], 0
  jne sp_zoomed
  add eax, 35
  sar eax, 2
  dec eax
  shl eax, 2
  mov ecx, eax
  mov edi, SPK+112
  call sp_put
  mov eax, ecx
  neg eax
  mov edi, SPK+128
  call sp_put
  ; on the picture as a whole or not at all
  mov eax, [D_SXX]
  test eax, eax
  js sp_ret
  movzx ecx, word [ebx+6]
  add eax, ecx
  cmp eax, SURF_W-8
  jae sp_ret
  movdqa xmm6, [NK+112]
  xor ebp, ebp
sp_row:
  cmp ebp, [D_SXH]
  jae sp_ret
  mov eax, [D_SXY]
  add eax, ebp
  js sp_rn
  cmp eax, [ISZOOM2+4]
  jl sp_rn
  cmp eax, [ISZOOM2+8]
  jge sp_ret
  cmp eax, [CAMY]
  jl sp_rn
  cmp eax, SURF_ROWS
  jae sp_ret
  mov edx, [ebx+12]
  mov esi, [SPRM+edx+ebp*4]
  movzx ecx, si
  movzx edx, ch
  movzx ecx, cl
  test edx, edx
  jz sp_rn
  push ebx
  push edx
  ; the first column's places: esi its map, edx the tags, eax the picture, edi MLIT
  shr esi, 16
  shl esi, 3
  add esi, [ebx+16]
  add esi, SPRM
  shl ecx, 3
  add ecx, [D_SXX]
  mov edx, eax
  imul edx, SURF_W
  add edx, ecx
  mov edi, eax
  sub edi, [CAMY]
  imul edi, SURF_W
  add edi, ecx
  sub edi, [CAMX]
  add edi, MLIT
  lea edx, [TAGS+edx*2]
  imul eax, PITCH
  lea eax, [eax+ecx*2]
  add eax, [SURFPTR]
  pop ecx
sp_px:
  movq xmm0, [esi]
  pxor xmm7, xmm7
  movdqa xmm1, xmm0
  pcmpeqb xmm1, xmm7
  movdqa xmm2, xmm0
  pcmpeqb xmm2, [SPK]
  movdqa xmm3, xmm0
  pand xmm3, [SPK+16]
  pand xmm0, [SPK+32]
  paddusb xmm3, [SPK+112]
  psubusb xmm3, [SPK+128]
  pminub xmm3, [SPK+144]
  pmaxub xmm3, [SPK+48]
  por xmm0, xmm3
  movdqa xmm3, xmm2
  pand xmm3, [SPK+64]
  movdqa xmm7, xmm2
  pandn xmm7, xmm0
  por xmm7, xmm3
  ; (7 is the mark of what is in the air)
  movdqa xmm3, xmm7
  pcmpeqb xmm3, [SPK+160]
  pand xmm3, [SPK+176]
  paddb xmm7, xmm3
  movdqu xmm0, [eax]
  movdqa xmm3, xmm0
  psrlw xmm3, 8
  pxor xmm0, xmm3
  pand xmm0, xmm6
  pxor xmm3, xmm3
  punpcklbw xmm3, xmm7
  por xmm0, xmm3
  movdqa xmm3, xmm1
  punpcklbw xmm3, xmm3
  movdqu xmm7, [edx]
  pand xmm7, xmm3
  pandn xmm3, xmm0
  por xmm3, xmm7
  movdqu [edx], xmm3
  movdqa xmm0, xmm2
  pand xmm0, [SPK+80]
  pandn xmm2, [SPK+96]
  por xmm0, xmm2
  movq xmm3, [edi]
  pand xmm3, xmm1
  pandn xmm1, xmm0
  por xmm1, xmm3
  movq [edi], xmm1
  add esi, 8
  add eax, 16
  add edx, 16
  add edi, 8
  dec ecx
  jnz sp_px
  pop ebx
sp_rn:
  inc ebp
  jmp sp_row
sp_ret:
  ret

; the zoomed-out view: every second row and column, at half the place
sp_zoomed:
  mov [D_SXF], eax
  movzx ecx, word [ebx+6]
  mov eax, [D_SXX]
  sar eax, 1
  js sp_ret
  add ecx, 7
  and ecx, -8
  add eax, ecx
  cmp eax, SURF_W-8
  jae sp_ret
  xor ebp, ebp
sz_row:
  cmp ebp, [D_SXH]
  jae sp_ret
  mov eax, [D_SXY]
  add eax, ebp
  js sz_rn
  cmp eax, [ISZOOM2+4]
  jl sz_rn
  cmp eax, [ISZOOM2+8]
  jge sp_ret
  sar eax, 1
  cmp eax, [CAMY]
  jl sz_rn
  cmp eax, SURF_ROWS
  jae sp_ret
  mov edx, [ebx+12]
  mov esi, [SPRM+edx+ebp*4]
  movzx ecx, si
  movzx edx, ch
  movzx ecx, cl
  shl edx, 2
  jz sz_rn
  push ebx
  push ebp
  push edx
  shr esi, 16
  shl esi, 3
  add esi, [ebx+16]
  add esi, SPRM
  mov edi, [D_SXX]
  sar edi, 1
  lea edi, [edi+ecx*4]
  mov edx, eax
  imul edx, SURF_W
  add edx, edi
  mov ebp, eax
  sub ebp, [CAMY]
  imul ebp, SURF_W
  add ebp, edi
  sub ebp, [CAMX]
  imul eax, PITCH
  add eax, [SURFPTR]
  lea edi, [eax+edi*2]
  pop ecx
sz_px:
  movzx eax, byte [esi]
  test eax, eax
  jz sz_pn
  mov ebx, eax
  cmp eax, 1
  jne @f
  mov ah, [SPK+64]
  mov bl, [SPK+80]
  jmp sz_put
@@:
  and ebx, 0xFC
  add ebx, [D_SXF]
  sub ebx, 4
  sar ebx, 1
  add ebx, 35
  cmp ebx, 4
  jge @f
  mov ebx, 4
@@:
  shr ebx, 2
  cmp ebx, 62
  jbe @f
  mov ebx, 62
@@:
  shl ebx, 2
  and eax, 3
  or eax, ebx
  cmp eax, 7
  jne @f
  add eax, 4
@@:
  mov ah, al
  mov bl, [SPK+96]
sz_put:
  mov al, [edi]
  xor al, [edi+1]
  mov [TAGS+edx*2], ax
  mov [MLIT+ebp], bl
sz_pn:
  add esi, 2
  inc edx
  inc ebp
  add edi, 2
  dec ecx
  jnz sz_px
  pop ebp
  pop ebx
sz_rn:
  add ebp, 2
  jmp sz_row

; eax, 0..255, sixteen times to edi
sp_put:
  test eax, eax
  jns @f
  xor eax, eax
@@:
  cmp eax, 255
  jbe @f
  mov eax, 255
@@:
  imul eax, eax, 0x01010101
  mov [edi], eax
  mov [edi+4], eax
  mov [edi+8], eax
  mov [edi+12], eax
  ret
else
sp_find:
sp_draw:
sp_tree:
sp_dia:
sp_after:
  ret
end if
]]

-- in place of renderMap's calls that draw a tile's top (+0) and its sides (+5, +10: walls, cliffs), by
-- routines of their own (+20: a side under a building): the call, then what it drew is tagged by the colours there. A side's pixel:
-- left or right facing, its rows up from the lower tile's edge; a top under a building with a height
-- map: that building's (tag 0x200, its index in MLIT); another above the lowland: lying flat
-- (tag 0x300), its height / 2 in MLIT. A side's pixels: the height / 2 of the ground at its foot there. +15: how
-- far tile eax's wall stands over its ground (rows of the picture; keeps the others)
T.nightWall = [[
  jmp near wh_top
  jmp near wh_side1
  jmp near wh_side2
  jmp near NIGHT_SPR+25
  jmp near wh_side3
wh_top:
  call TOPDRAW
  cmp dword [D_NON], 0
  je wt_ret
  pushad
if NIGHT_MAPS > 0
  ; the ground of a building found by its height map last frame (renderMap's ebp: the tile) is that
  ; building's, as its pieces are (0x200, its index in MLIT), whatever height it stands at
  mov edx, [esp+8]
  cmp edx, NTILES
  jae wt_nob
  movzx ebx, word [BIDMAP+edx*2]
  lea eax, [ebx-1]
  cmp eax, 1999
  jae wt_nob
  mov eax, ebx
  shl eax, 5
  mov eax, [BREC+eax+R_SEEN]
  test eax, eax
  jz wt_nob
  cmp eax, [D_NDRN]
  jne wt_nob
  ; (only under its walls: its footprint, not a farm's fields)
  imul esi, ebx, 0x32C
  mov ecx, [BUILDINGS+esi+0xF8]
  movzx edi, word [BUILDINGS+esi+0xEE]
  movzx eax, word [BUILDINGS+esi+0xF0]
  cmp ecx, 16
  ja wt_nob
  cmp eax, 384
  ja wt_nob
  lea eax, [eax+eax*2]
  lea eax, [ROWT+eax*4]
wt_in:
  dec ecx
  js wt_nob
  mov ebp, edx
  sub ebp, [eax]
  sub ebp, edi
  add eax, 12
  cmp ebp, [BUILDINGS+esi+0xF8]
  jae wt_in
  mov bh, bl
  mov dword [D_WTK], 0x02000200
  jmp wt_go
wt_nob:
end if
  mov dword [D_WTK], 0x03000300
  ; above the lowland (the flattened view: all at one height)
  mov ebx, [G_LIFT]
  mov eax, [LIFT+8*4]
  add eax, 4
  cmp ebx, eax
  jle wt_x
  cmp dword [FLAT1], 0
  je @f
  cmp dword [FLAT2], 0
  jne wt_x
@@:
  shr ebx, 1
  cmp ebx, 255
  jbe @f
  mov ebx, 255
@@:
  mov bh, bl
wt_go:
  ; drawn as a whole or not at all
  mov eax, [G_Y]
  sub eax, [G_LIFT]
  add eax, [G_DY]
  cmp eax, [ISZOOM2+4]
  jl wt_x
  cmp eax, [ISZOOM2+8]
  jge wt_x
  mov edx, [G_X]
  cmp dword [ISZOOM2], 0
  jne wt_z
  cmp edx, SURF_W-30
  ja wt_x
  mov ebp, [CAMY]
  sub ebp, eax
  jns @f
  xor ebp, ebp
@@:
  ; from row ebp (none above the view: MLIT begins there)
  cmp ebp, 16
  jae wt_x
  lea ecx, [eax+16]
  cmp ecx, SURF_ROWS
  ja wt_x
  imul eax, SURF_W
  add eax, edx
  mov [D_NWO], eax
  mov eax, 0x00FF00FF
  movd xmm5, eax
  pshufd xmm5, xmm5, 0
  movd xmm6, dword [D_WTK]
  pshufd xmm6, xmm6, 0
  movd xmm7, ebx
  pshuflw xmm7, xmm7, 0
wt_row:
  mov ecx, 15
  sub ecx, ebp
  cmp ecx, ebp
  jbe @f
  mov ecx, ebp
@@:
  ; columns 14 - 2m .. 15 + 2m (4m + 2 of them): 8 at a time, the last 8 over the ones before
  mov edi, ebp
  imul edi, SURF_W
  add edi, [D_NWO]
  add edi, 14
  sub edi, ecx
  sub edi, ecx
  mov esi, edi
  mov eax, [CAMY]
  imul eax, SURF_W
  sub esi, eax
  sub esi, [CAMX]
  add esi, MLIT
  lea edi, [edi+edi]
  mov edx, [SURFPTR]
  add edx, edi
  add edi, TAGS
  lea ecx, [ecx*4+2-8]
  test ecx, ecx
  js wt_few
  xor eax, eax
wt_l:
  movdqu xmm0, [edx+eax*2]
  movdqa xmm1, xmm0
  psrlw xmm1, 8
  pxor xmm0, xmm1
  pand xmm0, xmm5
  por xmm0, xmm6
  movdqu [edi+eax*2], xmm0
  movq qword [esi+eax], xmm7
  cmp eax, ecx
  je wt_ln
  add eax, 8
  cmp eax, ecx
  jbe wt_l
  mov eax, ecx
  jmp wt_l
wt_few:
  ; the first and the last rows: 2 or 6
  add ecx, 6
wt_f2:
  movd xmm0, dword [edx+ecx*2]
  movdqa xmm1, xmm0
  psrlw xmm1, 8
  pxor xmm0, xmm1
  pand xmm0, xmm5
  por xmm0, xmm6
  movd dword [edi+ecx*2], xmm0
  mov [esi+ecx], bx
  sub ecx, 2
  jns wt_f2
wt_ln:
  inc ebp
  cmp ebp, 16
  jb wt_row
wt_x:
if SPRITES > 0
  ; its picture's own map, if it has one (a merlon's foot, a rock's)
  call NIGHT_SPR+15
end if
  popad
wt_ret:
  ret
wt_z:
  ; the zoomed-out view: every second row and column, at half the place
  sar edx, 1
  cmp edx, SURF_W-15
  ja wt_x
  mov [D_NWO], edx
  mov ebp, eax
  and ebp, 1
  mov [D_WTY], eax
wt_zr:
  mov eax, [D_WTY]
  add eax, ebp
  sar eax, 1
  cmp eax, [CAMY]
  jl wt_zn
  cmp eax, SURF_ROWS
  jae wt_zn
  mov ecx, 15
  sub ecx, ebp
  cmp ecx, ebp
  jbe @f
  mov ecx, ebp
@@:
  imul eax, SURF_W
  add eax, [D_NWO]
  add eax, 7
  sub eax, ecx
  lea ecx, [ecx*2+1]
  mov esi, eax
  mov edi, [CAMY]
  imul edi, SURF_W
  sub esi, edi
  sub esi, [CAMX]
  add esi, MLIT
  lea edi, [TAGS+eax*2]
  mov edx, [SURFPTR]
  lea edx, [edx+eax*2]
wt_zl:
  movzx eax, word [edx]
  xor al, ah
  mov ah, byte [D_WTK+1]
  mov [edi], ax
  mov [esi], bl
  add edx, 2
  add edi, 2
  inc esi
  dec ecx
  jnz wt_zl
wt_zn:
  add ebp, 2
  cmp ebp, 16
  jb wt_zr
  jmp wt_x

wh_side2:
  push SIDEDRAW2
  jmp wh_side
wh_side3:
  push SIDEDRAWF
  jmp wh_side
wh_side1:
  push SIDEDRAW1
wh_side:
  ; (the routine counts its rows down)
  push dword [G_SIDE]
  call dword [esp+4]
  pop dword [D_WN]
  add esp, 4
  cmp dword [D_NON], 0
  je ws_ret
  pushad
  mov eax, [G_Y]
  sub eax, [G_LIFT]
  add eax, [G_DY]
  add eax, 9
  mov [D_WTY], eax
  mov ecx, [G_LIFT]
  sub ecx, [D_WN]
  inc ecx
  jns @f
  xor ecx, ecx
@@:
  mov [D_WTF], ecx
  shr ecx, 1
  cmp ecx, 255
  jbe @f
  mov ecx, 255
@@:
  mov ch, cl
  mov [D_WTB], ecx
  mov dword [D_WTE], 0
  call ws_front
  mov eax, [D_WTY]
  mov ecx, [CAMY]
  imul ecx, SURF_W
  add ecx, [CAMX]
  mov [D_WTM], ecx
  mov ebp, [ISZOOM2+4]
  sub ebp, eax
  jns @f
  xor ebp, ebp
@@:
  mov ecx, [ISZOOM2+8]
  sub ecx, eax
  cmp ecx, [D_WN]
  jle @f
  mov ecx, [D_WN]
@@:
  mov [D_WTE], ecx
  ; the columns drawn (pairs): all, the right half, the left half, the middle
  mov eax, [G_COLS]
  and eax, 3
  mov al, [ws_c+eax]
  mov [D_WTC], al
  mov eax, [G_COLS]
  and eax, 3
  mov al, [ws_d+eax]
  mov [D_WTC+1], al
  mov eax, [G_X]
  cmp dword [ISZOOM2], 0
  je @f
  sar eax, 1
@@:
  cmp eax, SURF_W-30
  ja ws_x
  mov [D_WTX], eax
ws_row:
  cmp ebp, [D_WTE]
  jge ws_x
  ; its tags, of the left and the right half: the rows up from the ground before each
  mov edx, [D_WTY]
  add edx, ebp
  cmp dword [D_WN], 14
  jg ws_high
  ; a low step: sloping ground, each row as high as it is drawn
  mov ecx, [D_WN]
  dec ecx
  sub ecx, ebp
  add ecx, [D_WTF]
  shr ecx, 1
  cmp ecx, 255
  jbe @f
  mov ecx, 255
@@:
  mov ch, cl
  mov [D_WML], ecx
  mov [D_WMR], ecx
  mov dword [D_WGL], 0x0300
  mov dword [D_WGR], 0x0300
  jmp ws_put
ws_high:
  xor esi, esi
ws_half:
  mov ebx, [D_WN]
  dec ebx
  sub ebx, ebp
  add ebx, [D_WXF+esi*4]
  cmp dword [ISZOOM2], 0
  je @f
  sar ebx, 1
@@:
  add ebx, 35
  sar ebx, 2
  cmp ebx, 1
  jge @f
  mov ebx, 1
@@:
  mov ecx, [D_WTF]
  sub ecx, [D_WXF+esi*4]
  jns @f
  xor ecx, ecx
@@:
  shr ecx, 1
  cmp ecx, 255
  jbe @f
  mov ecx, 255
@@:
  mov ch, cl
  shl ebx, 10
  lea eax, [esi+1]
  shl eax, 8
  or ebx, eax
  cmp ebx, 63 shl 10
  jb @f
  ; further up its foot than a tag can tell: no light of the ground's gets there, and one up on this
  ; wall would seem to stand before it (0x200 with an index no building found by its map has: dark)
  mov ecx, 0xFFFF
  mov ebx, 0x0200
@@:
  mov [D_WGL+esi*4], ebx
  mov [D_WML+esi*4], ecx
  inc esi
  cmp esi, 2
  jb ws_half
ws_put:
  movzx ecx, byte [D_WTC]
  cmp dword [ISZOOM2], 0
  jne ws_zr
  cmp edx, SURF_ROWS-8
  jae ws_n
  ; this row's place, then each pair c, 7 rows lower at the middle
  imul edx, SURF_W*2
  mov eax, [D_WTX]
  lea edx, [edx+eax*2]
  push ecx
  push ebp
  mov ebp, [SURFPTR]
  mov eax, 0x00FF00FF
  movd xmm5, eax
  ; the left half's pairs, the middle one (left, right), the right half's
  cmp ecx, 7
  jae ws_mid
  movd xmm6, dword [D_WGL]
  pshuflw xmm6, xmm6, 0
  mov edi, [D_WML]
ws_l:
  mov esi, [ws_o+ecx*4]
  add esi, edx
  movd xmm0, dword [ebp+esi]
  movdqa xmm1, xmm0
  psrlw xmm1, 8
  pxor xmm0, xmm1
  pand xmm0, xmm5
  por xmm0, xmm6
  movd dword [TAGS+esi], xmm0
  shr esi, 1
  sub esi, [D_WTM]
  js @f
  mov [MLIT+esi], di
@@:
  inc ecx
  cmp ecx, 7
  jb ws_l
ws_mid:
  movd xmm6, dword [D_WGL]
  pinsrw xmm6, word [D_WGR], 1
  mov edi, [D_WML]
  mov eax, [D_WMR]
  and edi, 0xFF
  and eax, 0xFF00
  or edi, eax
  lea esi, [edx+SURF_W*14+28]
  movd xmm0, dword [ebp+esi]
  movdqa xmm1, xmm0
  psrlw xmm1, 8
  pxor xmm0, xmm1
  pand xmm0, xmm5
  por xmm0, xmm6
  movd dword [TAGS+esi], xmm0
  shr esi, 1
  sub esi, [D_WTM]
  js @f
  mov [MLIT+esi], di
@@:
  inc ecx
  cmp cl, [D_WTC+1]
  ja ws_end
  movd xmm6, dword [D_WGR]
  pshuflw xmm6, xmm6, 0
  mov edi, [D_WMR]
ws_r:
  mov esi, [ws_o+ecx*4]
  add esi, edx
  movd xmm0, dword [ebp+esi]
  movdqa xmm1, xmm0
  psrlw xmm1, 8
  pxor xmm0, xmm1
  pand xmm0, xmm5
  por xmm0, xmm6
  movd dword [TAGS+esi], xmm0
  shr esi, 1
  sub esi, [D_WTM]
  js @f
  mov [MLIT+esi], di
@@:
  inc ecx
  cmp cl, [D_WTC+1]
  jbe ws_r
ws_end:
  pop ebp
  pop ecx
  cmp dword [D_WN], 14
  jle ws_n
  ; a tile of a straight wall leaves one column of the next one's other side open: as this side
  test ecx, ecx
  jnz @f
  movzx eax, byte [TAGS+edx-1]
  cmp eax, 4
  jb @f
  and eax, 3
  cmp eax, 2
  jne @f
  xor byte [TAGS+edx-1], 3
@@:
  cmp byte [D_WTC+1], 14
  jne ws_n
  movzx eax, byte [TAGS+edx+56+5]
  cmp eax, 4
  jb ws_n
  and eax, 3
  cmp eax, 1
  jne ws_n
  xor byte [TAGS+edx+56+5], 3
  jmp ws_n
ws_zr:
  ; the zoomed-out view: the pairs whose rows are even, one pixel each
  mov esi, ecx
  xor esi, edx
  and esi, 1
  add ecx, esi
ws_zl:
  cmp cl, [D_WTC+1]
  ja ws_n
  mov esi, ecx
  cmp esi, 7
  jbe @f
  neg esi
  add esi, 14
@@:
  add esi, edx
  shr esi, 1
  cmp esi, SURF_ROWS
  jae ws_zn
  imul esi, SURF_W
  add esi, [D_WTX]
  add esi, ecx
  mov eax, [SURFPTR]
  movzx eax, word [eax+esi*2]
  xor al, ah
  cmp ecx, 7
  seta bl
  movzx ebx, bl
  mov ah, [D_WGL+ebx*4+1]
  mov [TAGS+esi*2], ax
  mov edi, esi
  sub edi, [D_WTM]
  js @f
  mov al, [D_WML+ebx*4]
  mov [MLIT+edi], al
@@:
  cmp ecx, 14
  jne ws_zn
  movzx eax, byte [TAGS+esi*2+3]
  cmp eax, 4
  jb ws_zn
  and eax, 3
  cmp eax, 1
  jne ws_zn
  xor byte [TAGS+esi*2+3], 3
ws_zn:
  add ecx, 2
  jmp ws_zl
ws_n:
  inc ebp
  jmp ws_row
ws_x:
  popad
ws_ret:
  ret

; the tiles before the wall's left and right side (its tile in ebp of renderMap's: [esp+4+8]): how far
; their own ground lies under the side's lowest row (rows; less than 0: over it) -> [D_WXF]; what
; stands on them is no ground
ws_front:
  xor eax, eax
  mov [D_WXF], eax
  mov [D_WXF+4], eax
  mov ebx, [esp+4+8]
  cmp dword [D_WN], 14
  jle wf_ret
  cmp dword [D_NFLAT], 0
  jne wf_ret
  cmp ebx, NTILES
  jae wf_ret
  ; its row of the map
  mov esi, 200
  mov edi, 100
wf_find:
  lea ecx, [esi+esi*2]
  lea ecx, [ROWT+ecx*4]
  mov eax, ebx
  sub eax, [ecx]
  cmp eax, [ecx+4]
  jl wf_up
  cmp eax, [ecx+8]
  jle wf_at
  add esi, edi
  jmp wf_half
wf_up:
  sub esi, edi
wf_half:
  cmp edi, 1
  jbe wf_last
  inc edi
  shr edi, 1
  jmp wf_ok
wf_last:
  inc dword [D_WTE]
  cmp dword [D_WTE], 4
  ja wf_ret
wf_ok:
  cmp esi, 400
  jb wf_find
  ret
wf_at:
  mov [D_WTX], eax
  ; the step to the tile lower left and lower right in the view, from (1, 0) and (0, 1) on the screen
  xor edi, edi
wf_step:
  mov ecx, [D_NKXS]
  mov edx, [D_NKYS]
  test edi, edi
  jnz @f
  add ecx, [D_NKXD]
  add edx, [D_NKYD]
  jmp wf_dir
@@:
  sub ecx, [D_NKXD]
  sub edx, [D_NKYD]
wf_dir:
  mov eax, 1
  test edx, edx
  jns @f
  neg eax
  neg ecx
@@:
  ; ecx < 0: to the left
  shr ecx, 31
  xor ecx, 1
  mov edx, eax
  test edi, edi
  jz @f
  ; along y
  add edx, esi
  mov eax, [D_WTX]
  jmp wf_tile
@@:
  mov edx, esi
  add eax, [D_WTX]
wf_tile:
  cmp edx, 400
  jae wf_n
  lea edx, [edx+edx*2]
  lea edx, [ROWT+edx*4]
  cmp eax, [edx+4]
  jl wf_n
  cmp eax, [edx+8]
  jg wf_n
  add eax, [edx]
  movzx eax, byte [HEIGHTS+eax]
  mov edx, [D_WTF]
  sub edx, [LIFT+eax*4]
  mov [D_WXF+ecx*4], edx
wf_n:
  inc edi
  cmp edi, 2
  jb wf_step
wf_ret:
  ret
ws_c db 0, 7, 0, 7
ws_d db 14, 14, 7, 7
align 4
ws_o dd 0, SURF_W*2+4, SURF_W*4+8, SURF_W*6+12, SURF_W*8+16, SURF_W*10+20, SURF_W*12+24, SURF_W*14+28
  dd SURF_W*12+32, SURF_W*10+36, SURF_W*8+40, SURF_W*6+44, SURF_W*4+48, SURF_W*2+52, 56
]]

-- a Map Render layer (the map picture as the game drew it): OBJ, a byte a picture pixel, gets the
-- tag's facing << 6 | q where the pixel still has the tagged colour, else 0
T.nightLayer = [[
  cmp dword [D_NON], 0
  je nl_off
  pushad
  ; how far a height lifts what stands there: the game's table for 0..255, carried on to 767 (the lookout
  ; tower's top is 296 over its ground); before anything looks a place up by it
  cld
  mov esi, LIFT
  mov edi, LIFTX
  mov ecx, 256
  rep movsd
  mov eax, [LIFT+255*4]
  mov edx, eax
  sub edx, [LIFT+254*4]
  mov ecx, 512
@@:
  add eax, edx
  stosd
  dec ecx
  jnz @b
  popad
  cmp dword [D_NTAGD], 0
  je nl_ret
  mov dword [D_NTAGD], 0
  mov dword [D_SLF], 1
  inc dword [D_NDRN]
  push eax
  mov eax, [D_FLYT]
  mov [D_FLYN], eax
  mov dword [D_FLYT], 0
  ; the view it was drawn from, as T.screen reckons it
  mov eax, [VIEWX]
  add eax, 150
  mov [D_NVX], eax
  mov eax, [VIEWY]
  add eax, 16
  mov [D_NVY], eax
  mov dword [D_NVK], 1
  cmp dword [ZOOMOUT], 0
  je @f
  add dword [D_NVX], 150
  add dword [D_NVY], 16
@@:
  pop eax
  ; the tile pieces' heights this frame become the rays' (the next frame's start from none)
  push eax
  push ecx
  push edi
  mov eax, [D_TOHW]
  mov edi, [D_TOHR]
  mov [D_TOHR], eax
  mov [D_TOHW], edi
  mov ecx, (NTILES+3)/4
  xor eax, eax
  cld
  rep stosd
  pop edi
  pop ecx
  pop eax
  mov edi, [SURFPTR]
  test edi, edi
  jz nl_off
  mov eax, [SCALE]
  mov [D_NLSC], eax
  ; the flattened view as renderMap tests it (both flags), right after it drew the map
  xor eax, eax
  cmp dword [FLAT1], 0
  je @f
  cmp dword [FLAT2], 0
  je @f
  inc eax
@@:
  mov [D_NFLAT], eax
  mov eax, [D_PW]
  mul dword [SCALE]
  shrd eax, edx, 16
  add eax, 1
  mov ecx, SURF_W
  sub ecx, [CAMX]
  cmp eax, ecx
  jbe @f
  mov eax, ecx
@@:
  cmp eax, 8
  jl nl_off
  mov [D_NLW], eax
  mov eax, [D_PH]
  mul dword [SCALE]
  shrd eax, edx, 16
  add eax, 1
  mov ecx, SURF_ROWS - 1
  sub ecx, [CAMY]
  cmp eax, ecx
  jbe @f
  mov eax, ecx
@@:
  cmp eax, 1
  jl nl_off
  mov [D_NLH], eax
  movdqa xmm7, [NK+112]
  pxor xmm6, xmm6
  xor ebp, ebp
nl_row:
  cmp ebp, [D_NLH]
  jae nl_done
  mov eax, [CAMY]
  add eax, ebp
  mov esi, eax
  imul esi, PITCH
  add esi, [SURFPTR]
  mov edx, [CAMX]
  lea esi, [esi+edx*2]
  imul eax, SURF_W
  add eax, edx
  lea ebx, [TAGS+eax*2]
  mov edi, ebp
  imul edi, SURF_W
  add edi, OBJ
  mov ecx, [D_NLW]
  add ecx, 7
  shr ecx, 3
nl_eight:
  prefetcht0 [ebx+SURF_W*2]
  movdqu xmm2, [ebx]
  pxor xmm3, xmm3
  pcmpeqb xmm3, xmm2
  pmovmskb eax, xmm3
  cmp eax, 0xFFFF
  jne nl_tags
  ; no tag here: nothing to compare or to clear
  movq qword [edi], xmm6
  jmp nl_next
nl_tags:
  prefetcht0 [esi+PITCH]
  movdqu xmm0, [esi]
  movdqa xmm1, xmm0
  psrlw xmm1, 8
  pxor xmm1, xmm0
  pand xmm1, xmm7
  ; read once: the next drawn frame tags what it draws anew (no old tag matching by chance)
  movdqu [ebx], xmm6
  movdqa xmm3, xmm2
  pand xmm3, xmm7
  pcmpeqw xmm3, xmm1
  movdqa xmm4, xmm2
  psrlw xmm4, 2
  pand xmm4, [NK+272]
  psrlw xmm2, 10
  por xmm2, xmm4
  pand xmm2, xmm3
  packuswb xmm2, xmm2
  movq qword [edi], xmm2
nl_next:
  add esi, 16
  add ebx, 16
  add edi, 8
  dec ecx
  jnz nl_eight
  inc ebp
  jmp nl_row
nl_done:
if NIGHT_MAPS > 0
  call NIGHT_DLAY
end if
  ret
nl_off:
  mov dword [D_NLW], 0
nl_ret:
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

-- The editor's weather test panel, or in a match the night button (editor.lua): its picture [D_EDPIC]
-- ([D_EDW] x [D_EDH], a dword
-- a pixel: the colour in the screen's format, its strength 0..32 in bits 16..23) at the top right
-- of the map area, blended in (not while Tab hides the game's menu); its place is kept in [D_EDX],
-- [D_EDY] for the clicks (which only its right [D_EDCW] pixels take), [D_EDSEEN] = 1 while it is
-- shown. In a match it shows only on the match's own screens (SCREENID) with no dialog open (MODAL).
-- Without the WindowProc chain (NOPROC) a click that starts on it is taken here, the game sees it too.
T.panel = [[
  ; shown this frame (the clicks go to it only then)
  mov dword [D_EDSEEN], 0
  cmp dword [D_EDON], 0
  je pn_ret
  ; hidden with the game's menu (Tab)
  cmp dword [HUDFLAG], 2
  je pn_ret
  cmp dword [GAMEMODE], 1
  je pn_shown
if BUTTON > 0
  cmp dword [SCREENID], 0xE
  je @f
  cmp dword [SCREENID], 0x10
  jne pn_ret
@@:
  cmp dword [MODAL], -1
  jne pn_ret
else
  jmp pn_ret
end if
pn_shown:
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
  sub ecx, [D_EDW]
  add ecx, [D_EDCW]
  cmp ecx, [D_EDCW]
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
-- a left button press over the editor's test panel or the night button is kept for lua ([D_EDHIT] = its row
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
  cmp dword [D_EDON], 0
  je wp_pass
  cmp dword [GAMEMODE], 1
  je wp_shown
if BUTTON > 0
  ; a match: only on its own screens, with no dialog open
  cmp dword [SCREENID], 0xE
  je @f
  cmp dword [SCREENID], 0x10
  jne wp_pass
@@:
  cmp dword [MODAL], -1
  jne wp_pass
else
  jmp wp_pass
end if
wp_shown:
  mov ecx, [MOUSE+0x10]
  sub ecx, [D_EDX]
  sub ecx, [D_EDW]
  add ecx, [D_EDCW]
  cmp ecx, [D_EDCW]
  jae wp_pass
  mov ecx, [MOUSE+0x14]
  sub ecx, [D_EDY]
  cmp ecx, [D_EDH]
  jae wp_pass
  inc ecx
  mov [D_EDHIT], ecx
  mov dword [D_EDHELD], 1
  ; (lua answers it in the next frame)
  mov dword [D_NEXT], 0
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

-- Flags follow the wind. Jumped to from renderGM's animation branch (its `cmp esi, 2; jne` at
-- +0x5C): esi the gm's type, eax the picture, edx its data, ecx the texture renderer, [esp] its
-- saved esi, [esp+8] the gm, +0xC picture, +0x10 x, +0x14 y. Flags (gm 76 and 189) stream to the
-- right of their pole in every picture; with the wind from the right they are drawn, then their
-- pixels are mirrored round the pole (the leftmost column they drew) over the saved background.
T.flagFlip = [[
use32
  cmp esi, 2
  jne RG_NOTANIM
  mov esi, [D_WIND]
  cmp esi, -200
  jge @f
  mov dword [D_FFLIP], 1
@@:
  cmp esi, 200
  jle @f
  mov dword [D_FFLIP], 0
@@:
  mov esi, [esp+8]
  cmp esi, 76
  je ff_flag
  cmp esi, 189
  je ff_flag
ff_back:
  jmp RG_ANIM
ff_flag:
  cmp dword [D_FFLIP], 0
  je ff_back
  cmp dword [ISZOOM2], 0
  jne @f
  cmp dword [ecx+4], 0
  je ff_back
@@:
  pushad
  mov [D_FDATA], edx
  mov [D_FCORE], ecx
  shl eax, 4
  movsx ecx, word [eax+HDR]
  mov [D_FW], ecx
  movsx ecx, word [eax+HDR+2]
  mov [D_FH], ecx
  mov eax, [esp+48]
  mov [D_FX], eax
  mov eax, [esp+52]
  mov [D_FY], eax
  ; the rect it draws to: half size and place zoomed out
  mov eax, [D_FX]
  mov ebx, [D_FY]
  mov ecx, [D_FW]
  mov edx, [D_FH]
  cmp dword [ISZOOM2], 0
  je @f
  test eax, eax
  js ff_plain
  sar eax, 1
  sar ebx, 1
  shr ecx, 1
  inc ecx
  shr edx, 1
  inc edx
@@:
  ; the saved rect reaches half its width left of it (the mirrored cloth)
  mov esi, ecx
  shr esi, 1
  add ecx, eax
  sub eax, esi
  jns @f
  xor eax, eax
@@:
  cmp ecx, SURF_W
  jle @f
  mov ecx, SURF_W
@@:
  sub ecx, eax
  jle ff_plain
  cmp ecx, 240
  jg ff_plain
  add edx, ebx
  test ebx, ebx
  jns @f
  xor ebx, ebx
@@:
  cmp edx, SURF_ROWS
  jle @f
  mov edx, SURF_ROWS
@@:
  sub edx, ebx
  jle ff_plain
  cmp edx, 160
  jg ff_plain
  mov [D_FXS], eax
  mov [D_FYS], ebx
  mov [D_FWS], ecx
  mov [D_FHS], edx
  ; save the background
  call ff_rowaddr
  mov edi, FBUF
  mov ebp, [D_FHS]
ff_save:
  mov esi, eax
  mov ecx, [D_FWS]
  rep movsw
  add eax, 0x1FB0
  dec ebp
  jnz ff_save
  ; draw it as the game does
  push dword [D_FDATA]
  push dword [D_FH]
  push dword [D_FW]
  push dword [D_FY]
  push dword [D_FX]
  mov ecx, [D_FCORE]
  call ANIM
  ; its leftmost drawn column (the pole) and the pole's width in its lowest drawn row
  call ff_rowaddr
  mov esi, FBUF
  mov dword [D_FL], 0x7FFFFFFF
  mov dword [D_FPW], 0
  mov ebp, [D_FHS]
ff_scan:
  xor ecx, ecx
  xor edx, edx
@@:
  mov bx, [eax+ecx*2]
  cmp bx, [esi+ecx*2]
  je ff_s1
  inc edx
  cmp ecx, [D_FL]
  jge ff_s1
  mov [D_FL], ecx
ff_s1:
  inc ecx
  cmp ecx, [D_FWS]
  jb @b
  test edx, edx
  jz @f
  mov [D_FPW], edx
@@:
  mov ecx, [D_FWS]
  lea esi, [esi+ecx*2]
  add eax, 0x1FB0
  dec ebp
  jnz ff_scan
  cmp dword [D_FPW], 0
  je ff_done
  cmp dword [D_FPW], 3
  jle @f
  mov dword [D_FPW], 3
@@:
  ; the mirror: column c goes to 2L + pw - 1 - c
  mov ebx, [D_FL]
  add ebx, ebx
  add ebx, [D_FPW]
  dec ebx
  call ff_rowaddr
  mov esi, FBUF
  mov ebp, [D_FHS]
ff_row:
  ; the row as drawn to FROWB, the background back
  push esi
  mov edi, FROWB
  push eax
  mov esi, eax
  mov ecx, [D_FWS]
  rep movsw
  pop eax
  pop esi
  push esi
  mov edi, eax
  mov ecx, [D_FWS]
  rep movsw
  pop esi
  xor ecx, ecx
ff_px:
  mov dx, [FROWB+ecx*2]
  cmp dx, [esi+ecx*2]
  je ff_p1
  mov edi, ebx
  sub edi, ecx
  js ff_p1
  cmp edi, [D_FWS]
  jge ff_p1
  mov [eax+edi*2], dx
ff_p1:
  inc ecx
  cmp ecx, [D_FWS]
  jb ff_px
  mov ecx, [D_FWS]
  lea esi, [esi+ecx*2]
  add eax, 0x1FB0
  dec ebp
  jnz ff_row
ff_done:
  popad
  pop esi
  ret 0x10
ff_plain:
  popad
  jmp RG_ANIM
; eax = the saved rect's first pixel on the map surface
ff_rowaddr:
  mov eax, [D_FYS]
  imul eax, 0x1FB0
  add eax, [MAPSURF]
  mov ecx, [D_FXS]
  lea eax, [eax+ecx*2]
  ret
]]

-- Buildings with a height map (night.models): lit in 3D. A pack ships one file of models (see the
-- README), copied to memory as it is: a building's picture, cut into small patches that share a
-- place and a facing. Made for whole castles: T.depthLayer finds the mapped buildings on the
-- picture the game drew, and which of their pixels show (a pixel of the picture's own colour: what
-- stands in front has another), eight pixels at a step; those take their light (MLIT, OBJ = 0xFF)
-- from the building's kept light picture, worked out anew every fourth frame, patch by patch, from
-- the last frame's lights (distance, facing, walls and buildings between). T.depthLight puts the
-- buildings' own lights on the ground, T.nightApply takes the pixels' light from MLIT, and
-- T.depthGlow draws the flames and lit windows over the darkened picture.
T.DEPTH = { NINST = 0, NL = 4, KIND = 8, OWN = 12, BI = 16, BP = 20, CX = 24, CY = 28, BH = 32, Z = 36, RX = 40,
  RY = 44, SX = 48, SY = 52, BEST = 60, BDX = 64, BDY = 68, TDX = 72, TDY = 76, SEEK = 80, LVL = 84,
  HEAD = 88, FRAME = 92, NG = 96, REC = 100, LAY = 104, LIT = 108, PX = 112, PY = 116, L = 120, GS = 124,
  DX = 128, DY = 132, LZ = 136, LV = 140, LB = 144, TX = 148, TY = 152, VX = 156, VY = 160, NS = 164, LIM = 168,
  HM = 172, DUE = 176, MOD = 180, ROW = 184, KB = 188, KS = 192, K32 = 196, K16 = 200, KT = 204, KZ = 208,
  OFF = 212, CO = 228, IN = 232, WX = 236, WY = 240, NVAL = 244, TRIED = 248, K = 252, MASK = 0x100, I = 0x110,
  FR = 0x114, OVV = 0x120, NONE = 0x130, OVM = 0x140, OVB = 0x144, OVF = 0x148, OV2 = 0x14C, OVC = 0x150, OVX = 0x154, OVY = 0x158,
  OVW = 0x15C, OVH = 0x160, STY = 0x164, DU0 = 0x168, OVS = 0x16C, PIC = 0x170, OVP = 0x174, SC = 0x178, BSC = 0x17C, BMD = 0x180, OVI = 0x184, KNOWN = 0x188,
  V80 = 0x190, IDX = 0x1A0, LOOSE = 0x1B0, OVQ = 0x1C0, QX = 0x1D0, QY = 0x1D4, QN = 0x1D8, TA = 0x1DC, V = 0x200, C = 0x300 }
T.DEPTH_SIZE = 0x400
-- a model record (as in the file), how many buildings' own lights reach the ground at once, the
-- lights and the glowing pixels a frame, the kept light pictures' memory (a power of two)
T.MODEL_HEAD = 32
T.MODEL_SIZE, T.INST_MAX, T.LIGHT_MAX, T.GLOW_MAX, T.POOL = 208, 512, 4096, 65536, 0x800000
-- a model's fields (MO_; its three layouts' LY_: the normal view, the zoomed-out one on even and on
-- odd rows), a building's (R_: 32 bytes each), an own light in view's (IN_: 32 bytes)
T.DEPTH_NAMES = {
  MO_TYPE = 0, MO_STYLE = 4, MO_SIZE = 8, MO_TH = 12, MO_FLAGS = 16, MO_NS4 = 20, MO_SURF = 24, MO_BAKE = 28,
  MO_LIGHTS = 32, MO_HALF = 36, MO_NEXT = 40, MO_NF = 44, MO_NLIT = 48, MO_OX = 52, MO_OY = 56, MO_W = 60,
  MO_L0 = 64, MO_L1 = 112, MO_L2 = 160,
  LY_H = 0, LY_NC = 4, LY_ROWS = 8, LY_PIX = 12, LY_IDX = 16, LY_SAMP = 20, LY_NG = 24, LY_GPX = 28, LY_GCOL = 32,
  R_SEEN = 0, R_POS = 4, R_KEY = 8, R_LVL = 12, R_TRY = 16, R_DX = 20, R_DY = 24, R_Z = 28,
  IN_MOD = 0, IN_BI = 4, IN_CX = 8, IN_CY = 12, IN_BH = 16, IN_LVL = 20,
}
-- the record's fields that are places in the file
T.MODEL_PLACES = { 24, 28, 32, 72, 76, 80, 84, 92, 96, 120, 124, 128, 132, 140, 144, 168, 172, 176, 180, 188, 192 }

-- a light the night puts on the map (T.nightPut: place, height, radius ecx, strength ebx; [M_KIND]
-- 1 for a fire, [M_OWN] the mapped building it hangs on + 1), kept for the buildings with a height map
T.depthRec = [[
  push eax
  push edx
  mov eax, [M_NL]
  cmp eax, LIGHT_MAX
  jae dr_out
  inc dword [M_NL]
  shl eax, 5
  add eax, LIGHTS
  mov edx, [D_NMX]
  mov [eax], edx
  mov edx, [D_NMY]
  mov [eax+4], edx
  mov edx, [D_NHL]
  mov [eax+8], edx
  mov [eax+12], ecx
  mov [eax+16], ebx
  mov edx, [M_KIND]
  mov [eax+20], edx
  mov edx, [M_OWN]
  mov [eax+24], edx
dr_out:
  pop edx
  pop eax
  ret
]]

-- of T.depthLayer (a script of its own: the assembler's room): a building's light where it shows, +5 its flames
T.depthCover = [[
  jmp near dl_cover
  jmp near dl_glow

; its pixels that show: OBJ 0xFF, their light to MLIT
dl_cover:
  push ebx
  movdqa xmm7, [M_MASK]
  mov dword [M_ROW], 0
dc_row:
  mov esi, [M_LAY]
  mov eax, [M_ROW]
  cmp eax, [esi+LY_H]
  jae dc_done
  inc dword [M_ROW]
  mov edx, [esi+LY_ROWS]
  lea edx, [edx+eax*8]
  add eax, [M_PY]
  cmp eax, [D_NLH]
  jae dc_row
  movzx ecx, word [edx+2]
  test ecx, ecx
  jz dc_row
  mov ebp, [edx+4]
  movzx edi, word [edx]
  shl edi, 3
  add edi, [M_PX]
  ; the part of the row in view, in steps of eight pixels
dc_clip:
  cmp edi, -8
  jg @f
  add edi, 8
  inc ebp
  dec ecx
  jnz dc_clip
  jmp dc_row
@@:
  test edi, edi
  jns @f
  cmp dword [CAMX], 8
  jae @f
  add edi, 8
  inc ebp
  dec ecx
  jz dc_row
@@:
  mov edx, [D_NLW]
  sub edx, edi
  jle dc_row
  add edx, 7
  shr edx, 3
  cmp ecx, edx
  jbe @f
  mov ecx, edx
@@:
  mov edx, eax
  add edx, [CAMY]
  imul edx, PITCH
  add edx, [SURFPTR]
  mov ebx, edi
  add ebx, [CAMX]
  lea edx, [edx+ebx*2]
  imul eax, SURF_W
  lea edi, [edi+eax+OBJ]
  mov ebx, ebp
  shl ebx, 4
  add ebx, [esi+LY_PIX]
  shl ebp, 3
  add ebp, [M_LIT]
  cmp dword [M_OVM], 0
  jne dc_o
dc_l:
  ; (the row below comes from memory meanwhile)
  prefetcht0 [edx+PITCH]
  prefetcht0 [edi+SURF_W]
  prefetcht0 [edi+MLIT-OBJ+SURF_W]
  movdqu xmm0, [edx]
  pand xmm0, xmm7
  pcmpeqw xmm0, [ebx]
  ; the marked ones that are this building's, whatever drew them
  movq xmm1, qword [edi]
  movq xmm2, qword [edi+MLIT-OBJ]
  movdqa xmm3, [ebx]
  pcmpeqw xmm3, [M_NONE]
  packsswb xmm3, xmm3
  movdqa xmm4, xmm1
  pcmpeqb xmm4, [M_V80]
  movdqa xmm5, xmm2
  pcmpeqb xmm5, [M_IDX]
  pand xmm4, xmm5
  pandn xmm3, xmm4
  ; its colours besides: where nothing is marked and a neighbour has its colour too; all of them the
  ; first time it is seen
  movdqa xmm4, xmm0
  pslldq xmm4, 2
  movdqa xmm5, xmm0
  psrldq xmm5, 2
  por xmm4, xmm5
  pxor xmm5, xmm5
  pcmpeqb xmm5, xmm1
  punpcklbw xmm5, xmm5
  pand xmm4, xmm5
  por xmm4, [M_LOOSE]
  pand xmm0, xmm4
  packsswb xmm0, xmm0
  por xmm0, xmm3
  pmovmskb eax, xmm0
  test al, al
  jz @f
  por xmm1, xmm0
  movq qword [edi], xmm1
  movq xmm3, qword [ebp]
  pand xmm3, xmm0
  pandn xmm0, xmm2
  por xmm0, xmm3
  movq qword [edi+MLIT-OBJ], xmm0
@@:
  add edx, 16
  add ebx, 16
  add edi, 8
  add ebp, 8
  dec ecx
  jnz dc_l
  jmp dc_row
dc_o:
  movq xmm0, qword [edi]
  pcmpeqb xmm0, [M_OVV]
  movq xmm2, qword [edi+MLIT-OBJ]
  pcmpeqb xmm2, [M_IDX]
  pand xmm0, xmm2
  movdqa xmm1, [ebx]
  pcmpeqw xmm1, [M_NONE]
  packsswb xmm1, xmm1
  pandn xmm1, xmm0
  pmovmskb eax, xmm1
  test al, al
  jz @f
  movq xmm0, qword [edi]
  por xmm0, xmm1
  movq qword [edi], xmm0
  movq xmm2, qword [edi+MLIT-OBJ]
  movq xmm3, qword [ebp]
  pand xmm3, xmm1
  pandn xmm1, xmm2
  por xmm1, xmm3
  movq qword [edi+MLIT-OBJ], xmm1
@@:
  add ebx, 16
  add edi, 8
  add ebp, 8
  dec ecx
  jnz dc_o
  jmp dc_row
dc_done:
  pop ebx
  ret

; its flames and lit windows: where the building shows, noted for T.depthGlow (coming up and going
; out see-through)
dy_over:
  mov edx, [M_CO]
  jmp dy_on
dl_glow:
  cmp dword [M_LVL], 0
  je dy_ret
  push ebx
  mov esi, [M_LAY]
  mov ecx, [esi+LY_NG]
  test ecx, ecx
  jz dy_x
  ; the frame: eight a second, each building at its own
  mov eax, [D_CLK]
  shr eax, 7
  add eax, [M_BI]
  xor edx, edx
  div dword [ebx+MO_NF]
  imul edx, ecx
  mov ebx, [esi+LY_GCOL]
  lea ebx, [ebx+edx*4]
  mov esi, [esi+LY_GPX]
  mov edi, [M_NG]
  shl edi, 3
  add edi, GLIST
dy_l:
  ; its colour this frame: 5-6-5 << 16 | 5-5-5, bit 15 half over what is there; all ones: none
  mov ebp, [ebx]
  cmp ebp, -1
  je dy_n
  movzx eax, word [esi]
  movzx edx, word [esi+2]
  and edx, 0x7FFF
  add eax, [M_PX]
  add edx, [M_PY]
  cmp eax, [D_NLW]
  jae dy_n
  cmp edx, [D_NLH]
  jae dy_n
  and ebp, 0x8000
  or ebp, eax
  mov [edi], bp
  mov [edi+2], dx
  ; bit 15 of its row: it hangs free, so people behind it do not hide it (OBJ 0x3F, 0x7F, 0xBF)
  test byte [esi+3], 0x80
  jz @f
  mov ebp, edx
  imul ebp, SURF_W
  movzx ebp, byte [OBJ+ebp+eax]
  inc ebp
  test ebp, 0x3F
  jnz @f
  cmp ebp, 0x100
  jne dy_over
@@:
  add eax, [CAMX]
  add edx, [CAMY]
  imul edx, PITCH
  add edx, [SURFPTR]
  movzx eax, word [edx+eax*2]
  and eax, [M_MASK]
  mov edx, [M_CO]
  cmp ax, [esi+edx]
  jne dy_n
dy_on:
  cmp dword [M_NG], GLOW_MAX
  jae dy_x
  mov eax, [ebx]
  cmp edx, 6
  jne @f
  shr eax, 16
  jmp dy_c
@@:
  and eax, 0x7FFF
dy_c:
  ; how far it is up (0..32) << 16
  mov edx, [M_LVL]
  add edx, 7
  shr edx, 3
  shl edx, 16
  or eax, edx
  mov [edi+4], eax
  add edi, 8
  inc dword [M_NG]
dy_n:
  add esi, 8
  add ebx, 4
  dec ecx
  jnz dy_l
dy_x:
  pop ebx
dy_ret:
  ret
]]

-- after T.nightLayer, on the picture as the game drew it
T.depthLayer = [[
  pushad
  cld
  xor eax, eax
  mov [M_NINST], eax
  mov [M_NG], eax
  mov [M_BI], eax
  mov [M_Z], eax
  mov eax, [D_NDRN]
  mov [M_FRAME], eax
  mov eax, 0xFFDFFFDF
  mov ecx, 0x00200020
  mov dword [M_CO], 6
  cmp dword [COLORMODE], 0x565
  je @f
  mov eax, 0x7FFF7FFF
  mov ecx, 0x80008000
  mov dword [M_CO], 4
@@:
  mov edx, 0x80808080
  movd xmm0, edx
  pshufd xmm0, xmm0, 0
  movdqa [M_V80], xmm0
  movd xmm0, ecx
  pshufd xmm0, xmm0, 0
  movdqa [M_NONE], xmm0
  mov dword [M_OVM], 0
  movd xmm0, eax
  pshufd xmm0, xmm0, 0
  movdqa [M_MASK], xmm0
  cmp dword [ISZOOM2], 0
  je @f
  mov dword [M_Z], 1
@@:
  mov esi, BUILDINGS
dl_bld:
  cmp word [esi+0xD0], 0
  je dl_next
  movzx eax, word [esi+0xD2]
  cmp eax, 255
  ja dl_next
  mov ebx, [TYPEMOD+eax*4]
  test ebx, ebx
  jz dl_next
  mov [M_BP], esi
  call dl_place
  jc dl_next
  ; its memory; not found lately: no new search yet
  mov edx, [M_BI]
  shl edx, 5
  add edx, BREC
  mov [M_REC], edx
  ; there last frame: its pixels are marked as its own
  mov eax, [edx+R_SEEN]
  inc eax
  sub eax, [M_FRAME]
  neg eax
  sbb eax, eax
  movd xmm0, eax
  pshufd xmm0, xmm0, 0
  movdqa [M_LOOSE], xmm0
  inc eax
  mov [M_KNOWN], eax
  mov eax, [M_BI]
  and eax, 0xFF
  imul eax, 0x01010101
  movd xmm0, eax
  pshufd xmm0, xmm0, 0
  movdqa [M_IDX], xmm0
  mov eax, [edx+R_TRY]
  sub eax, [M_FRAME]
  xor ecx, ecx
  mov [M_TRIED], ecx
  test eax, eax
  jg @f
  inc ecx
@@:
  mov [M_SEEK], ecx
  ; a workshop's look: 8 free standing, else its variation less the map's turn; + 9 opened up,
  ; while its worker is inside
  movzx eax, word [esi+0x102]
  cmp eax, 8
  je @f
if ORIENTATION > 0
  sub eax, [ORIENTATION]
end if
  and eax, 7
@@:
  cmp word [esi+0x9E], 0
  je @f
  add eax, 9
@@:
  mov [M_STY], eax
  ; the number of the picture it shows (as the game picks it)
  movzx eax, word [esi]
  cmp word [esi+0x102], 15
  jne dl_p1
  add ax, [esi+0xA8]
  cmp dword [esi+0xB0], 0
  je dl_p1
  movzx eax, word [esi+0xAC]
  jmp dl_p2
dl_p1:
  cmp word [esi+0x9E], 0
  je dl_p2
  movzx eax, word [esi+0xA0]
dl_p2:
  mov [M_PIC], eax
  mov dword [M_BSC], 0
dl_mod:
  mov eax, [ebx+MO_SIZE]
  cmp [esi+0xF8], eax
  jne dl_mn
  mov eax, [ebx+MO_STYLE]
  cmp eax, -1
  je @f
  mov ecx, [M_PIC]
  test dword [ebx+MO_FLAGS], 16
  jnz dl_sty
  movsx ecx, word [esi+0x284]
  test dword [ebx+MO_FLAGS], 2
  jz dl_sty
  mov ecx, [M_STY]
dl_sty:
  cmp eax, ecx
  jne dl_mn
@@:
  mov [M_MOD], ebx
  call dl_find
  mov esi, [M_BP]
  mov ebx, [M_MOD]
  jc dl_mn
  ; three quarters of what is in view: this one; less (covered, or another look of the same
  ; building, closed or open): the best of them
  mov ecx, [M_SC]
  lea eax, [ecx*4]
  mov edx, [M_NVAL]
  lea edx, [edx+edx*2]
  cmp eax, edx
  jae dl_use
  cmp ecx, [M_BSC]
  jbe dl_mn
  mov [M_BSC], ecx
  mov [M_BMD], ebx
dl_mn:
  mov ebx, [ebx+MO_NEXT]
  test ebx, ebx
  jnz dl_mod
  cmp [M_BSC], ebx
  je dl_tried
  mov ebx, [M_BMD]
  mov [M_MOD], ebx
  call dl_find
  mov esi, [M_BP]
  jc dl_tried
  mov ebx, [M_MOD]
dl_use:
  mov eax, [ebx+MO_FLAGS]
  shr eax, 8
  and eax, 1
  mov ecx, [M_BI]
  mov [BRF+ecx], al
  call dl_draw
  mov esi, [M_BP]
dl_tried:
  cmp dword [M_TRIED], 0
  je dl_next
  mov edx, [M_REC]
  mov eax, [M_BI]
  and eax, 15
  add eax, 16
  add eax, [M_FRAME]
  mov [edx+R_TRY], eax
dl_next:
  add esi, 0x32C
  inc dword [M_BI]
  cmp dword [M_BI], 2000
  jb dl_bld
  popad
  ret

; building esi: its middle (micro), height and place on the picture (normal view's px); carry: none
dl_place:
  movzx eax, word [esi+0xEE]
  movzx edx, word [esi+0xF0]
  mov ecx, [esi+0xF8]
  cmp eax, 0x400
  jae dl_bad
  cmp edx, 0x400
  jae dl_bad
  cmp ecx, 16
  ja dl_bad
  shl eax, 3
  shl edx, 3
  shl ecx, 2
  add eax, ecx
  add edx, ecx
  mov [M_CX], eax
  mov [M_CY], edx
  movsx ecx, word [esi+0xEC]
  test ecx, ecx
  jns @f
  xor ecx, ecx
@@:
  cmp ecx, 255
  jbe @f
  mov ecx, 255
@@:
  mov [M_BH], ecx
  push ebx
  mov ebx, ecx
  call NIGHT_WORLD
  pop ebx
  sub eax, [VIEWX]
  sub eax, 150
  sub edx, [VIEWY]
  sub edx, 16
  cmp dword [M_Z], 0
  je @f
  sub eax, 150
  sub edx, 16
@@:
  mov [M_WX], eax
  mov [M_WY], edx
  clc
  ret
dl_bad:
  stc
  ret

; is model ebx's picture there, and where exactly: [M_RX], [M_RY] its corner; carry: no
dl_find:
  mov eax, [M_WX]
  sub eax, [ebx+MO_OX]
  mov [M_RX], eax
  mov edx, [M_WY]
  sub edx, [ebx+MO_OY]
  mov [M_RY], edx
  mov ecx, [M_Z]
  mov edi, [D_NLW]
  shl edi, cl
  cmp eax, edi
  jge dl_bad
  add eax, [ebx+MO_W]
  jle dl_bad
  mov edi, [D_NLH]
  shl edi, cl
  cmp edx, edi
  jge dl_bad
  add edx, [ebx+MO_L0+LY_H]
  jle dl_bad
  ; as last time
  mov edi, [M_REC]
  inc ecx
  cmp [edi+R_Z], ecx
  jne @f
  mov eax, [edi+R_DX]
  mov edx, [edi+R_DY]
  call dl_score
  cmp ecx, 12
  jae dl_at
  ; there last frame: a quarter of what is in view will do (it goes out of view, or something came
  ; in front of it)
  cmp dword [M_KNOWN], 0
  je @f
  lea edi, [ecx*4]
  cmp edi, [M_NVAL]
  jae dl_at
@@:
  ; as the last building: half of what is in view
  mov ecx, [M_Z]
  mov eax, [M_OFF+ecx*8]
  mov edx, [M_OFF+ecx*8+4]
  call dl_score
  cmp ecx, 3
  jb @f
  lea edi, [ecx*2]
  cmp ecx, 8
  jae dl_hf
  ; (of few, three quarters)
  lea edi, [edi*2]
  sub edi, [M_NVAL]
  sub edi, [M_NVAL]
dl_hf:
  cmp edi, [M_NVAL]
  jge dl_at
@@:
  ; where its back piece was drawn
  mov edi, [M_BI]
  shl edi, 4
  add edi, DHOOK
  mov ecx, [edi+8]
  inc ecx
  cmp ecx, [M_FRAME]
  jne dl_seek
  mov ecx, [M_Z]
  mov eax, [CAMX]
  shl eax, cl
  neg eax
  add eax, [edi]
  sub eax, [ebx+MO_OX]
  add eax, 15
  sub eax, [M_RX]
  mov edx, [CAMY]
  shl edx, cl
  neg edx
  add edx, [edi+4]
  sub edx, [ebx+MO_OY]
  mov ecx, [ebx+MO_SIZE]
  lea edx, [edx+ecx*8-7]
  sub edx, [M_RY]
  call dl_score
  cmp ecx, 12
  jae dl_at
  cmp ecx, 2
  jb dl_seek
  lea edi, [ecx*2]
  cmp edi, [M_NVAL]
  jae dl_at
dl_seek:
  ; the best near its place
  cmp dword [M_SEEK], 0
  je dl_bad
  mov dword [M_TRIED], 1
  mov dword [M_BEST], 0
  mov dword [M_TDY], -4
dl_sy:
  mov dword [M_TDX], -4
dl_sx:
  mov eax, [M_TDX]
  mov edx, [M_TDY]
  call dl_score
  cmp ecx, [M_BEST]
  jle @f
  mov [M_BEST], ecx
  mov [M_BDX], eax
  mov [M_BDY], edx
@@:
  inc dword [M_TDX]
  cmp dword [M_TDX], 4
  jle dl_sx
  inc dword [M_TDY]
  cmp dword [M_TDY], 4
  jle dl_sy
  mov ecx, [M_BEST]
  cmp ecx, 12
  jl dl_bad
  mov eax, [M_BDX]
  mov edx, [M_BDY]
dl_at:
  mov [M_SC], ecx
  mov edi, [M_REC]
  mov [edi+R_DX], eax
  mov [edi+R_DY], edx
  cmp ecx, 40
  mov ecx, [M_Z]
  jb @f
  mov [M_OFF+ecx*8], eax
  mov [M_OFF+ecx*8+4], edx
@@:
  inc ecx
  mov [edi+R_Z], ecx
  add [M_RX], eax
  add [M_RY], edx
  clc
  ret

; ebx's layout for a picture row edx -> edi
dl_lay:
  lea edi, [ebx+MO_L0]
  cmp dword [M_Z], 0
  je @f
  lea edi, [ebx+MO_L1]
  test edx, 1
  jz @f
  lea edi, [ebx+MO_L2]
@@:
  ret

; how many of the model's 64 sample pixels the picture shows with the building eax, edx off its
; place -> ecx, of [M_NVAL] in view (keeps the others)
dl_score:
  pushad
  add eax, [M_RX]
  add edx, [M_RY]
  call dl_lay
  mov ecx, [M_Z]
  sar eax, cl
  sar edx, cl
  mov [M_SX], eax
  mov [M_SY], edx
  mov esi, [edi+LY_SAMP]
  mov ebx, [M_CO]
  xor ebp, ebp
  xor edi, edi
  mov ecx, 64
ds_l:
  movzx eax, word [esi]
  movzx edx, word [esi+2]
  add eax, [M_SX]
  add edx, [M_SY]
  cmp eax, [D_NLW]
  jae ds_n
  cmp edx, [D_NLH]
  jae ds_n
  inc edi
  add eax, [CAMX]
  add edx, [CAMY]
  imul edx, PITCH
  add edx, [SURFPTR]
  movzx eax, word [edx+eax*2]
  and eax, [M_MASK]
  cmp ax, [esi+ebx]
  jne ds_n
  inc ebp
ds_n:
  ; none of the first 24: not here
  cmp ecx, 41
  jne @f
  test ebp, ebp
  jz ds_x
@@:
  add esi, 8
  dec ecx
  jnz ds_l
ds_x:
  mov [M_NVAL], edi
  mov [esp+24], ebp
  popad
  ret

; building [M_BP] of model ebx is in view at [M_RX], [M_RY]
dl_draw:
  mov eax, [M_RX]
  mov edx, [M_RY]
  call dl_lay
  mov [M_LAY], edi
  mov ecx, [M_Z]
  sar eax, cl
  sar edx, cl
  mov [M_PX], eax
  mov [M_PY], edx
  call dw_conv
  ; its tiles' height for the lights' rays
  mov esi, [M_BP]
  mov dword [M_TY], 0
dl_ty:
  movzx edx, word [esi+0xF0]
  add edx, [M_TY]
  cmp edx, 400
  jae dl_tn
  imul edx, 12
  add edx, ROWT
  movzx eax, word [esi+0xEE]
  mov edi, eax
  add edi, [ebx+MO_SIZE]
  mov ecx, [ebx+MO_TH]
@@:
  cmp eax, [edx+4]
  jl dl_tx
  cmp eax, [edx+8]
  jg dl_tx
  mov ebp, [edx]
  add ebp, [D_TOHR]
  mov [ebp+eax], cl
dl_tx:
  inc eax
  cmp eax, edi
  jb @b
dl_tn:
  inc dword [M_TY]
  mov eax, [M_TY]
  cmp eax, [ebx+MO_SIZE]
  jb dl_ty
  ; how far its own lights are up: a family's burn only while the woman or a child is home (none
  ; of them outside; in a multiplayer game they always are), a workplace's while someone is inside or
  ; its animation runs (NWS: on, and a second or so after), others always
  mov dword [M_DUE], 0
  xor ecx, ecx
  cmp [ebx+MO_NLIT], ecx
  je dw_lt
  mov ecx, 255
  mov eax, [ebx+MO_FLAGS]
  test eax, 8+32+64+128
  jz dw_fam
  mov edi, [M_BI]
  add edi, NWS
  test eax, 32
  jz @f
  cmp word [esi+0x26], 0
  je @f
  ; from this picture of it on
  movzx edx, word [ebx+MO_FLAGS+2]
  cmp dword [esi+0x1C], 0
  je @f
  cmp [esi+0x1C], edx
  jb @f
  mov [edi], cl
@@:
  test eax, 64
  jz @f
  mov edx, [esi+0x38]
  or edx, [esi+0x3C]
  or edx, [esi+0x40]
  or edx, [esi+0x44]
  jz @f
  mov [edi], cl
@@:
  ; (NWS falls slowly: a workplace, church or tower stays lit for some seconds after, what only burns
  ; with its animation goes out with it)
  mov edx, 1
  test eax, 8+64+128
  jnz @f
  mov edx, 246
@@:
  cmp [edi], dl
  jae dw_lt
  xor ecx, ecx
  jmp dw_lt
dw_fam:
  test eax, 1
  jz dw_lt
  cmp word [esi+0x110], 0
  je dw_lt
  movsx eax, word [esi+0x19A]
  movzx edx, byte [esi+0x2A5]
  cmp eax, edx
  jl dw_lt
  xor ecx, ecx
dw_lt:
  mov edi, [M_REC]
  mov eax, [edi+R_LVL]
  mov edx, [edi+R_SEEN]
  inc edx
  cmp edx, [M_FRAME]
  je @f
  ; just came into view
  mov eax, ecx
@@:
  cmp eax, ecx
  je dw_ls
  mov dword [M_DUE], 1
  jb dw_lu
  sub eax, 6
  cmp eax, ecx
  jge dw_ls
  mov eax, ecx
  jmp dw_ls
dw_lu:
  add eax, 10
  cmp eax, ecx
  jle dw_ls
  mov eax, ecx
dw_ls:
  mov [edi+R_LVL], eax
  mov [M_LVL], eax
  mov eax, [M_FRAME]
  mov [edi+R_SEEN], eax
  mov ecx, [M_DUE]
  mov [M_DU0], ecx
  call dw_keep
  call NIGHT_DCOV
  call NIGHT_DCOV+5
  ; its own lights reach the ground round it
  cmp dword [M_LVL], 0
  je @f
  mov eax, [M_NINST]
  cmp eax, INST_MAX
  jae @f
  inc dword [M_NINST]
  shl eax, 5
  add eax, INSTS
  mov [eax+IN_MOD], ebx
  mov edx, [M_BI]
  mov [eax+IN_BI], edx
  mov edx, [M_CX]
  mov [eax+IN_CX], edx
  mov edx, [M_CY]
  mov [eax+IN_CY], edx
  mov edx, [M_BH]
  mov [eax+IN_BH], edx
  mov edx, [M_LVL]
  mov [eax+IN_LVL], edx
@@:
  ; an animation with a surface of its own, drawn this frame: a workshop's worker, an upright figure
  ; at his place in it, a mill's sails, a siege tent
  mov eax, [M_REC]
  mov eax, [eax+2000*32+R_TRY]
  inc eax
  cmp eax, [M_FRAME]
  jne dw_x
  mov esi, [M_BP]
  movzx eax, word [esi+0xD2]
  mov eax, [TYPEMOD+1024+eax*4]
  test eax, eax
  jz dw_x
  push ebx
  mov ebx, eax
  mov edi, [M_REC]
  mov eax, [M_WX]
  sub eax, [ebx+MO_OX]
  add eax, [edi+R_DX]
  mov edx, [M_WY]
  sub edx, [ebx+MO_OY]
  add edx, [edi+R_DY]
  push eax
  push edx
  call dl_lay
  mov [M_LAY], edi
  mov ecx, [M_Z]
  pop edx
  pop eax
  sar eax, cl
  sar edx, cl
  mov [M_PX], eax
  mov [M_PY], edx
  call dw_conv
  mov edi, [M_REC]
  add edi, 2000*32
  mov ecx, [M_DU0]
  mov [M_DUE], ecx
  ; (its lamp is seen only while the game opens it up: its second picture shows)
  mov ecx, [M_BP]
  cmp dword [ecx+0x3C], 0
  jne @f
  mov dword [M_LVL], 0
@@:
  call dw_keep
  mov eax, 0x40404040
  call dl_over
  pop ebx
dw_x:
  ret

; layout edi's colours in the screen's format (keeps ebx, edi, ebp)
dw_conv:
  ; in the screen's format, once (the dword before them tells)
  cmp dword [COLORMODE], 0x565
  jne dw_col
  mov esi, [edi+LY_PIX]
  cmp dword [esi-16], 0
  jne dw_col
  mov dword [esi-16], 1
  mov ecx, [edi+LY_NC]
  mov eax, 0x7FE07FE0
  movd xmm4, eax
  pshufd xmm4, xmm4, 0
  mov eax, 0x001F001F
  movd xmm5, eax
  pshufd xmm5, xmm5, 0
@@:
  movdqa xmm0, [esi]
  movdqa xmm1, xmm0
  movdqa xmm2, xmm0
  pand xmm0, xmm4
  psllw xmm0, 1
  pand xmm1, xmm5
  por xmm0, xmm1
  psrlw xmm2, 15
  psllw xmm2, 5
  por xmm0, xmm2
  movdqa [esi], xmm0
  add esi, 16
  dec ecx
  jnz @b
dw_col:
  ret

; a building's memory edi, its kept light picture of layout [M_LAY] -> [M_LIT], anew when due
dw_keep:
  mov eax, [M_LAY]
  cmp [edi+R_KEY], eax
  jne dw_new
  mov eax, [M_HEAD]
  sub eax, [edi+R_POS]
  cmp eax, POOL
  ja dw_new
  mov eax, [M_FRAME]
  add eax, [M_BI]
  test eax, 3
  jnz dw_have
  mov dword [M_DUE], 1
  jmp dw_have
dw_new:
  mov esi, [M_LAY]
  mov [edi+R_KEY], esi
  mov ecx, [esi+LY_NC]
  shl ecx, 3
  mov eax, [M_HEAD]
  mov edx, eax
  and edx, POOL-1
  add edx, ecx
  sub edx, POOL
  jbe @f
  ; no room before the memory's end: from its start
  mov edx, eax
  and edx, POOL-1
  sub eax, edx
  add eax, POOL
@@:
  mov [edi+R_POS], eax
  add eax, ecx
  mov [M_HEAD], eax
  mov dword [M_DUE], 1
dw_have:
  mov eax, [edi+R_POS]
  and eax, POOL-1
  add eax, POOLMEM
  mov [M_LIT], eax
  cmp dword [M_DUE], 0
  je @f
  call NIGHT_DREF
@@:
  ret

; the pixels marked eax (four times a byte) take the light of [M_LAY]'s at their place
dl_over:
  movd xmm0, eax
  pshufd xmm0, xmm0, 0
  movdqa [M_OVV], xmm0
  mov dword [M_OVM], 1
  call NIGHT_DCOV
  mov dword [M_OVM], 0
  ret
]]

-- building [M_BP] of model ebx: its light picture anew, from its own lights (as shipped, shadows
-- included) and every light near it
T.depthRefresh = [[
  pushad
  mov edi, ACC
  mov ecx, [ebx+MO_NS4]
  shl ecx, 2
  xor eax, eax
  rep stosd
  cmp dword [M_LVL], 0
  je dq_near
  mov dword [M_L], 0
dq_bl:
  mov edi, [M_L]
  cmp edi, [ebx+MO_NLIT]
  jae dq_near
  shl edi, 5
  add edi, [ebx+MO_LIGHTS]
  ; its strength now: the share of it that flickers
  mov eax, [M_BI]
  shl eax, 2
  add eax, [M_L]
  mov [D_NI], eax
  push ebx
  mov ebx, 256
  call NIGHT_FLICK
  mov eax, ebx
  pop ebx
  sub eax, 256
  movzx ecx, word [edi+20]
  imul eax, ecx
  sar eax, 8
  add eax, 256
  imul eax, [edi+8]
  imul eax, [M_LVL]
  sar eax, 8
  cvtsi2ss xmm7, eax
  mulss xmm7, [M_KB]
  shufps xmm7, xmm7, 0
  pxor xmm6, xmm6
  mov eax, [ebx+MO_NS4]
  shl eax, 2
  imul eax, [M_L]
  add eax, [ebx+MO_BAKE]
  mov edi, ACC
  mov ecx, [ebx+MO_NS4]
@@:
  movd xmm0, [eax]
  punpcklbw xmm0, xmm6
  punpcklwd xmm0, xmm6
  cvtdq2ps xmm0, xmm0
  mulps xmm0, xmm7
  addps xmm0, [edi]
  movaps [edi], xmm0
  add eax, 4
  add edi, 16
  dec ecx
  jnz @b
  inc dword [M_L]
  jmp dq_bl
dq_near:
  mov dword [M_L], 0
dq_dl:
  mov edi, [M_L]
  cmp edi, [M_NL]
  jae dq_scat
  shl edi, 5
  add edi, LIGHTS
  mov ecx, [edi+12]
  imul ecx, 91
  shr ecx, 8
  inc ecx
  mov eax, [ebx+MO_SIZE]
  lea ecx, [ecx+eax*4]
  mov eax, [edi]
  sub eax, [M_CX]
  mov [M_DX], eax
  cdq
  xor eax, edx
  sub eax, edx
  cmp eax, ecx
  jg dq_dn
  mov esi, eax
  mov eax, [edi+4]
  sub eax, [M_CY]
  mov [M_DY], eax
  cdq
  xor eax, edx
  sub eax, edx
  cmp eax, ecx
  jg dq_dn
  ; its own light on the ground: in its light picture already
  mov ecx, [edi+24]
  dec ecx
  cmp ecx, [M_BI]
  je dq_dn
  ; a fire on it or right at its walls: flames all round it
  mov dword [M_FR], 0
  cmp dword [edi+20], 1
  jne @f
  mov ecx, [ebx+MO_SIZE]
  lea ecx, [ecx*4+8]
  cmp eax, ecx
  jg @f
  cmp esi, ecx
  jg @f
  mov dword [M_FR], 1
@@:
  ; its height over the building's ground, a torch's 22 world px over its feet
  mov eax, [edi+8]
  mov eax, [LIFTX+eax*4]
  mov ecx, [M_BH]
  sub eax, [LIFT+ecx*4]
  cmp dword [D_NFLAT], 0
  je @f
  xor eax, eax
@@:
  add eax, 22
  mov [M_LZ], eax
  mov eax, 5
  cmp dword [M_FR], 0
  jne @f
  call dq_los
  test eax, eax
  jz dq_dn
@@:
  imul eax, [edi+16]
  cvtsi2ss xmm0, eax
  mulss xmm0, [M_KS]
  shufps xmm0, xmm0, 0
  movaps [M_V+64], xmm0
  ; its place in the building's axes: as the view shows it, whatever way the map is turned
  mov eax, [M_DX]
  sub eax, [M_DY]
  mov edx, [M_DX]
  add edx, [M_DY]
  mov ecx, eax
  imul ecx, [D_NKXD]
  mov ebp, edx
  imul ebp, [D_NKXS]
  add ecx, ebp
  imul eax, [D_NKYD]
  imul edx, [D_NKYS]
  add eax, edx
  cvtsi2ss xmm1, ecx
  mulss xmm1, [M_K32]
  cvtsi2ss xmm2, eax
  mulss xmm2, [M_K16]
  addss xmm2, [ebx+MO_HALF]
  movss xmm0, xmm2
  addss xmm0, xmm1
  mulss xmm0, [M_KT]
  shufps xmm0, xmm0, 0
  movaps [M_V], xmm0
  subss xmm2, xmm1
  mulss xmm2, [M_KT]
  shufps xmm2, xmm2, 0
  movaps [M_V+16], xmm2
  cvtsi2ss xmm0, dword [M_LZ]
  movss xmm1, xmm0
  shufps xmm1, xmm1, 0
  movaps [M_V+80], xmm1
  mulss xmm0, [M_KZ]
  shufps xmm0, xmm0, 0
  movaps [M_V+32], xmm0
  cvtsi2ss xmm0, dword [edi+12]
  mulss xmm0, xmm0
  movss xmm1, [M_C]
  divss xmm1, xmm0
  shufps xmm1, xmm1, 0
  movaps [M_V+48], xmm1
  ; how it falls off: a torch's soft (/ (1 + 2 x), as on the ground), a real fire's further
  mov eax, 2
  cmp dword [edi+12], 170
  jb @f
  xor eax, eax
@@:
  cvtsi2ss xmm1, eax
  shufps xmm1, xmm1, 0
  movaps [M_V+96], xmm1
  push ebx
  mov esi, [ebx+MO_SURF]
  mov ebp, [ebx+MO_NS4]
  mov edx, ebp
  shl edx, 4
  lea eax, [edx+edx*2]
  lea ecx, [esi+eax*2]
  add eax, esi
  mov edi, ACC
  xorps xmm6, xmm6
  cmp dword [M_FR], 0
  jne dq_f
dq_v:
  movaps xmm0, [M_V]
  subps xmm0, [esi]
  movaps xmm1, [M_V+16]
  subps xmm1, [esi+edx]
  movaps xmm2, [M_V+32]
  subps xmm2, [esi+edx*2]
  movaps xmm3, xmm0
  mulps xmm3, xmm0
  movaps xmm4, xmm1
  mulps xmm4, xmm1
  addps xmm3, xmm4
  movaps xmm4, xmm2
  mulps xmm4, xmm2
  addps xmm3, xmm4
  movaps xmm4, xmm3
  mulps xmm4, [M_V+48]
  movaps xmm5, [M_C]
  subps xmm5, xmm4
  maxps xmm5, xmm6
  movaps xmm7, xmm6
  cmpltps xmm7, xmm5
  movmskps ebx, xmm7
  test ebx, ebx
  jz dq_vn
  mulps xmm5, xmm5
  mulps xmm5, [M_C+16]
  mulps xmm4, [M_V+96]
  addps xmm4, [M_C]
  rcpps xmm4, xmm4
  mulps xmm5, xmm4
  minps xmm5, [M_C]
  ; its facing to the light: a little wrapped, none facing away
  addps xmm3, [M_C]
  rsqrtps xmm3, xmm3
  mulps xmm0, [eax]
  mulps xmm1, [eax+edx]
  mulps xmm2, [eax+edx*2]
  addps xmm0, xmm1
  addps xmm0, xmm2
  mulps xmm0, xmm3
  movaps xmm1, xmm0
  mulps xmm1, [M_C+32]
  addps xmm1, [M_C+48]
  maxps xmm1, xmm6
  addps xmm0, [M_C+64]
  mulps xmm0, [M_C+80]
  maxps xmm0, xmm6
  minps xmm0, [M_C]
  mulps xmm0, xmm1
  ; only a light above what hides it (a parapet)
  movaps xmm1, [M_V+80]
  subps xmm1, [ecx]
  mulps xmm1, [M_C+96]
  maxps xmm1, xmm6
  minps xmm1, [M_C]
  mulps xmm0, xmm1
  mulps xmm0, xmm5
  mulps xmm0, [M_V+64]
  addps xmm0, [edi]
  movaps [edi], xmm0
dq_vn:
  add esi, 16
  add eax, 16
  add ecx, 16
  add edi, 16
  dec ebp
  jnz dq_v
  pop ebx
  jmp dq_dn
dq_f:
  ; flames round it: by the distance alone, its height counting a third
  movaps xmm0, [M_V]
  subps xmm0, [esi]
  movaps xmm1, [M_V+16]
  subps xmm1, [esi+edx]
  movaps xmm2, [M_V+32]
  subps xmm2, [esi+edx*2]
  mulps xmm0, xmm0
  mulps xmm1, xmm1
  mulps xmm2, xmm2
  mulps xmm2, [M_C+144]
  addps xmm0, xmm1
  addps xmm0, xmm2
  mulps xmm0, [M_V+48]
  movaps xmm5, [M_C]
  subps xmm5, xmm0
  maxps xmm5, xmm6
  mulps xmm5, xmm5
  mulps xmm5, [M_C+32]
  mulps xmm5, [M_V+64]
  addps xmm5, [edi]
  movaps [edi], xmm5
  add esi, 16
  add edi, 16
  dec ebp
  jnz dq_f
  pop ebx
dq_dn:
  inc dword [M_L]
  jmp dq_dl
dq_scat:
  ; summed, softly full; then each pixel its patch's
  mov esi, ACC
  mov edi, LITB
  mov ecx, [ebx+MO_NS4]
@@:
  movaps xmm0, [esi]
  mulps xmm0, [M_C+112]
  minps xmm0, [M_C+128]
  cvttps2dq xmm0, xmm0
  movaps [esi], xmm0
  mov eax, [esi]
  mov edx, [esi+4]
  mov al, [LITLUT+eax]
  mov dl, [LITLUT+edx]
  mov [edi], al
  mov [edi+1], dl
  mov eax, [esi+8]
  mov edx, [esi+12]
  mov al, [LITLUT+eax]
  mov dl, [LITLUT+edx]
  mov [edi+2], al
  mov [edi+3], dl
  add esi, 16
  add edi, 4
  dec ecx
  jnz @b
  mov edx, [M_LAY]
  mov esi, [edx+LY_IDX]
  mov edi, [M_LIT]
  mov ecx, [edx+LY_NC]
  shl ecx, 2
@@:
  movzx eax, word [esi]
  movzx edx, word [esi+2]
  mov al, [LITB+eax]
  mov dl, [LITB+edx]
  mov [edi], al
  mov [edi+1], dl
  add esi, 4
  add edi, 2
  dec ecx
  jnz @b
  popad
  ret

; how much of light edi reaches the building (model ebx): lines over the tiles to five places at its
; near edge, each stopped by a wall, hill or building higher than the light + 20 -> eax 0..5
dq_los:
  pushad
  mov ecx, [ebx+MO_SIZE]
  shl ecx, 2
  sub ecx, 2
  mov [M_LIM], ecx
  mov eax, [M_DX]
  call lo_clamp
  mov [M_TX], eax
  mov eax, [M_DY]
  call lo_clamp
  mov [M_TY], eax
  mov eax, [edi+8]
  add eax, 20
  mov [M_HM], eax
  xor ebp, ebp
  mov [M_LV], ebp
  mov [M_LB], ebp
  mov eax, [edi]
  mov edx, [edi+4]
  call lo_tile
  jc @f
  movzx eax, word [BIDMAP+eax*2]
  mov [M_LB], eax
@@:
  mov [M_K], ebp
lo_t:
  mov ebx, [M_K]
  movsx eax, byte [lo_dx+ebx]
  add eax, [M_TX]
  call lo_clamp
  sub eax, [M_DX]
  mov [M_VX], eax
  cdq
  xor eax, edx
  sub eax, edx
  mov ecx, eax
  push ecx
  movsx eax, byte [lo_dy+ebx]
  add eax, [M_TY]
  call lo_clamp
  pop ecx
  sub eax, [M_DY]
  mov [M_VY], eax
  cdq
  xor eax, edx
  sub eax, edx
  cmp eax, ecx
  jge @f
  mov eax, ecx
@@:
  ; a step each 6 of 8 micro units a tile (16.16 steps)
  xor edx, edx
  mov ecx, 6
  div ecx
  inc eax
  mov [M_NS], eax
  mov eax, [M_VX]
  shl eax, 16
  cdq
  idiv dword [M_NS]
  mov [M_VX], eax
  mov eax, [M_VY]
  shl eax, 16
  cdq
  idiv dword [M_NS]
  mov [M_VY], eax
  mov ebp, 1
  mov eax, [edi]
  sar eax, 3
  mov [M_QX], eax
  mov eax, [edi+4]
  sar eax, 3
  mov [M_QY], eax
lo_s:
  cmp ebp, [M_NS]
  jae lo_vis
  mov eax, [M_VX]
  imul eax, ebp
  sar eax, 16
  add eax, [edi]
  mov edx, [M_VY]
  imul edx, ebp
  sar edx, 16
  add edx, [edi+4]
  ; (past a corner: closed when both tiles beside the step are too high)
  mov ecx, eax
  sar ecx, 3
  cmp ecx, [M_QX]
  je lo_c0
  mov ecx, edx
  sar ecx, 3
  cmp ecx, [M_QY]
  je lo_c0
  push eax
  push edx
  mov edx, [M_QY]
  shl edx, 3
  call lo_high
  mov [M_QN], ecx
  mov edx, [esp]
  mov eax, [M_QX]
  shl eax, 3
  call lo_high
  and ecx, [M_QN]
  pop edx
  pop eax
  jnz lo_n
lo_c0:
  mov ecx, eax
  sar ecx, 3
  mov [M_QX], ecx
  mov ecx, edx
  sar ecx, 3
  mov [M_QY], ecx
  call lo_tile
  jc lo_vis
  movzx edx, word [BIDMAP+eax*2]
  cmp edx, [M_BI]
  je lo_vis
  movzx ecx, byte [LIVEH+eax]
  cmp ecx, [M_HM]
  jg lo_n
  mov ecx, [D_TOHR]
  movzx ecx, byte [ecx+eax]
  cmp ecx, 24
  jb lo_sn
  test edx, edx
  jz @f
  cmp edx, [M_LB]
  je lo_sn
@@:
  movzx edx, byte [HEIGHTS+eax]
  add ecx, edx
  cmp ecx, [M_HM]
  jg lo_n
lo_sn:
  inc ebp
  jmp lo_s
lo_vis:
  inc dword [M_LV]
lo_n:
  inc dword [M_K]
  cmp dword [M_K], 5
  jb lo_t
  mov eax, [M_LV]
  mov [esp+28], eax
  popad
  ret

; ecx = 1 when the tile at micro eax, edx is higher than the light, and not the building's, else 0
lo_high:
  call lo_tile
  jc lo_h0
  movzx edx, word [BIDMAP+eax*2]
  cmp edx, [M_BI]
  je lo_h0
  movzx eax, byte [LIVEH+eax]
  xor ecx, ecx
  cmp eax, [M_HM]
  setg cl
  ret
lo_h0:
  xor ecx, ecx
  ret

; eax within +- [M_LIM]
lo_clamp:
  mov ecx, [M_LIM]
  cmp eax, ecx
  jle @f
  mov eax, ecx
@@:
  neg ecx
  cmp eax, ecx
  jge @f
  mov eax, ecx
@@:
  ret

; micro eax, edx -> eax the tile there; carry: off the map
lo_tile:
  sar eax, 3
  sar edx, 3
  cmp edx, 400
  jae lo_off
  imul edx, 12
  add edx, ROWT
  cmp eax, [edx+4]
  jl lo_off
  cmp eax, [edx+8]
  jg lo_off
  add eax, [edx]
  clc
  ret
lo_off:
  stc
  ret
lo_dx db 0, 12, -12, 0, 0
lo_dy db 0, 0, 0, 12, -12
]]

-- in place of renderMap's calls that draw the pictures over a building: +0 renderGmOverlayBuilding,
-- +5 renderGmOverlayBuilding2 (the building's index, x, y, the tile). While they run for a building
-- with a height map, T.nightTagHelp marks what the picture routine draws over it (tag 0x200). The
-- animations of workers and the like come from the units' routine: what it changed, in the part of the
-- picture they can be in, is marked 0x200 too (lit as what it covers), or 0x100 when they have a
-- surface of their own (the workshops' workers, a mill's sails, a siege tent)
T.overlayHook = [[
  jmp near ov_one
  jmp near ov_two
ov_one:
  mov eax, OVONE
  xor edx, edx
  jmp ov_go
ov_two:
  mov eax, OVTWO
  mov edx, 1
ov_go:
  cmp dword [D_NON], 0
  jne @f
  jmp eax
@@:
  push ebx
  push esi
  push edi
  push ebp
  mov ebp, esp
  mov [M_OVF], eax
  mov [M_OVC], ecx
  mov [M_OV2], edx
  mov dword [M_OVH], 0
  mov esi, [ebp+20]
  cmp esi, 2000
  jae ov_call
  mov eax, esi
  shl eax, 5
  mov eax, [BREC+eax+R_SEEN]
  cmp eax, [D_NDRN]
  jne ov_call
  test eax, eax
  jz ov_call
  lea eax, [esi+1]
  mov [M_OVB], eax
  mov eax, esi
  and eax, 0xFF
  imul eax, 0x01010101
  movd xmm0, eax
  pshufd xmm0, xmm0, 0
  movdqa [M_OVQ], xmm0
  imul esi, 0x32C
  add esi, BUILDINGS
  ; does one of the units' animations show here now, and where can it draw (OVRECT: by type and call,
  ; from the tile's place)?
  movzx eax, word [esi+0xD2]
  cmp eax, 255
  ja ov_call
  mov ecx, [TYPEMOD+1024+eax*4]
  mov [M_OVP], ecx
  mov edi, eax
  shl edi, 4
  lea edi, [edi+edx*8+OVRECT]
  cmp dword [edi+4], 0
  je ov_call
  test edx, edx
  jz @f
  cmp word [esi+0x26], 0
  je ov_call
  cmp dword [esi+0x1C], 0
  je ov_call
  jmp ov_rect
@@:
  mov ecx, [esi+0x38]
  or ecx, [esi+0x3C]
  or ecx, [esi+0x40]
  or ecx, [esi+0x44]
  or ecx, [esi+0x5C]
  jz ov_call
ov_rect:
  ; lit from a surface of its own, or as what it covers
  mov ecx, [D_NDRN]
  mov eax, [ebp+20]
  shl eax, 5
  cmp dword [M_OVP], 0
  je @f
  mov [BREC+2000*32+eax+R_TRY], ecx
@@:
  movsx eax, word [edi]
  add eax, [ebp+24]
  movsx edx, word [edi+2]
  add edx, [ebp+28]
  mov ecx, [ISZOOM2]
  neg ecx
  sbb ecx, ecx
  neg ecx
  sar eax, cl
  sar edx, cl
  movzx ebx, word [edi+4]
  movzx edi, word [edi+6]
  shr ebx, cl
  shr edi, cl
  add ebx, 7
  shr ebx, 3
  test eax, eax
  jns @f
  xor eax, eax
@@:
  test edx, edx
  jns @f
  add edi, edx
  xor edx, edx
@@:
  lea ecx, [eax+ebx*8]
  cmp ecx, SURF_W
  ja ov_call
  mov ecx, SURF_ROWS-1
  sub ecx, edx
  cmp edi, ecx
  jle @f
  mov edi, ecx
@@:
  cmp edi, 1
  jl ov_call
  mov ecx, ebx
  imul ecx, edi
  cmp ecx, OVMAX
  ja ov_call
  mov [M_OVX], eax
  mov [M_OVY], edx
  mov [M_OVW], ebx
  mov [M_OVH], edi
  ; the picture there before
  imul edx, PITCH
  add edx, [SURFPTR]
  lea esi, [edx+eax*2]
  mov edx, OVBUF
ov_s:
  mov ecx, ebx
  mov eax, esi
@@:
  movdqu xmm0, [eax]
  movdqa [edx], xmm0
  add eax, 16
  add edx, 16
  dec ecx
  jnz @b
  add esi, PITCH
  dec edi
  jnz ov_s
ov_call:
  push dword [ebp+32]
  push dword [ebp+28]
  push dword [ebp+24]
  push dword [ebp+20]
  mov ecx, [M_OVC]
  call dword [M_OVF]
  mov [M_OVF], eax
  mov dword [M_OVB], 0
  mov edi, [M_OVH]
  test edi, edi
  jz ov_x
  ; what changed is the animation
  mov eax, [M_OVY]
  mov edx, eax
  imul eax, PITCH
  add eax, [SURFPTR]
  mov ecx, [M_OVX]
  lea esi, [eax+ecx*2]
  imul edx, SURF_W
  add edx, ecx
  lea ebx, [TAGS+edx*2]
  mov ecx, [CAMY]
  imul ecx, SURF_W
  sub edx, ecx
  sub edx, [CAMX]
  add edx, MLIT
  mov [M_OVI], edx
  mov edx, OVBUF
  movdqa xmm7, [NK+112]
  mov eax, 0x01000100
  cmp dword [M_OVP], 0
  jne @f
  mov eax, 0x02000200
@@:
  movd xmm6, eax
  pshufd xmm6, xmm6, 0
ov_c:
  xor ecx, ecx
ov_c8:
  movdqu xmm0, [esi+ecx]
  movdqa xmm1, [edx]
  pcmpeqw xmm1, xmm0
  pmovmskb eax, xmm1
  cmp eax, 0xFFFF
  je ov_same
  ; ... and whose it is
  mov eax, ecx
  shr eax, 1
  add eax, [M_OVI]
  cmp eax, MLIT
  jb @f
  cmp eax, MLIT+SURF_W*SURF_ROWS-8
  ja @f
  movdqa xmm4, xmm1
  packsswb xmm4, xmm4
  movq xmm5, qword [eax]
  pand xmm5, xmm4
  pandn xmm4, [M_OVQ]
  por xmm4, xmm5
  movq qword [eax], xmm4
@@:
  movdqa xmm2, xmm0
  psrlw xmm2, 8
  pxor xmm2, xmm0
  pand xmm2, xmm7
  por xmm2, xmm6
  movdqu xmm3, [ebx+ecx]
  pand xmm3, xmm1
  pandn xmm1, xmm2
  por xmm1, xmm3
  movdqu [ebx+ecx], xmm1
ov_same:
  add edx, 16
  add ecx, 16
  mov eax, ecx
  shr eax, 4
  cmp eax, [M_OVW]
  jb ov_c8
  add dword [M_OVI], SURF_W
  add esi, PITCH
  add ebx, SURF_W*2
  dec edi
  jnz ov_c
ov_x:
  mov eax, [M_OVF]
  mov esp, ebp
  pop ebp
  pop edi
  pop esi
  pop ebx
  ret 16
]]

-- round renderUnits' drawing of a unit (jumps at UNITPRE, the start of its picture, and UNITPOST, past
-- it): +0 before, +5 after: what it changed is marked as that person's (tag 0xFC00 + its slot's high
-- byte << 8, the slot's low byte in MLIT; slots 512 on for those with flames of their own), so
-- T.nightSlots can light it from where it stands. +10: a slot for unit eax (0: a flag; ebp 1: with
-- flames; from 1 on) -> eax, -1 when there are too many
T.nightUnit = [[
  jmp near uh_pre
  jmp near uh_post
  jmp near uh_slot
  jmp near uh_save
  jmp near uh_mark
  jmp near uh_goods
uh_pre:
  mov dword [D_UHH], 0
  cmp dword [D_NON], 0
  je uh_go
  pushad
  mov ecx, [esp+32+0x18]
  mov ebx, [esp+32+0x10]
  mov eax, ebp
  mov edx, edi
  mov edi, [esp+32+0x14]
  call uh_save
  popad
uh_go:
  mov ecx, [esp+0x18]
  test ecx, ecx
  jmp UNITPRE+6

; what is where unit ecx is drawn now: eax, edx its place, ebx, edi its size (uses all registers)
uh_save:
  mov dword [D_UHH], 0
  lea esi, [ecx-1]
  cmp esi, UNIT_CAP
  jae uh_px
  mov [D_UHU], ecx
  cmp ebx, 1024
  ja uh_px
  cmp edi, 1024
  ja uh_px
  mov ecx, [ISZOOM2]
  neg ecx
  sbb ecx, ecx
  neg ecx
  sar eax, cl
  sar edx, cl
  shr ebx, cl
  shr edi, cl
  add ebx, 8
  shr ebx, 3
  inc ebx
  add edi, 2
  dec edx
  test eax, eax
  jns @f
  mov ecx, eax
  neg ecx
  shr ecx, 3
  sub ebx, ecx
  xor eax, eax
@@:
  test edx, edx
  jns @f
  add edi, edx
  xor edx, edx
@@:
  mov ecx, SURF_W
  sub ecx, eax
  js uh_px
  shr ecx, 3
  cmp ebx, ecx
  jle @f
  mov ebx, ecx
@@:
  mov ecx, SURF_ROWS-1
  sub ecx, edx
  cmp edi, ecx
  jle @f
  mov edi, ecx
@@:
  cmp edi, 1
  jl uh_px
  cmp ebx, 1
  jl uh_px
  mov ecx, ebx
  imul ecx, edi
  cmp ecx, UHMAX
  ja uh_px
  mov [D_UHX], eax
  mov [D_UHY], edx
  mov [D_UHW], ebx
  mov [D_UHH], edi
  imul edx, PITCH
  add edx, [SURFPTR]
  lea esi, [edx+eax*2]
  mov edx, UHBUF
uh_r:
  mov ecx, ebx
  mov eax, esi
@@:
  movdqu xmm0, [eax]
  movdqa [edx], xmm0
  add eax, 16
  add edx, 16
  dec ecx
  jnz @b
  add esi, PITCH
  dec edi
  jnz uh_r
uh_px:
  ret

uh_post:
  call uh_mark
  cmp dword [esp+0x18], 0
  jmp UNITPOST+5

; marks what changed there as that unit's
uh_mark:
  cmp dword [D_UHH], 0
  je uh_mr
  pushad
  ; (another piece of the unit drawn last: a rider, an engine)
  cmp dword [D_SLF], 0
  jne @f
  mov eax, [D_UHU]
  cmp eax, [D_UHL]
  jne @f
  mov eax, [D_UHS]
  jmp uh_have
@@:
  mov eax, [D_UHU]
  imul ecx, eax, 0x490
  movzx ecx, word [UNITS+0x614+ecx+0x8E]
  xor ebp, ebp
  cmp ecx, 80
  jae @f
  movzx edx, byte [NTYPES+ecx]
  mov ecx, 0x2C
  bt ecx, edx
  adc ebp, 0
@@:
  call uh_slot
  call uh_cell
  test eax, eax
  js uh_pe
  mov [D_UHS], eax
  mov ecx, [D_UHU]
  mov [D_UHL], ecx
uh_have:
  movzx ecx, al
  imul ecx, ecx, 0x01010101
  movd xmm5, ecx
  pshufd xmm5, xmm5, 0
  shr eax, 8
  add eax, 0xFC
  shl eax, 8
  imul eax, eax, 0x10001
  movd xmm6, eax
  pshufd xmm6, xmm6, 0
  mov eax, [D_UHY]
  mov edx, eax
  imul eax, PITCH
  add eax, [SURFPTR]
  mov ecx, [D_UHX]
  lea esi, [eax+ecx*2]
  imul edx, SURF_W
  add edx, ecx
  lea ebx, [TAGS+edx*2]
  mov ecx, [CAMY]
  imul ecx, SURF_W
  sub edx, ecx
  sub edx, [CAMX]
  lea ebp, [edx+MLIT]
  mov edx, UHBUF
  mov edi, [D_UHH]
uh_c:
  xor ecx, ecx
uh_c8:
  movdqu xmm0, [esi+ecx*2]
  movdqa xmm1, [edx]
  pcmpeqw xmm1, xmm0
  pmovmskb eax, xmm1
  cmp eax, 0xFFFF
  je uh_same
  lea eax, [ebp+ecx]
  cmp eax, MLIT
  jb @f
  cmp eax, MLIT+SURF_W*SURF_ROWS-8
  ja @f
  movdqa xmm4, xmm1
  packsswb xmm4, xmm4
  movq xmm3, qword [eax]
  pand xmm3, xmm4
  pandn xmm4, xmm5
  por xmm4, xmm3
  movq qword [eax], xmm4
@@:
  movdqa xmm2, xmm0
  psrlw xmm2, 8
  pxor xmm2, xmm0
  pand xmm2, [NK+112]
  por xmm2, xmm6
  movdqu xmm3, [ebx+ecx*2]
  pand xmm3, xmm1
  pandn xmm1, xmm2
  por xmm1, xmm3
  movdqu [ebx+ecx*2], xmm1
uh_same:
  add edx, 16
  add ecx, 8
  mov eax, ecx
  shr eax, 3
  cmp eax, [D_UHW]
  jb uh_c8
  add esi, PITCH
  add ebx, SURF_W*2
  add ebp, SURF_W
  dec edi
  jnz uh_c
uh_pe:
  mov dword [D_UHH], 0
  popad
uh_mr:
  ret

; slot eax, noted for the 8 x 8 tiles the unit stands on; without one (too many people in view) that of
; the last one there
uh_cell:
  imul ecx, [D_UHU], 0x490
  movsx edx, word [UNITS+0x614+ecx+0xB6]
  movsx ecx, word [UNITS+0x614+ecx+0xB8]
  cmp edx, 3200
  jae uh_cx
  cmp ecx, 3200
  jae uh_cx
  shr edx, 6
  shr ecx, 6
  shl ecx, 6
  lea ecx, [ecx+edx+65]
  shl ecx, 4
  movzx edx, word [D_NDRN]
  test eax, eax
  js @f
  mov [NTCELL+ecx+12], ax
  mov [NTCELL+ecx+14], dx
  ret
@@:
  cmp [NTCELL+ecx+14], dx
  jne uh_cx
  movzx eax, word [NTCELL+ecx+12]
uh_cx:
  ret

uh_slot:
  push ecx
  cmp dword [D_SLF], 0
  je @f
  mov dword [D_SLF], 0
  mov dword [D_SLN], 1
  mov dword [SLU], 0
  mov dword [SLU+4], 0
  mov dword [D_SLC], 0
@@:
  test ebp, ebp
  jnz uh_sf
  mov ecx, [D_SLN]
  cmp ecx, 512
  jae uh_sn
  inc dword [D_SLN]
  jmp uh_ss
uh_sf:
  mov ecx, [D_SLC]
  cmp ecx, 254
  jae uh_sn
  inc dword [D_SLC]
  add ecx, 512
uh_ss:
  mov [SLU+ecx*8], ax
  mov dword [SLU+ecx*8+2], 0
  mov word [SLU+ecx*8+6], 0
  mov eax, ecx
  pop ecx
  ret
uh_sn:
  or eax, -1
  pop ecx
  ret

; the slot of the pile of goods Building Overlays draws now (GOODSMARK), whose foot is at row eax -> eax,
; -1: none. GOODSLOT: the redraw it was last drawn in, its slot
uh_goods:
if GOODSMARK > 0
  push ecx
  push edx
  push edi
  push ebp
  mov edx, eax
  mov edi, [GOODSMARK]
  or eax, -1
  dec edi
  cmp edi, 512
  jae ug_x
  lea edi, [GOODSLOT+edi*8]
  mov ecx, [D_NDRN]
  cmp ecx, [edi]
  jne @f
  mov eax, [edi+4]
  jmp ug_x
@@:
  mov [edi], ecx
  xor ebp, ebp
  xor eax, eax
  call uh_slot
  mov [edi+4], eax
  test eax, eax
  js ug_x
  mov ecx, [ISZOOM2]
  neg ecx
  sbb ecx, ecx
  neg ecx
  sar edx, cl
  sub edx, [CAMY]
  mov [SLU+eax*8+4], dx
  mov edx, [GOODSMARK+8]
  sar edx, 1
  add edx, [GOODSMARK+4]
  sar edx, cl
  sub edx, [CAMX]
  mov [SLU+eax*8+2], dx
  mov word [SLU+eax*8+6], 1
ug_x:
  pop ebp
  pop edi
  pop edx
  pop ecx
  ret
else
  or eax, -1
  ret
end if
]]

-- once all lights are out: the light of each slot (SLT, a dword each: 0..128 | the screen row of its
-- feet << 16, 0x7FFF for what is lit alike all over): the light a torch bearer throws on itself (NCAR,
-- this frame's), else the ground's or the top map's where it stands, at its height; a flag's by what is
-- under the foot of its pole; goods in a building: its floor's there. The last two: fires and braziers
T.nightSlots = [[
  pushad
  mov dword [SLT+(512+254)*4], 0x7FFF0080
  mov dword [SLT+(512+255)*4], 0x7FFF0080
  xor eax, eax
sl_next:
  mov [D_SLI], eax
  cmp eax, 512
  jae sl_two
  cmp eax, [D_SLN]
  jb sl_do
  mov eax, 512
  jmp sl_next
sl_two:
  mov ecx, [D_SLC]
  add ecx, 512
  cmp eax, ecx
  jae sl_ret
sl_do:
  xor edx, edx
  mov [D_SLL], edx
  movzx ecx, word [SLU+eax*8]
  test ecx, ecx
  jz sl_flag
  mov edx, [NCAR+ecx*4]
  mov eax, edx
  shr eax, 8
  xor eax, [D_NFR]
  test eax, 0xFFFFFF
  jnz @f
  and edx, 0xFF
  mov [D_SLL], edx
@@:
  imul esi, ecx, 0x490
  add esi, UNITS+0x614
  mov edx, [esi+0xD4]
  cmp edx, NTILES
  jae sl_all
  ; its height, as T.night reckons it
  movsx eax, word [esi+0xBA]
  cmp eax, 767
  jbe @f
  xor eax, eax
@@:
  movsx ecx, word [esi+0xBC]
  cmp ecx, 767
  jbe @f
  xor ecx, ecx
@@:
  add eax, ecx
  movzx ebx, byte [LIVEH+edx]
  cmp eax, ebx
  jbe @f
  mov ebx, eax
@@:
  cmp ebx, 767
  jbe @f
  mov ebx, 767
@@:
  mov [D_SLH], ebx
  mov eax, ebx
  cmp dword [D_NFLAT], 0
  je @f
  mov eax, 8
@@:
  call sl_height
  movsx eax, word [esi+0xB6]
  movsx edx, word [esi+0xB8]
  call NIGHT_WORLD
  call NIGHT_SCREEN
  mov [D_SLX], eax
  mov [D_SLY], edx
  push edx
  ; what stands upright near a light catches more of it than the flat ground does: 1.6 times
  push dword [D_SLL]
  mov dword [D_SLL], 0
  push esi
  call sl_both
  pop esi
  pop edx
  mov eax, [D_SLL]
  imul eax, 205
  shr eax, 7
  cmp eax, 124
  jbe @f
  mov eax, 124
@@:
  cmp eax, edx
  jae @f
  mov eax, edx
@@:
  mov [D_SLL], eax
if NIGHT_MAPS > 0
  call sl_own
end if
  pop edx
  cmp edx, -4000
  jge @f
  mov edx, -4000
@@:
  cmp edx, 0x7000
  jle sl_put
sl_all:
  mov edx, 0x7FFF
sl_put:
  mov eax, [D_SLI]
  shl edx, 16
  mov dx, [D_SLL]
  mov [SLT+eax*4], edx
  inc eax
  jmp sl_next
sl_ret:
  popad
  ret

sl_flag:
  movzx ebx, word [SLU+eax*8+2]
  movzx edx, word [SLU+eax*8+4]
  mov eax, ebx
  imul eax, [D_NINVS]
  sar eax, 16
  mov [D_SLX], eax
  mov eax, edx
  imul eax, [D_NINVS]
  sar eax, 16
  mov [D_SLY], eax
  mov eax, [D_SLI]
  cmp word [SLU+eax*8+6], 0
  jne sl_good
  mov eax, 8
  call sl_height
  ; what lies two rows under its foot
  add edx, 2
  cmp edx, [D_NLH]
  jae sl_fg
  cmp ebx, [D_NLW]
  jae sl_fg
  imul edx, SURF_W
  add edx, ebx
  movzx eax, byte [OBJ+edx]
  movzx edx, byte [MLIT+edx]
  test eax, eax
  jz sl_fg
  cmp eax, 0xFF
  je sl_fl
  cmp eax, 0xC1
  je sl_fg
  cmp eax, 0xC0
  jne @f
  shl edx, 4
  movzx eax, word [NK+288]
  imul edx, eax
  shr edx, 16
  mov [D_SLZ], edx
  jmp sl_fg
@@:
  and eax, 0x3F
  cmp eax, 0x3F
  je sl_fg
  ; a wall or building: only the lights up on it
  mov esi, TOPMAP
  mov edi, HMAP
  mov dword [D_SLZ], -1
  call sl_map
  jmp sl_all
sl_fl:
  mov [D_SLL], edx
  jmp sl_all
sl_fg:
  call sl_both
  jmp sl_all
sl_good:
  ; goods in a building: the brightest of its floor around their foot (other goods may cover some),
  ; or what the building's own lamps throw on them
  push dword [D_SLX]
  push dword [D_SLY]
  mov [D_SLX], ebx
  mov [D_SLY], edx
  xor ecx, ecx
sl_gn:
  movsx eax, byte [sl_gx+ecx]
  movsx edx, byte [sl_gy+ecx]
  add eax, [D_SLX]
  add edx, [D_SLY]
  cmp eax, [D_NLW]
  jae sl_gx1
  cmp edx, [D_NLH]
  jae sl_gx1
  imul edx, SURF_W
  add edx, eax
  cmp byte [OBJ+edx], 0xFF
  jne sl_gx1
  movzx eax, byte [MLIT+edx]
  cmp eax, [D_SLL]
  jbe sl_gx1
  mov [D_SLL], eax
sl_gx1:
  inc ecx
  cmp ecx, 9
  jb sl_gn
  pop dword [D_SLY]
  pop dword [D_SLX]
if NIGHT_MAPS > 0
  call sl_store
end if
  jmp sl_all
sl_gx db 0, -8, 8, -15, 15, 0, 0, -8, 8
sl_gy db 2, -1, -1, -4, -4, 7, 13, 5, 5

if NIGHT_MAPS > 0
; the person esi stands in or on a building with a height map: its own lights (a chandelier, a torch by
; the walkway) reach them as they do its floor and walls, if they are brighter than [D_SLL]
sl_own:
  mov edx, [esi+0xD4]
  movzx eax, word [BIDMAP+edx*2]
  test eax, eax
  jz so_ret
  mov ecx, [M_NINST]
  mov edi, INSTS-32
so_find:
  dec ecx
  js so_ret
  add edi, 32
  cmp [edi+IN_BI], eax
  jne so_find
  push ebp
  ; its chest over the building's ground (px)
  movzx eax, byte [edi+IN_BH]
  mov ecx, [D_SLH]
  mov ebp, [LIFTX+ecx*4]
  sub ebp, [LIFTX+eax*4]
  add ebp, 14
  mov ebx, [edi+IN_MOD]
  xor ecx, ecx
  mov [D_SLS], ecx
so_l:
  cmp ecx, [ebx+MO_NLIT]
  jae so_sum
  push ecx
  mov edx, ecx
  shl edx, 5
  add edx, [ebx+MO_LIGHTS]
  ; how far (true px, squared: a micro unit 2.83, a px of height 1.155) against its reach, 1024ths
  movsx eax, word [esi+0xB6]
  sub eax, [edi+IN_CX]
  sub eax, [edx]
  imul eax, eax
  push eax
  movsx eax, word [esi+0xB8]
  sub eax, [edi+IN_CY]
  sub eax, [edx+4]
  imul eax, eax
  pop ecx
  add ecx, eax
  shl ecx, 3
  movzx eax, word [edx+18]
  sub eax, ebp
  imul eax, eax
  imul eax, 171
  shr eax, 7
  add eax, ecx
  mov ecx, [esp]
  call so_add
so_n:
  pop ecx
  inc ecx
  jmp so_l
; goods stand close together under one roof: evened out, and what the walls throw back reaches them all
ss_sum:
  pop ebp
  mov eax, [D_SLS]
  cmp eax, 1023
  jbe @f
  mov eax, 1023
@@:
  movzx eax, byte [LITLUT+eax]
  lea eax, [eax+eax*4]
  shr eax, 3
  mov ebx, [edi+IN_MOD]
  cmp dword [ebx+MO_NLIT], 0
  je so_put
  imul ebx, [edi+IN_LVL], 24
  shr ebx, 8
  add eax, ebx
  jmp so_put
so_sum:
  pop ebp
  mov eax, [D_SLS]
  cmp eax, 1023
  jbe @f
  mov eax, 1023
@@:
  movzx eax, byte [LITLUT+eax]
  cmp eax, 124
  jbe @f
  mov eax, 124
@@:
so_put:
  cmp eax, [D_SLL]
  jbe so_ret
  mov [D_SLL], eax
so_ret:
  ret

; light ecx (its record edx) of the building edi, eax true px (squared) away -> added to [D_SLS]
so_add:
  push ecx
  cmp eax, 0x3FFFFF
  jae sa_x
  movzx ecx, word [edx+14]
  imul ecx, ecx
  test ecx, ecx
  jz sa_x
  push edx
  shl eax, 10
  xor edx, edx
  div ecx
  pop edx
  cmp eax, 1024
  jae sa_x
  ; (1 - q)^2 x 1.25 / (1 + 5.67 q), as the building's own light was worked out
  push edx
  imul ecx, eax, 5805
  shr ecx, 10
  add ecx, 1024
  neg eax
  add eax, 1024
  imul eax, eax
  shr eax, 10
  imul eax, 320
  xor edx, edx
  div ecx
  pop edx
  ; its brightness, strength and flicker, how far it is up; 0.8: a person faces every way
  movzx ecx, word [edx+22]
  imul eax, ecx
  shr eax, 8
  movzx ecx, word [edx+8]
  imul eax, ecx
  shr eax, 8
  imul eax, [edi+IN_LVL]
  shr eax, 8
  imul eax, 205
  shr eax, 8
  push eax
  push ebx
  mov eax, [edi+IN_BI]
  shl eax, 2
  add eax, [esp+8]
  mov [D_NI], eax
  mov ebx, 256
  call NIGHT_FLICK
  sub ebx, 256
  movzx eax, word [edx+20]
  imul eax, ebx
  sar eax, 8
  add eax, 256
  pop ebx
  pop ecx
  imul eax, ecx
  sar eax, 8
  add [D_SLS], eax
sa_x:
  pop ecx
  ret

; the pile of goods whose foot is at screen place [D_SLX], [D_SLY]: the granary (19) or armoury (11) it is in
; is the nearest one, its floor 24 px up; that one's lamps -> [D_SLL], if they are brighter
sl_store:
  push ebp
  xor ebp, ebp
  mov eax, 80
  imul dword [D_ZE]
  shrd eax, edx, 16
  mov [D_SLS], eax
  mov eax, 24
  imul dword [D_ZE]
  shrd eax, edx, 16
  add [D_SLY], eax
  mov ecx, [M_NINST]
  mov edi, INSTS-32
ss_find:
  dec ecx
  js ss_found
  add edi, 32
  imul eax, [edi+IN_BI], 0x32C
  movzx eax, word [BUILDINGS+eax+0xD2]
  cmp eax, 19
  je @f
  cmp eax, 11
  jne ss_find
@@:
  mov eax, [edi+IN_CX]
  mov edx, [edi+IN_CY]
  mov ebx, [edi+IN_BH]
  call NIGHT_WORLD
  call NIGHT_SCREEN
  sub eax, [D_SLX]
  jns @f
  neg eax
@@:
  sub edx, [D_SLY]
  jns @f
  neg edx
@@:
  lea eax, [eax+edx*2]
  cmp eax, [D_SLS]
  jge ss_find
  mov [D_SLS], eax
  mov ebp, edi
  jmp ss_find
ss_found:
  mov edi, ebp
  pop ebp
  test edi, edi
  jz so_ret
  push ebp
  xor ecx, ecx
  mov [D_SLS], ecx
ss_l:
  mov ebx, [edi+IN_MOD]
  cmp ecx, [ebx+MO_NLIT]
  jae ss_sum
  push ecx
  mov esi, ecx
  shl esi, 5
  add esi, [ebx+MO_LIGHTS]
  mov eax, [edi+IN_CX]
  add eax, [esi]
  mov edx, [edi+IN_CY]
  add edx, [esi+4]
  mov ebx, [edi+IN_BH]
  call NIGHT_WORLD
  call NIGHT_SCREEN
  ; across and, twice as far as it looks, into the picture: true px
  sub eax, [D_SLX]
  sub edx, [D_SLY]
  mov ebp, edx
  cdq
  shl eax, 16
  idiv dword [D_ZE]
  imul eax, eax
  push eax
  mov eax, ebp
  cdq
  shl eax, 17
  idiv dword [D_ZE]
  imul eax, eax
  pop ebp
  add ebp, eax
  ; the pile's middle: 9 px over the floor
  movzx eax, word [esi+18]
  sub eax, 33
  imul eax, eax
  imul eax, 171
  shr eax, 7
  add eax, ebp
  mov edx, esi
  mov ecx, [esp]
  call so_add
  pop ecx
  inc ecx
  jmp ss_l
end if

; height eax (0..767) over the map's zero -> [D_SLZ], screen px
sl_height:
  push edx
  mov eax, [LIFTX+eax*4]
  imul dword [D_ZE]
  shrd eax, edx, 16
  mov [D_SLZ], eax
  pop edx
  ret

sl_both:
  mov esi, LMAP
  mov edi, HMAP+NMSZ*2
  call sl_map
  cmp dword [D_NHIT], 0
  je sl_mr
  mov esi, TOPMAP
  mov edi, HMAP
; the light map esi (its lights' heights at edi) at screen place [D_SLX], [D_SLY], for what is at
; height [D_SLZ] (-1: any) -> the brighter in [D_SLL], as T.nightApply's nt_slope
sl_map:
  mov eax, [D_SLX]
  mov ecx, [D_NNB]
  lea ecx, [ecx*8-9]
  cmp eax, ecx
  ja sl_mr
  mov edx, [D_SLY]
  mov ecx, [D_NNR]
  lea ecx, [ecx*8-9]
  cmp edx, ecx
  ja sl_mr
  mov ebx, 256
  cmp dword [D_SLZ], -1
  je sl_mb
  push edx
  shr edx, 3
  imul edx, [D_NNB]
  shr eax, 3
  add edx, eax
  mov ecx, [D_NNB]
  lea edi, [edi+edx*2]
  movzx eax, word [edi]
  movzx edx, word [edi+2]
  cmp eax, edx
  jae @f
  mov eax, edx
@@:
  movzx edx, word [edi+ecx*2]
  cmp eax, edx
  jae @f
  mov eax, edx
@@:
  movzx edx, word [edi+ecx*2+2]
  cmp eax, edx
  jae @f
  mov eax, edx
@@:
  mov ecx, eax
  mov eax, [D_SLZ]
  sub eax, ecx
  mov ebx, eax
  mov ecx, NK+304
  jns @f
  neg ebx
  mov ecx, NK+368
@@:
  movzx edx, word [ecx]
  sub ebx, edx
  jns @f
  xor ebx, ebx
@@:
  movzx edx, word [ecx+16]
  cmp ebx, edx
  jae sl_mpop
  movzx edx, word [ecx+32]
  imul ebx, edx
  shr ebx, 10
  neg ebx
  add ebx, 256
  pop edx
  add edx, eax
  jns @f
  xor edx, edx
@@:
  mov ecx, [D_NNR]
  lea ecx, [ecx*8-9]
  cmp edx, ecx
  jle sl_mb
  mov edx, ecx
sl_mb:
  ; blended between the four cells around it
  push ebx
  mov ebp, edx
  and ebp, 7
  shr edx, 3
  imul edx, [D_NNB]
  mov eax, [D_SLX]
  mov ecx, eax
  and ecx, 7
  shr eax, 3
  add edx, eax
  lea esi, [esi+edx*2]
  movzx eax, word [esi]
  movzx edx, word [esi+2]
  sub edx, eax
  imul edx, ecx
  sar edx, 3
  add eax, edx
  mov ebx, [D_NNB]
  lea esi, [esi+ebx*2]
  movzx ebx, word [esi]
  movzx edx, word [esi+2]
  sub edx, ebx
  imul edx, ecx
  sar edx, 3
  add ebx, edx
  sub ebx, eax
  imul ebx, ebp
  sar ebx, 3
  add eax, ebx
  pop ebx
  imul eax, ebx
  shr eax, 8
  cmp eax, [D_SLL]
  jle sl_mr
  mov [D_SLL], eax
sl_mr:
  ret
sl_mpop:
  pop edx
  ret
]]

-- in place of a call by which renderMap itself draws a person (all who do not stand on a building or
-- wall): x, y, width, height, the picture (and how far it is faded), its loop's unit at [esp+0x14]
T.unitCall = [[
  cmp dword [D_NON], 0
  jne @f
  jmp TARGET
@@:
  push ebp
  mov ebp, esp
  push ebx
  push esi
  push edi
  push ecx
  mov ecx, [ebp+8+4*ARGS+0x14]
  imul eax, ecx, 0x490
  cmp eax, esi
  je @f
  xor ecx, ecx
@@:
  mov eax, [ebp+8]
  mov edx, [ebp+12]
  mov ebx, [ebp+16]
  mov edi, [ebp+20]
  call NIGHT_UNIT+15
  mov ecx, [esp]
  repeat ARGS
  push dword [ebp+8+4*(ARGS-%)]
  end repeat
  call TARGET
  push eax
  call NIGHT_UNIT+20
  pop eax
  lea esp, [ebp-12]
  pop edi
  pop esi
  pop ebx
  pop ebp
  ret 4*ARGS
]]

-- round a call that draws one picture (gm, its number from 1, x, y, ...): flags, smoke, stones and
-- arrows in the air. +0 before it (edx: its first argument's address, ecx the routine's own), +5 after
-- it: what it changed is marked. On something marked it keeps that mark (a flag or smoke is lit as the
-- building it is on); a flag of a building with a height map is that building's, any other flag has the
-- light at the foot of its pole (a slot: T.nightUnit); fires and braziers burn by themselves (the last
-- two slots); elsewhere what flies is marked as in the air (0x700: T.nightFly's light), smoke and dust
-- not at all: lit as what is behind them, not as the burning arrow they trail. eax before +0: the
-- arguments the drawing routine takes, 5 for a see-through picture
T.pictureHook = [[
  jmp near eh_pre
  jmp near eh_post
  jmp near eh_strip
  jmp near eh_strip2

; a colour-indexed or see-through strip Building Overlays draws again (ebx x, edx y, ebp width, edi
; height): its pile of goods', else its building's: marked as T.overlayHook does
eh_strip:
  mov dword [D_EPH], 0
if GOODSMARK > 0
if NIGHT_MAPS > 0
  mov eax, [M_OVB]
  mov [GOODSMARK+24], eax
end if
  cmp dword [D_NON], 0
  je eh_ret
  mov dword [D_SLP], 0
  mov dword [D_EPF], 0
  cmp dword [GOODSMARK], 0
  je es_b
  lea eax, [edx+edi]
  call NIGHT_UNIT+25
  test eax, eax
  js es_b
  mov [D_SLP], eax
  movzx ecx, al
  imul ecx, ecx, 0x01010101
  movd xmm0, ecx
  pshufd xmm0, xmm0, 0
  movdqu [D_SLQ], xmm0
  shr eax, 8
  add eax, 0xFC
  shl eax, 8
  imul eax, eax, 0x10001
  mov [D_EPF], eax
  jmp es_go
es_b:
if NIGHT_MAPS > 0
  mov dword [M_OVB], 0
  mov eax, [GOODSMARK+12]
  dec eax
  cmp eax, 2000
  jae es_go
  mov ecx, eax
  shl ecx, 5
  mov ecx, [BREC+ecx+R_SEEN]
  test ecx, ecx
  jz es_go
  cmp ecx, [D_NDRN]
  jne es_go
  lea ecx, [eax+1]
  mov [M_OVB], ecx
  movzx ecx, al
  imul ecx, ecx, 0x01010101
  movd xmm0, ecx
  pshufd xmm0, xmm0, 0
  movdqa [M_OVQ], xmm0
  ; an animation with a surface of its own (a mill's sails)
  cmp dword [GOODSMARK+28], 2
  jne es_go
  imul eax, 0x32C
  movzx eax, word [BUILDINGS+eax+0xD2]
  cmp eax, 255
  ja es_go
  cmp dword [TYPEMOD+1024+eax*4], 0
  je es_go
  mov dword [D_EPK], 0x01000100
end if
es_go:
  mov eax, ebx
  mov ebx, ebp
  jmp eh_size
else
  ret
end if
eh_strip2:
  call eh_post
if (GOODSMARK > 0) & (NIGHT_MAPS > 0)
  mov dword [D_EPK], 0x02000200
  mov eax, [GOODSMARK+24]
  mov [M_OVB], eax
end if
  ret

eh_pre:
  mov dword [D_EPH], 0
  cmp dword [ecx+4], 1
  jne eh_ret
  mov ebx, eax
  mov eax, [edx]
  cmp eax, 0x100
  jae eh_ret
  mov dword [D_EPF], 0x07000700
  mov dword [D_SLP], 0
  cmp eax, 0xBD
  je eh_flag
  cmp eax, 0x4C
  je eh_flag
  cmp eax, 0xC9
  je eh_flag
  ; smoke
  cmp eax, 0x17
  je eh_none
  cmp eax, 0xA9
  je eh_none
  ; a brazier, flames
  mov ecx, 512+255
  cmp eax, 0x8A
  je eh_slot
  dec ecx
  cmp eax, 0x76
  je eh_slot
  cmp eax, 0x90
  je eh_slot
  cmp eax, 0x91
  je eh_slot
  ; see-through ones (5 arguments): dust and the smoke behind what flies, as smoke
  cmp ebx, 5
  je eh_none
  jmp eh_gm
eh_slot:
  mov [D_SLP], ecx
  push eax
  movzx eax, cl
  imul eax, eax, 0x01010101
  movd xmm0, eax
  pshufd xmm0, xmm0, 0
  movdqu [D_SLQ], xmm0
  shr ecx, 8
  add ecx, 0xFC
  shl ecx, 8
  imul ecx, ecx, 0x10001
  mov [D_EPF], ecx
  pop eax
  jmp eh_gm
eh_flag:
  mov dword [D_EPF], 0
if NIGHT_MAPS > 0
  cmp dword [M_OVB], 0
  jne eh_gm
end if
  push eax
  push ebp
  xor eax, eax
  xor ebp, ebp
  call NIGHT_UNIT+10
  mov ecx, eax
  pop ebp
  pop eax
  mov dword [D_SLFY], -1
  test ecx, ecx
  js eh_gm
  jmp eh_slot
eh_none:
  mov dword [D_EPF], 0
eh_gm:
  mov eax, [GMFIRST+eax*4]
  add eax, [edx+4]
  dec eax
  js eh_ret
  shl eax, 4
  movsx ebx, word [HDR+eax]
  movsx edi, word [HDR+eax+2]
  mov eax, [edx+8]
  mov edx, [edx+12]
eh_size:
  mov ecx, [ISZOOM2]
  neg ecx
  sbb ecx, ecx
  neg ecx
  sar eax, cl
  sar edx, cl
  shr ebx, cl
  shr edi, cl
  add ebx, 8
  shr ebx, 3
  inc ebx
  add edi, 2
  dec edx
  test eax, eax
  jns @f
  mov ecx, eax
  neg ecx
  shr ecx, 3
  sub ebx, ecx
  xor eax, eax
@@:
  test edx, edx
  jns @f
  add edi, edx
  xor edx, edx
@@:
  mov ecx, SURF_W
  sub ecx, eax
  js eh_ret
  shr ecx, 3
  cmp ebx, ecx
  jle @f
  mov ebx, ecx
@@:
  mov ecx, SURF_ROWS-1
  sub ecx, edx
  cmp edi, ecx
  jle @f
  mov edi, ecx
@@:
  cmp edi, 1
  jl eh_ret
  cmp ebx, 1
  jl eh_ret
  mov ecx, ebx
  imul ecx, edi
  cmp ecx, EPMAX
  ja eh_ret
  mov [D_EPX], eax
  mov [D_EPY], edx
  mov [D_EPW], ebx
  mov [D_EPH], edi
  imul edx, PITCH
  add edx, [SURFPTR]
  lea esi, [edx+eax*2]
  mov edx, EPBUF
ep_r:
  mov ecx, ebx
  mov eax, esi
@@:
  movdqu xmm0, [eax]
  movdqa [edx], xmm0
  add eax, 16
  add edx, 16
  dec ecx
  jnz @b
  add esi, PITCH
  dec edi
  jnz ep_r
eh_ret:
  ret

eh_post:
  mov edi, [D_EPH]
  test edi, edi
  jz eh_ret
  mov eax, [D_EPY]
  mov edx, eax
  imul eax, PITCH
  add eax, [SURFPTR]
  mov ecx, [D_EPX]
  lea esi, [eax+ecx*2]
  imul edx, SURF_W
  add edx, ecx
  lea ebx, [TAGS+edx*2]
  mov ecx, [CAMY]
  imul ecx, SURF_W
  sub edx, ecx
  sub edx, [CAMX]
  add edx, MLIT
if NIGHT_MAPS > 0
  mov [M_OVI], edx
end if
  mov [D_SLB], edx
  mov edx, EPBUF
  movd xmm7, dword [D_EPF]
  pshufd xmm7, xmm7, 0
eq_r:
  xor ecx, ecx
eq_8:
  movdqu xmm0, [esi+ecx]
  movdqa xmm1, [edx]
  movdqa xmm2, xmm1
  pcmpeqw xmm1, xmm0
  pmovmskb eax, xmm1
  cmp eax, 0xFFFF
  je eq_same
  movdqu xmm3, [ebx+ecx]
  cmp dword [D_SLP], 0
  je eq_noslot
  ; one with a light of its own, whatever is behind it; where its pole ends (its lowest row)
  cmp [D_SLFY], edi
  je @f
  mov [D_SLFY], edi
  not eax
  and eax, 0xFFFF
  bsf eax, eax
  add eax, ecx
  shr eax, 1
  mov [D_SLFX], eax
@@:
  mov eax, ecx
  shr eax, 1
  add eax, [D_SLB]
  cmp eax, MLIT
  jb @f
  cmp eax, MLIT+SURF_W*SURF_ROWS-8
  ja @f
  movdqa xmm4, xmm1
  packsswb xmm4, xmm4
  movq xmm5, qword [eax]
  pand xmm5, xmm4
  movdqu xmm2, [D_SLQ]
  pandn xmm4, xmm2
  por xmm4, xmm5
  movq qword [eax], xmm4
@@:
  movdqa xmm2, xmm7
  jmp eq_hash
eq_noslot:
if NIGHT_MAPS > 0
  cmp dword [M_OVB], 0
  je eq_in
  ; ... and whose it is
  mov eax, ecx
  shr eax, 1
  add eax, [M_OVI]
  cmp eax, MLIT
  jb @f
  cmp eax, MLIT+SURF_W*SURF_ROWS-8
  ja @f
  movdqa xmm4, xmm1
  packsswb xmm4, xmm4
  movq xmm5, qword [eax]
  pand xmm5, xmm4
  pandn xmm4, [M_OVQ]
  por xmm4, xmm5
  movq qword [eax], xmm4
@@:
  movd xmm2, dword [D_EPK]
  pshufd xmm2, xmm2, 0
  jmp eq_hash
eq_in:
end if
  ; the mark under it, where it still held
  movdqa xmm4, xmm2
  psrlw xmm4, 8
  pxor xmm2, xmm4
  pxor xmm2, xmm3
  pand xmm2, [NK+112]
  pxor xmm4, xmm4
  pcmpeqw xmm2, xmm4
  movdqa xmm5, [NK+112]
  pandn xmm5, xmm3
  pand xmm2, xmm5
  movdqa xmm5, xmm2
  pcmpeqw xmm5, xmm4
  pand xmm5, xmm7
  por xmm2, xmm5
eq_hash:
  ; its new colour's hash, none without a mark
  movdqa xmm4, xmm0
  psrlw xmm4, 8
  pxor xmm4, xmm0
  pand xmm4, [NK+112]
  pxor xmm5, xmm5
  pcmpeqw xmm5, xmm2
  por xmm2, xmm4
  pandn xmm5, xmm2
  pand xmm3, xmm1
  pandn xmm1, xmm5
  por xmm1, xmm3
  movdqu [ebx+ecx], xmm1
  mov dword [D_FLYT], 1
eq_same:
  add edx, 16
  add ecx, 16
  mov eax, ecx
  shr eax, 4
  cmp eax, [D_EPW]
  jb eq_8
if NIGHT_MAPS > 0
  add dword [M_OVI], SURF_W
end if
  add dword [D_SLB], SURF_W
  add esi, PITCH
  add ebx, SURF_W*2
  dec edi
  jnz eq_r
  ; a flag: the foot of its pole on the map picture
  mov ecx, [D_SLP]
  dec ecx
  cmp ecx, 511
  jae @f
  cmp word [SLU+ecx*8+8+6], 0
  jne @f
  mov eax, [D_SLFX]
  add eax, [D_EPX]
  sub eax, [CAMX]
  mov [SLU+ecx*8+8+2], ax
  mov eax, [D_EPY]
  add eax, [D_EPH]
  sub eax, [D_SLFY]
  sub eax, [CAMY]
  mov [SLU+ecx*8+8+4], ax
@@:
  mov dword [D_EPH], 0
  ret
]]

-- a call of routine TARGET with ARGS arguments, with T.pictureHook (PICH) round it
T.pictureCall = [[
  cmp dword [D_NON], 0
  jne @f
  jmp TARGET
@@:
  push ebp
  mov ebp, esp
  push ebx
  push esi
  push edi
  push ecx
  lea edx, [ebp+8]
  mov eax, ARGS
  call PICH
  mov ecx, [esp]
  repeat ARGS
  push dword [ebp+8+4*(ARGS-%)]
  end repeat
  call TARGET
  push eax
  call PICH+5
  pop eax
  lea esp, [ebp-12]
  pop edi
  pop esi
  pop ebx
  pop ebp
  ret 4*ARGS
]]

-- what flies (stones, arrows, smoke: entities 20 or more over their ground): the ground's light where
-- each stands, the less the higher it is, + 1 in FLYMAP's cells round where it is seen
T.nightFly = [[
  cmp dword [D_FLYN], 0
  je nf_ret
  pushad
  cld
  mov ecx, [D_NNB]
  imul ecx, [D_NNR]
  inc ecx
  shr ecx, 1
  mov edi, FLYMAP
  xor eax, eax
  rep stosd
  mov dword [D_NI], 1
  mov esi, ENTS+0x14+0xE8
nf_ent:
  mov eax, [D_NI]
  cmp eax, [D_NN]
  jae nf_x
  cmp word [esi+0x28], 0
  je nf_next
  mov eax, [esi+0x4C]
  cmp eax, NTILES
  jae nf_next
  ; a burning arrow or bolt: bright, however low
  movzx edx, word [esi+0xD0]
  movzx ecx, word [esi+0x2A]
  cmp ecx, 20
  je nf_bk
  movzx edx, word [esi+0xBC]
  cmp ecx, 1
  je nf_bk
  cmp ecx, 24
  je nf_bk
  xor edx, edx
nf_bk:
  mov [D_NFBR], edx
  movzx ebx, byte [HEIGHTS+eax]
  movsx ecx, word [esi+0x3C]
  sub ecx, ebx
  test edx, edx
  jz nf_lo
  test ecx, ecx
  jns nf_up
  xor ecx, ecx
nf_lo:
  cmp ecx, 20
  jl nf_next
nf_up:
  mov [D_NUP], ecx
  movsx eax, word [esi+0x38]
  movsx edx, word [esi+0x3A]
  call NIGHT_WORLD
  call NIGHT_SCREEN
  ; the ground's light there, none from 72 up
  mov ebp, 1
  sar eax, 3
  js nf_dark
  sar edx, 3
  js nf_dark
  cmp eax, [D_NNB]
  jge nf_dark
  cmp edx, [D_NNR]
  jge nf_dark
  mov ecx, 72
  sub ecx, [D_NUP]
  jle nf_dark
  imul edx, [D_NNB]
  add edx, eax
  movzx eax, word [LMAP+edx*2]
  imul eax, ecx
  shr eax, 6
  cmp eax, 128
  jbe @f
  mov eax, 128
@@:
  lea ebp, [eax+1]
nf_dark:
  cmp dword [D_NFBR], 0
  je @f
  mov ebp, 129
@@:
  mov ebx, [D_NUP]
  mov eax, [esi+0x4C]
  movzx eax, byte [HEIGHTS+eax]
  add ebx, eax
  cmp ebx, 767
  jbe @f
  mov ebx, 767
@@:
  movsx eax, word [esi+0x38]
  movsx edx, word [esi+0x3A]
  call NIGHT_WORLD
  call NIGHT_SCREEN
  sar eax, 3
  sar edx, 3
  lea ecx, [edx+3]
  mov [D_NTS], ecx
  sub edx, 5
nf_row:
  test edx, edx
  js nf_rn
  cmp edx, [D_NNR]
  jge nf_next
  mov ebx, edx
  imul ebx, [D_NNB]
  lea ebx, [FLYMAP+ebx*2]
  mov ecx, -4
nf_col:
  lea edi, [eax+ecx]
  cmp edi, [D_NNB]
  jae @f
  cmp [ebx+edi*2], bp
  jae @f
  mov [ebx+edi*2], bp
@@:
  inc ecx
  cmp ecx, 4
  jle nf_col
nf_rn:
  inc edx
  cmp edx, [D_NTS]
  jle nf_row
nf_next:
  add esi, 0xE8
  inc dword [D_NI]
  jmp nf_ent
nf_x:
  popad
nf_ret:
  ret
]]

-- once the night's lights are out: the mapped buildings' own lights on the ground round them
T.depthLight = [[
  pushad
  mov dword [M_I], 0
do_in:
  mov eax, [M_I]
  cmp eax, [M_NINST]
  jae do_ret
  shl eax, 5
  add eax, INSTS
  mov [M_IN], eax
  mov dword [M_L], 0
do_l:
  mov esi, [M_IN]
  mov ebx, [esi+IN_MOD]
  mov edi, [M_L]
  cmp edi, [ebx+MO_NLIT]
  jae do_next
  shl edi, 5
  add edi, [ebx+MO_LIGHTS]
  ; a real flame (it flickers in full): its colours keep near it; one burning on the ground also lights
  ; that round the building (a radius: the rest hang on walls or burn indoors)
  cmp word [edi+20], 256
  jb do_ln
  mov eax, [esi+IN_BI]
  shl eax, 2
  add eax, [M_L]
  mov [D_NI], eax
  mov ebx, 256
  call NIGHT_FLICK
  mov eax, ebx
  sub eax, 256
  movzx ecx, word [edi+20]
  imul eax, ecx
  sar eax, 8
  add eax, 256
  movzx ecx, word [edi+16]
  imul eax, ecx
  sar eax, 8
  imul eax, [esi+IN_LVL]
  sar eax, 8
  mov [M_GS], eax
  mov eax, [esi+IN_BI]
  inc eax
  mov [M_OWN], eax
  mov eax, [esi+IN_CX]
  add eax, [edi]
  mov [D_NMX], eax
  mov edx, [esi+IN_CY]
  add edx, [edi+4]
  mov [D_NMY], edx
  mov ebx, [esi+IN_BH]
  lea ecx, [ebx+14]
  cmp ecx, 255
  jbe @f
  mov ecx, 255
@@:
  mov [D_NHL], ecx
  call NIGHT_WORLD
  call NIGHT_SCREEN
  mov [D_NGX], eax
  mov [D_NGY], edx
  mov ecx, 32
  call NIGHT_MARK
  movzx ecx, word [edi+12]
  test ecx, ecx
  jz do_ln
  mov ebx, [M_GS]
  ; (the rays start at the flame, 14 up; its pool lies on the building's ground)
  mov dword [D_NHF], 14
  call NIGHT_PUT
  mov dword [D_NHF], 0
do_ln:
  inc dword [M_L]
  jmp do_l
do_next:
  inc dword [M_I]
  jmp do_in
do_ret:
  mov dword [M_OWN], 0
  popad
  ret
]]

-- after T.nightApply: the mapped buildings' flames and lit windows ([M_NG] pixels of the map picture)
T.depthGlow = [[
  pushad
  cld
  mov ecx, [M_NG]
  test ecx, ecx
  jz dg_ret
  cmp dword [D_GZF], 0
  je dg_ret
  cmp dword [D_NLW], 0
  je dg_ret
  mov esi, GLIST
  cmp dword [D_NSC], 0x10000
  jne dg_scaled
dg_l:
  movzx eax, word [esi]
  mov ebp, eax
  and eax, 0x7FFF
  movzx edx, word [esi+2]
  cmp eax, [D_PW]
  jae dg_n
  cmp edx, [D_PH]
  jae dg_n
  imul edx, PITCH
  add edx, [D_BASE]
  lea edi, [edx+eax*2]
  mov ebx, [esi+4]
  call dg_put
dg_n:
  add esi, 8
  dec ecx
  jnz dg_l
dg_ret:
  popad
  ret

; the picture is resampled: the first screen column and row of each of the map picture's
dg_scaled:
  push ecx
  mov edi, IXM
  mov ecx, [D_NLW]
  or eax, -1
  rep stosd
  mov edi, IYM
  mov ecx, [D_NLH]
  rep stosd
  mov ecx, [D_PW]
@@:
  dec ecx
  js @f
  mov eax, [XMAP+ecx*4]
  mov [IXM+eax*4], ecx
  jmp @b
@@:
  mov ecx, [D_PH]
dg_ys:
  dec ecx
  js @f
  mov eax, ecx
  mul dword [D_NSC]
  shrd eax, edx, 16
  cmp eax, [D_NLH]
  jae dg_ys
  mov [IYM+eax*4], ecx
  jmp dg_ys
@@:
  pop ecx
dg_sl:
  movzx ebp, word [esi]
  mov eax, ebp
  and eax, 0x7FFF
  movzx edx, word [esi+2]
  mov [M_PY], edx
  mov [M_PX], eax
  mov edx, [IYM+edx*4]
  mov eax, [IXM+eax*4]
  mov ebx, eax
  or ebx, edx
  js dg_sn
  mov [M_TX], eax
  mov [M_TY], edx
dg_sr:
  ; the screen rows, then columns, that show it
  mov eax, [M_TY]
  cmp eax, [D_PH]
  jae dg_sn
  mov ebx, eax
  mul dword [D_NSC]
  shrd eax, edx, 16
  cmp eax, [M_PY]
  jne dg_sn
  imul ebx, PITCH
  add ebx, [D_BASE]
  mov edx, [M_TX]
  lea edi, [ebx+edx*2]
@@:
  cmp edx, [D_PW]
  jae @f
  mov eax, [XMAP+edx*4]
  cmp eax, [M_PX]
  jne @f
  mov ebx, [esi+4]
  push edx
  call dg_put
  pop edx
  inc edx
  add edi, 2
  jmp @b
@@:
  inc dword [M_TY]
  jmp dg_sr
dg_sn:
  add esi, 8
  dec ecx
  jnz dg_sl
  popad
  ret

; colour bx at [edi]; bit 15 of ebp: half over what is there; only as far as it is up (the high word,
; 0..32), the night has fallen (+NLEV, 0..256) and the view is near (+GZF, 0..256)
dg_put:
  mov eax, ebx
  shr eax, 16
  movzx ebx, bx
  imul eax, [D_NLEV]
  imul eax, [D_GZF]
  add eax, 0x8000
  shr eax, 16
  jz dg_none
  mov [M_TA], eax
  test ebp, 0x8000
  jz @f
  mov edx, 0x7BDE
  cmp dword [COLORMODE], 0x565
  jne dg_pm
  mov edx, 0xF7DE
dg_pm:
  and ebx, edx
  shr ebx, 1
  movzx eax, word [edi]
  and eax, edx
  shr eax, 1
  add ebx, eax
@@:
  cmp dword [M_TA], 32
  jae dg_full
  push ecx
  push esi
  mov esi, 0x03E07C1F
  cmp dword [COLORMODE], 0x565
  jne @f
  mov esi, 0x07E0F81F
@@:
  movzx ebx, bx
  mov eax, ebx
  shl eax, 16
  or ebx, eax
  and ebx, esi
  movzx eax, word [edi]
  mov edx, eax
  shl edx, 16
  or eax, edx
  and eax, esi
  sub ebx, eax
  mov ecx, [M_TA]
  imul ebx, ecx
  shr ebx, 5
  add ebx, eax
  and ebx, esi
  mov eax, ebx
  shr eax, 16
  or ebx, eax
  pop esi
  pop ecx
dg_full:
  mov [edi], bx
dg_none:
  ret
]]

-- Night on the live minimaps (a match's, the editor's): the map picture the game has just copied onto
-- the screen is darkened a little toward blue, before the dots of units, animals and the view's frame
-- go on top. In drawMinimap: ebp + 8 / + 0xC the box's place, ebp - 0x14 / - 0x44 its size, + 0x18
-- its flags (2 = live), + 0x2C 0 (a saved or loaded map's little picture has another number and stays
-- as it is). MINI: masks and factors of red, green and blue, eight words each (NIGHT.mini), +144
-- whether there is anything to do. The rest that does not fill eight pixels is worked out first.
T.nightMini = [[
  cmp dword [MINI + 144], 0
  je nm_done
  cmp dword [ebp + 0x2C], 0
  jne nm_done
  test byte [ebp + 0x18], 2
  jz nm_done
  cmp dword [ebp - 0x14], 8
  jl nm_done
  cmp dword [ebp - 0x44], 0
  jle nm_done
  pushad
  mov edx, [MINIPITCH]
  mov edi, [ebp + 0x0C]
  imul edi, edx
  add edi, [MINIPITCH - 4]
  mov eax, [ebp + 8]
  lea edi, [edi + eax * 2]
  mov esi, [ebp - 0x14]
  mov ebx, [ebp - 0x44]
nm_row:
  movdqu xmm0, [edi + esi * 2 - 16]
  call nm_eight
  movdqa xmm7, xmm0
  xor ecx, ecx
  lea eax, [ecx + 8]
nm_run:
  movdqu xmm0, [edi + ecx * 2]
  call nm_eight
  movdqu [edi + ecx * 2], xmm0
  mov ecx, eax
  add eax, 8
  cmp eax, esi
  jle nm_run
  movdqu [edi + esi * 2 - 16], xmm7
  add edi, edx
  dec ebx
  jnz nm_row
  popad
nm_done:
  cmp byte [ALTR], 0
  jmp RESUME
nm_eight:
  movdqa xmm1, xmm0
  movdqa xmm2, xmm0
  pand xmm0, [MINI]
  pand xmm1, [MINI + 16]
  pand xmm2, [MINI + 32]
  psllw xmm2, 8
  pmulhuw xmm0, [MINI + 48]
  pmulhuw xmm1, [MINI + 64]
  pmulhuw xmm2, [MINI + 80]
  paddw xmm0, [MINI + 96]
  paddw xmm1, [MINI + 112]
  paddw xmm2, [MINI + 128]
  pand xmm0, [MINI]
  pand xmm1, [MINI + 16]
  psrlw xmm2, 8
  por xmm0, xmm1
  por xmm0, xmm2
  ret
]]

return T
