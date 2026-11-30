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
}
T.DATA_SIZE = 0x200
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
-- (16.16), +24 alpha (0..1024), +28 mask table, +32 smallest width, +36 width range (16.16 px)
T.LAYER_SIZE = 0x40
T.MAX_LAYERS = 4
-- one particle: +0 x, +4 y (16.16 screen px), +8 fall speed (16.16 px per ms), +12 sway
-- phase (its top 7 bits set its sway speed, the next 7 its sway width), +16 layer, +20 width
-- (16.16 px, 0 = no particle in this slot), +24 life (0..1024)
T.PART_SIZE = 0x20
-- masks: widths 1 to 16 pixels in quarter steps; +0 width, +4 height, +8 highest coverage, +12
-- and +16 its column and row, +20 coverage bytes 0..32
T.MASK_STEPS = 61
T.MASK_MAX = 16
-- a particle fades in or out over 1024 ms
T.LIFE = 1024

-- The layer is six scripts, each assembled on its own with only the values it uses: FASM gets a
-- fixed 64 KB for source, names and output, and every name takes some of it.

-- The layer routine: runs on the map picture before the overlays and screen texts. Steps lua
-- every 100 ms, checks the screen, then goes on to T.view.
T.frame = [[
  cmp dword [D_ON], 0
  je fr_ret
  cmp dword [GAMEMODE], 1
  je fr_ret
  call dword [TIMEGET]
  mov ecx, eax
  sub ecx, [D_NOW]
  mov [D_NOW], eax
  cmp ecx, LIFE
  jbe fr_rdt
  mov ecx, LIFE
fr_rdt:
  mov [D_RDT], ecx
  cmp ecx, 100
  jbe fr_dtok
  mov ecx, 100
fr_dtok:
  ; motion time: real time x the speed set by lua
  imul ecx, [D_SPD]
  add ecx, [D_FRAC]
  mov edx, ecx
  and edx, 0xFFFF
  mov [D_FRAC], edx
  shr ecx, 16
  mov [D_DT], ecx
  add [D_CLK], ecx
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
  cmp dword [D_ON], 0
  je fr_ret
  cmp dword [D_RESET], 0
  je fr_noreset
  mov edi, PARTS
  mov ecx, PARTS_DW
  xor eax, eax
  cld
  rep stosd
  mov [D_RESET], eax
fr_noreset:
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
fr_ret:
  ret
]]

