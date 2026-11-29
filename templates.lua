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
  LAYERS = 0x60,
}
T.DATA_SIZE = 0x200
-- one layer: +0 share bound (of 65536), +4 lowest fall speed, +8 fall speed range
-- (16.16 px per ms), +12 sway (px), +16 sway speed (1/65536 turns per ms), +20 wind factor
-- (16.16), +24 diameter (16.16 px), +28 the 8 mask pointers (diameter 1 to 8)
T.LAYER_SIZE = 0x40
T.MAX_LAYERS = 4
-- one particle: +0 x, +4 y (16.16 px on the map picture), +8 fall speed (16.16 px per ms),
-- +12 sway phase, +16 layer, +20 mask (0 = no particle in this slot)
T.PART_SIZE = 0x20
T.MAX_SIZE = 8

-- Replaces `mov [esp+4], eax / je` in renderDisplayElements, after its timeGetTime call
-- (eax = the time). The map picture is final here (Smooth Zoom calls the function after its
-- enlargement); the display elements, menus and HUD are drawn after it.
T.hook = [[
  mov [esp+4], eax
  pushad
  call DRAW
  popad
  cmp esi, ecx
  je RDE_EMPTY
  jmp RDE_BACK
]]

-- Steps lua every 100 ms, moves the particles and draws them on the map picture.
T.draw = [[
  cmp dword [D_ON], 0
  je wx_ret
  cmp dword [GAMEMODE], 1
  je wx_ret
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
  cmp ebp, 4056
  jg wx_ret
  cmp ebx, 1
  jl wx_ret
  cmp ebx, 2040
  jg wx_ret
  mov [D_W], ebp
  mov [D_H], ebx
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
  mov edx, [esi+4]
  sar edx, 16
  mov edi, [esi+20]
  call wx_blit
wx_next:
  add esi, 32
  jmp wx_loop
wx_ret:
  ret

; ecx = left, edx = top, edi = mask (+0 width, +4 height, +8 alpha bytes 0..32)
wx_blit:
  push esi
  lea esi, [edi+8]
  mov ebx, [edi+4]
wx_row:
  test ebx, ebx
  jz wx_bend
  cmp edx, 0
  jl wx_rowskip
  cmp edx, [D_H]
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
  test eax, eax
  jz wx_cnext
  cmp ecx, 0
  jl wx_cnext
  cmp ecx, [D_W]
  jge wx_cnext
  push edx
  push edi
  mov [D_A], eax
  movzx edx, word [ebp+ecx*2]
  mov edi, edx
  mov eax, edx
  shl eax, 16
  or eax, edx
  and eax, [D_MSPREAD]
  mov edx, 32
  sub edx, [D_A]
  imul eax, edx
  mov edx, [D_CSPREAD]
  imul edx, [D_A]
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

; a new particle in slot esi above the picture
wx_spawn_top:
  call wx_spawn
  call wx_rand
  and eax, 63
  mov edx, [esi+20]
  add eax, [edx+4]
  neg eax
  shl eax, 16
  mov [esi+4], eax
  ret

; a new particle in slot esi anywhere on the picture
wx_spawn_any:
  call wx_spawn
  call wx_rand
  xor edx, edx
  div dword [D_H]
  shl edx, 16
  mov [esi+4], edx
  ret

; layer, x, fall speed, phase and mask of a new particle in slot esi (changes eax, ecx, edx, edi)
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
  mov eax, [edi+24]
  mul dword [D_SIZE]
  shrd eax, edx, 16
  mov ecx, eax
  call wx_rand
  and eax, 0xFFFF
  add eax, ecx
  shr eax, 16
  cmp eax, 1
  jge wx_szlo
  mov eax, 1
wx_szlo:
  cmp eax, MAX_SIZE
  jle wx_szhi
  mov eax, MAX_SIZE
wx_szhi:
  mov edx, [edi+28+eax*4-4]
  mov [esi+20], edx
  ret
]]

return T
