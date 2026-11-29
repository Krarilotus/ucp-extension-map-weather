-- Assembly for Map Weather. Every name in capitals is a value the module passes in
-- (core.allocateAssembly writes them as constants in front of the script). Labels carry a
-- per-script prefix, so no script depends on fasm's local-label rules.

local T = {}

-- Data block offsets, shared with init.lua.
T.OFF = {
  ON = 0x00, NOW = 0x04, NEXT = 0x08, RNG = 0x0C, AEND = 0x10, CEND = 0x14,
  SPEED = 0x18, SIZE = 0x1C, WIND = 0x20, W = 0x24, H = 0x28,
  C565 = 0x2C, C555 = 0x30, NLAYERS = 0x34, DT = 0x38, BASE = 0x3C,
  MSPREAD = 0x40, CSPREAD = 0x44, ABIT = 0x48, TIME = 0x4C, A = 0x50, RESET = 0x54,
  SCALE = 0x58, PW = 0x5C, PH = 0x60,
  LAYERS = 0x80,
}
T.DATA_SIZE = 0x180
-- one layer: +0 share bound (of 65536), +4 lowest fall speed, +8 fall speed range
-- (16.16 px per ms), +12 sway (px), +16 sway speed (1/65536 turns per ms), +20 wind factor
-- (16.16), +24 alpha (0..1024), +28 mask table, +32 smallest width, +36 width range (16.16 px)
T.LAYER_SIZE = 0x40
T.MAX_LAYERS = 4
-- one particle: +0 x, +4 y (16.16 screen px), +8 fall speed (16.16 px per ms), +12 sway
-- phase, +16 layer, +20 width (16.16 px, 0 = no particle in this slot), +24 life (0..1024)
T.PART_SIZE = 0x20
-- masks: widths 1 to 16 pixels in quarter steps; +0 width, +4 height, +8 coverage bytes 0..32
T.MASK_STEPS = 61
T.MASK_MAX = 16
-- a particle fades in or out over 1024 ms
T.LIFE = 1024