-- The picture's scale and the drawing factors for this frame, then T.particles. Particles are
-- drawn on the map picture at their place times its scale (map picture pixels per screen
-- pixel). Where the picture is shrunk by taking one pixel per screen pixel, each mask pixel covers
-- every picture pixel its screen pixel can be taken from, so the screen shows the mask as drawn.
T.view = [[
  mov ecx, [SCALE]
  cmp ecx, 0x400
  jb vw_ret
  cmp ecx, 0x40000
  ja vw_ret
  ; width factor (16.16): the world's enlargement (zoom, at least 1) times the scale
  mov eax, [ZOOM]
  cmp eax, 0x10000
  jae vw_zlo
  mov eax, 0x10000
vw_zlo:
  cmp eax, 0x100000
  ja vw_ret
  mov dword [D_CELL], 0x10000
  mov dword [D_ADD], 0
  mov [D_PLACE], ecx
  cmp ecx, 0x10000
  jbe vw_fac
  cmp dword [SMOOTH], 0
  je vw_cells
  ; shrunk and blended: one scale step wider
  mov [D_ADD], ecx
  jmp vw_fac
vw_cells:
  ; shrunk by taking pixels: the mask stays in screen pixels, one cell per screen pixel
  mov [D_CELL], ecx
  mov dword [D_PLACE], 0x10000
  mov [D_FAC], eax
  jmp vw_facok
vw_fac:
  cmp eax, 0x10000
  je vw_fac1
  ; zoom and scale are rounded separately; their product is snapped to 1/1024 (Smooth Zoom's
  ; views give exactly 1 or 1/2)
  mul ecx
  shrd eax, edx, 16
  add eax, 32
  and eax, 0xFFFFFFC0
  mov [D_FAC], eax
  jmp vw_facok
vw_fac1:
  mov [D_FAC], ecx
vw_facok:
  mov eax, ebp
  imul eax, ecx
  shr eax, 16
  mov edx, SURF_W
  sub edx, [CAMX]
  cmp eax, edx
  jle vw_pwok
  mov eax, edx
vw_pwok:
  test eax, eax
  jle vw_ret
  mov [D_PW], eax
  mov eax, ebx
  imul eax, ecx
  shr eax, 16
  mov edx, SURF_ROWS
  sub edx, [CAMY]
  cmp eax, edx
  jle vw_phok
  mov eax, edx
vw_phok:
  test eax, eax
  jle vw_ret
  mov [D_PH], eax
  mov edi, [SURFPTR]
  test edi, edi
  jz vw_ret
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
  je vw_cols
  mov dword [D_MSPREAD], 0x03E07C1F
  mov eax, [D_C555]
  mov [D_CSPREAD], eax
  mov dword [D_ABIT], 0x8000
  mov dword [D_XK], X555
vw_cols:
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

-- Moves, fades and respawns every particle in screen pixels; T.show draws each. Particles stay
-- with the map: each frame they move against the view's move (Map Render's viewX/viewY, halved in
-- the zoomed-out view, divided by the scale). A frame with a new scale or zoomed-out view, or a
-- jump of more than 256 picture pixels or of half the picture, moves nothing. Particles live in
-- columns -16 to width + 16 and rows -64 to height + 64 and wrap around in both, so the strip the
-- view uncovers gets the particles of the strip it leaves. One that falls out at the bottom comes
-- back as a new particle at the top. With STORM, particles move through an
-- eddy field on the map while [D_MOVE] is set: three waves of the sine table (512 px across,
-- 512 px down, 1024 px along the diagonal) whose phases in time lua sets. Across: turbulence x
-- (3 x down wave + diagonal) / 4 joins the wind. Up: the fall is scaled by 1 - lift x (3 x across
-- wave + diagonal) / 4, from 16 px above the picture.
T.particles = [[
  ; the view's move since the last frame in picture pixels: ecx across, edx down
  mov eax, [VIEWX]
  mov edx, [VIEWY]
  cmp dword [ZOOMOUT], 0
  je pt_vfull
  sar eax, 1
  sar edx, 1
pt_vfull:
  mov ecx, eax
  sub ecx, [D_VX]
  mov [D_VX], eax
  mov eax, edx
  sub edx, [D_VY]
  mov [D_VY], eax
  xor eax, eax
  mov [D_SHX], eax
  mov [D_SHY], eax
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
  jns pt_vax
  neg edx
pt_vax:
  mov edi, [D_W]
  shl edi, 15
  cmp edx, edi
  jae pt_vdone
  mov edx, eax
  test edx, edx
  jns pt_vay
  neg edx
pt_vay:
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
  jbe pt_cend
  mov [D_CEND], eax
pt_cend:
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
  mov eax, [D_SHX]
  sub [esi], eax
  mov eax, [D_SHY]
  sub [esi+4], eax
if STORM
  cmp dword [D_MOVE], 0
  jne pt_storm
end if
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
pt_wrap:
  mov eax, [esi]
  sar eax, 16
  cmp eax, -16
  jge pt_xleft
  mov eax, [D_W]
  add eax, 32
  shl eax, 16
  add [esi], eax
  jmp pt_xok
pt_xleft:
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
  jge pt_ybelow
  mov eax, [D_H]
  add eax, 128
  shl eax, 16
  add [esi+4], eax
  jmp pt_show
pt_ybelow:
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
  jl pt_sfall
  mov eax, [D_LIFT]
  imul ecx
  shrd eax, edx, 16
  sub ebx, eax
pt_sfall:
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
  jmp pt_wrap
end if
]]

-- Draws the particle in slot esi. Its size follows the world on the screen where it is enlarged
-- (Map Render's zoom above 1) and keeps its screen size elsewhere.
T.show = [[
  mov edi, [esi+16]
  ; strength: life x layer alpha (0..1024)
  mov eax, [esi+24]
  imul eax, [edi+24]
  shr eax, 10
  jz sh_ret
  mov [D_A], eax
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

T.blit = [[
; ecx = left, edx = top (cells), edi = mask, [D_A] = strength. Cell n spans the picture pixels
; from n x cell up to (n + 1) x cell.
  cmp dword [D_CELL], 0x10000
  jne bl_cells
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
  lea esi, [edi+20+ebx]
  add esi, ebp
  imul edx, edx, PITCH
  mov edi, [D_BASE]
  add edi, edx
  lea edi, [edi+ecx*2]
bf_row:
  push esi
  push edi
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
bl_cells:
  push esi
  lea esi, [edi+20]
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

return T
