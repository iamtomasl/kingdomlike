default rel

%include "ecs.inc"
%include "platform.inc"
%include "game.inc"
%include "components.inc"
%include "animations.inc"

extern ecs_get
extern ecs_view_init
extern ecs_view_next
extern platform_draw_texture
extern camera_x
extern animations

global system_render
global render_ground

TILE_SIZE           equ 32
TILE_HEIGHT         equ 16
TILE_SIZE_F32       equ __?float32?__(32.0)
TILE_HEIGHT_F32     equ __?float32?__(16.0)

; struct RenderLocals { View view; PlatformRect source; PlatformRect destination; }
struc RenderLocals
    .view:          resb View_size
    .source:        resb PlatformRect_size
    .destination:   resb PlatformRect_size
endstruc

section .rodata
align 4
render_required: dd COMPONENT_SPRITE, COMPONENT_POSITION
half:            dd 0.5
surface_source:  dd 0.0, 24.0, 32.0, 16.0
dirt_source:     dd 32.0, 24.0, 32.0, 16.0

section .text

; void system_render(void *sheet)
;   rbx = entity, r12 = sheet, r13 = layer, r14 = sprite
system_render:
    push rbp
    mov rbp, rsp
    push rbx
    push r12
    push r13
    push r14
    sub rsp, RenderLocals_size + 8

    mov r12, rdi
    xor r13d, r13d

.layer:
    ; void ecs_view_init(View *view, const u32 *required, u32 required_count,
    ;                    const u32 *excluded, u32 excluded_count)
    lea rdi, [rsp + RenderLocals.view]
    lea rsi, [render_required]
    mov edx, 2
    xor ecx, ecx
    xor r8d, r8d
    call ecs_view_init

.entity:
    ; Entity ecs_view_next(View *view)
    lea rdi, [rsp + RenderLocals.view]
    call ecs_view_next
    test eax, eax
    jz .next_layer
    mov ebx, eax

    ; void *ecs_get(Entity e, u32 component)
    mov edi, ebx
    mov esi, COMPONENT_SPRITE
    call ecs_get
    movzx ecx, byte [rax + Sprite.layer]
    cmp ecx, r13d
    jne .entity
    mov r14, rax

    ; source: the animation's first frame, moved right by frame * width
    mov eax, [r14 + Sprite.animation]
    imul eax, eax, Animation_size
    lea rcx, [animations]
    add rcx, rax
    movups xmm0, [rcx + Animation.x]
    movups [rsp + RenderLocals.source], xmm0
    cvtsi2ss xmm1, dword [r14 + Sprite.frame]
    mulss xmm1, [rcx + Animation.width]
    addss xmm1, [rsp + RenderLocals.source + PlatformRect.x]
    movss [rsp + RenderLocals.source + PlatformRect.x], xmm1

    ; void *ecs_get(Entity e, u32 component)
    mov edi, ebx
    mov esi, COMPONENT_POSITION
    call ecs_get

    ; destination: bottom center at the position, snapped to whole pixels on screen
    movss xmm2, [rsp + RenderLocals.source + PlatformRect.w]
    movss xmm3, [rsp + RenderLocals.source + PlatformRect.h]
    movaps xmm0, xmm2
    mulss xmm0, [half]
    movss xmm1, [rax + Position.x]
    subss xmm1, xmm0
    subss xmm1, [camera_x]
    cvtss2si ecx, xmm1
    cvtsi2ss xmm1, ecx
    movss [rsp + RenderLocals.destination + PlatformRect.x], xmm1
    movss xmm1, [rax + Position.y]
    subss xmm1, xmm3
    movss [rsp + RenderLocals.destination + PlatformRect.y], xmm1
    movss [rsp + RenderLocals.destination + PlatformRect.w], xmm2
    movss [rsp + RenderLocals.destination + PlatformRect.h], xmm3

    ; translate the sprite's flip flag into the platform's
    xor ecx, ecx
    mov eax, PLATFORM_FLIP_X
    test byte [r14 + Sprite.flags], SPRITE_FLIP_X
    cmovnz ecx, eax

    ; void platform_draw_texture(void *texture, const PlatformRect *source,
    ;                            const PlatformRect *destination, u32 flags)
    mov rdi, r12
    lea rsi, [rsp + RenderLocals.source]
    lea rdx, [rsp + RenderLocals.destination]
    call platform_draw_texture
    jmp .entity

.next_layer:
    inc r13d
    cmp r13d, LAYER_COUNT
    jb .layer
    
    add rsp, RenderLocals_size + 8
    pop r14
    pop r13
    pop r12
    pop rbx
    pop rbp
    ret

; void render_ground(void *sheet)
;   rbx = tile x on screen, r12 = sheet, r13 = tile y on screen
render_ground:
    push rbp
    mov rbp, rsp
    push rbx
    push r12
    push r13
    sub rsp, PlatformRect_size + 8

    mov r12, rdi
    mov dword [rsp + PlatformRect.w], TILE_SIZE_F32
    mov dword [rsp + PlatformRect.h], TILE_HEIGHT_F32

    ; start at the tile under the screen's left edge, snapped to whole pixels
    cvtss2si eax, [camera_x]
    and eax, TILE_SIZE - 1
    neg eax
    mov ebx, eax

.column:
    cvtsi2ss xmm0, ebx
    movss [rsp + PlatformRect.x], xmm0
    mov dword [rsp + PlatformRect.y], GROUND_Y_F32

    ; void platform_draw_texture(void *texture, const PlatformRect *source,
    ;                            const PlatformRect *destination, u32 flags)
    mov rdi, r12
    lea rsi, [surface_source]
    mov rdx, rsp
    xor ecx, ecx
    call platform_draw_texture

    ; fill the rest of the column, below the surface, with dirt
    mov r13d, GROUND_Y + TILE_HEIGHT

.dirt:
    cmp r13d, LOGICAL_HEIGHT
    jge .next_column
    cvtsi2ss xmm0, r13d
    movss [rsp + PlatformRect.y], xmm0

    ; void platform_draw_texture(void *texture, const PlatformRect *source,
    ;                            const PlatformRect *destination, u32 flags)
    mov rdi, r12
    lea rsi, [dirt_source]
    mov rdx, rsp
    xor ecx, ecx
    call platform_draw_texture

    add r13d, TILE_HEIGHT
    jmp .dirt

.next_column:
    add ebx, TILE_SIZE
    cmp ebx, LOGICAL_WIDTH
    jl .column

    add rsp, PlatformRect_size + 8
    pop r13
    pop r12
    pop rbx
    pop rbp
    ret
    