-- Runs as a Map Render layer, on the map picture before the overlays and screen texts. Steps
-- lua every 100 ms and moves the particles in screen pixels. It draws them on the map picture
-- at its scale (map picture pixels per screen pixel), so they keep their place and size on the
-- screen when a zoom module enlarges or shrinks the picture afterwards.
T.draw = [[
  cmp dword [D_ON], 0
  je wx_ret
  cmp dword [GAMEMODE], 1
  je wx_ret
  call dword [TIMEGET]
  mov [D_TIME], eax
  mov ecx, eax
  sub ecx, [D_NOW]
  mov [D_NOW], eax
  cmp ecx, 100
  jbe wx_dtok
  mov ecx, 100
wx_dtok:
  mov [D_DT], ecx
  cmp dword [D_NEXT], 0
  je wx_step
  mov edx, eax
  sub edx, [D_NEXT]
  js wx_nostep
wx_step:
  add eax, 100
  or eax, 1
  mov [D_NEXT], eax
  call PAD
wx_nostep:
  cmp dword [D_ON], 0
  je wx_ret
  cmp dword [D_RESET], 0
  je wx_noreset
  mov edi, PARTS
  mov ecx, PARTS_DW
  xor eax, eax
  cld
  rep stosd
  mov [D_RESET], eax
wx_noreset:
  mov ebp, [RESX]
  mov ebx, [RESY]
  cmp dword [HUDFLAG], 2
  je wx_full
  sub ebx, 0x80
wx_full:
  cmp ebp, 1
  jl wx_ret
  cmp ebp, SURF_W
  jg wx_ret
  cmp ebx, 1
  jl wx_ret
  cmp ebx, SURF_ROWS
  jg wx_ret
  mov [D_W], ebp
  mov [D_H], ebx
  mov ecx, [SCALE]
  cmp ecx, 0x400
  jb wx_ret
  cmp ecx, 0x40000
  ja wx_ret
  mov [D_SCALE], ecx
  mov eax, ebp
  imul eax, ecx
  shr eax, 16
  mov edx, SURF_W
  sub edx, [CAMX]
  cmp eax, edx
  jle wx_pwok
  mov eax, edx
wx_pwok:
  test eax, eax
  jle wx_ret
  mov [D_PW], eax
  mov eax, ebx
  imul eax, ecx
  shr eax, 16
  mov edx, SURF_ROWS
  sub edx, [CAMY]
  cmp eax, edx
  jle wx_phok
  mov eax, edx
wx_phok:
  test eax, eax
  jle wx_ret
  mov [D_PH], eax
  mov edi, [SURFPTR]
  test edi, edi
  jz wx_ret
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
  cmp dword [COLORMODE], 0x565
  je wx_cols
  mov dword [D_MSPREAD], 0x03E07C1F
  mov eax, [D_C555]
  mov [D_CSPREAD], eax
  mov dword [D_ABIT], 0x8000
wx_cols:
  mov esi, PARTS
wx_loop:
  cmp esi, [D_CEND]
  jae wx_ret
  cmp dword [esi+20], 0
  jne wx_live
  cmp esi, [D_AEND]
  jae wx_next
  call wx_spawn_any
wx_live:
  ; slots below the active count fade in, the others fade out and are emptied
  mov eax, [D_DT]
  cmp esi, [D_AEND]
  jae wx_out
  add eax, [esi+24]
  cmp eax, LIFE
  jbe wx_life
  mov eax, LIFE
  jmp wx_life
wx_out:
  mov ecx, [esi+24]
  sub ecx, eax
  jle wx_kill
  mov eax, ecx
wx_life:
  mov [esi+24], eax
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
  mov eax, [esi]
  sar eax, 16
  cmp eax, -16
  jge wx_xleft
  mov eax, [D_W]
  add eax, 32
  shl eax, 16
  add [esi], eax
  jmp wx_xok
wx_xleft:
  mov ecx, [D_W]
  add ecx, 16
  cmp eax, ecx
  jl wx_xok
  mov eax, [D_W]
  add eax, 32
  shl eax, 16
  sub [esi], eax
wx_xok:
  mov eax, [esi+4]
  sar eax, 16
  cmp eax, [D_H]
  jl wx_show
  cmp esi, [D_AEND]
  jae wx_kill
  call wx_spawn_top
  jmp wx_show
wx_kill:
  mov dword [esi+20], 0
  jmp wx_next
wx_show:
  mov edi, [esi+16]
  ; strength: life x layer alpha (0..1024)
  mov eax, [esi+24]
  imul eax, [edi+24]
  shr eax, 10
  jz wx_next
  mov [D_A], eax
  ; width now: particle width x state size x scale (16.16 map picture px)
  mov eax, [esi+20]
  mul dword [D_SIZE]
  shrd eax, edx, 16
  mul dword [D_SCALE]
  shrd eax, edx, 16
  ; narrower than one map picture pixel: drawn one pixel wide, with the strength cut by the
  ; area it would cover, so an enlarged picture shows it no bigger or brighter
  cmp eax, 0x10000
  jae wx_wide
  mov ecx, eax
  mov edx, [D_A]
  imul edx, ecx
  shr edx, 16
  imul edx, ecx
  shr edx, 16
  test edx, edx
  jz wx_next
  mov [D_A], edx
  mov eax, ecx
wx_wide:
  ; in quarter pixels
  shr eax, 14
  cmp eax, 4
  jge wx_szlo
  mov eax, 4
wx_szlo:
  cmp eax, MASK_MAX*4
  jle wx_szhi
  mov eax, MASK_MAX*4
wx_szhi:
  mov edx, [edi+28]
  mov ebx, [edx+eax*4-16]
  ; place: screen position with sway, times the scale
  mov eax, [D_TIME]
  imul eax, [edi+16]
  add eax, [esi+12]
  shr eax, 8
  and eax, 0xFF
  mov eax, [SINE+eax*4]
  imul eax, [edi+12]
  sar eax, 16
  mov ecx, [esi]
  sar ecx, 16
  add ecx, eax
  imul ecx, [D_SCALE]
  sar ecx, 16
  mov edx, [esi+4]
  sar edx, 16
  imul edx, [D_SCALE]
  sar edx, 16
  mov edi, ebx
  call wx_blit
wx_next:
  add esi, 32
  jmp wx_loop
wx_ret:
  ret

; ecx = left, edx = top (map picture px), edi = mask, [D_A] = strength
wx_blit:
  push esi
  lea esi, [edi+8]
  mov ebx, [edi+4]
wx_row:
  test ebx, ebx
  jz wx_bend
  cmp edx, 0
  jl wx_rowskip
  cmp edx, [D_PH]
  jge wx_bend
  mov ebp, edx
  imul ebp, ebp, PITCH
  add ebp, [D_BASE]
  push ecx
  push ebx
  mov ebx, [edi]
wx_col:
  movzx eax, byte [esi]
  inc esi
  imul eax, [D_A]
  shr eax, 10
  jz wx_cnext
  cmp ecx, 0
  jl wx_cnext
  cmp ecx, [D_PW]
  jge wx_cnext
  push edx
  push edi
  push eax
  movzx edx, word [ebp+ecx*2]
  mov edi, edx
  mov eax, edx
  shl eax, 16
  or eax, edx
  and eax, [D_MSPREAD]
  pop edx
  push edx
  neg edx
  add edx, 32
  imul eax, edx
  pop edx
  imul edx, [D_CSPREAD]
  add eax, edx
  shr eax, 5
  and eax, [D_MSPREAD]
  mov edx, eax
  shr edx, 16
  or eax, edx
  and edi, [D_ABIT]
  or eax, edi
  mov [ebp+ecx*2], ax
  pop edi
  pop edx
wx_cnext:
  inc ecx
  dec ebx
  jnz wx_col
  pop ebx
  pop ecx
  jmp wx_rownext
wx_rowskip:
  add esi, [edi]
wx_rownext:
  inc edx
  dec ebx
  jmp wx_row
wx_bend:
  pop esi
  ret

; xorshift32 in eax (changes edx)
wx_rand:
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

; a new particle in slot esi above the picture, at full strength
wx_spawn_top:
  call wx_spawn
  mov dword [esi+24], LIFE
  call wx_rand
  and eax, 63
  add eax, 64
  neg eax
  shl eax, 16
  mov [esi+4], eax
  ret

; a new particle in slot esi anywhere on the picture, fading in
wx_spawn_any:
  call wx_spawn
  mov dword [esi+24], 0
  call wx_rand
  xor edx, edx
  div dword [D_H]
  shl edx, 16
  mov [esi+4], edx
  ret

; layer, x, fall speed, phase and width of a new particle in slot esi (changes eax, ecx, edx, edi)
wx_spawn:
  call wx_rand
  and eax, 0xFFFF
  mov edi, D_LAYERS
  mov ecx, [D_NLAYERS]
wx_lay:
  cmp eax, [edi]
  jb wx_layok
  add edi, LAYER_SIZE
  dec ecx
  jnz wx_lay
  sub edi, LAYER_SIZE
wx_layok:
  mov [esi+16], edi
  call wx_rand
  xor edx, edx
  div dword [D_W]
  shl edx, 16
  mov [esi], edx
  call wx_rand
  mov [esi+12], eax
  shr eax, 16
  mul dword [edi+8]
  shrd eax, edx, 16
  add eax, [edi+4]
  mov [esi+8], eax
  call wx_rand
  shr eax, 16
  mul dword [edi+36]
  shrd eax, edx, 16
  add eax, [edi+32]
  or eax, 1
  mov [esi+20], eax
  ret
]]

return T
