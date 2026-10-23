default rel

%include "ecs.inc"
%include "platform.inc"
%include "game.inc"
%include "components.inc"

extern ecs_get
extern ecs_view_init
extern ecs_view_next
extern platform_fill_rect
extern platform_draw_texture
extern camera_x

global system_render
global render_ground

TILE_SIZE           equ 32
TILE_HEIGHT         equ 16
TILE_SIZE_F32       equ __?float32?__(32.0)
TILE_HEIGHT_F32     equ __?float32?__(16.0)

section .rodata
align 4
render_required: dd COMPONENT_POSITION, COMPONENT_SHAPE
half:            dd 0.5
surface_source:  dd 0.0, 24.0, 32.0, 16.0
dirt_source:     dd 32.0, 24.0, 32.0, 16.0

section .text

; void system_render(void)
;   rbx = entity, r12 = shape
system_render:
    push rbp
    mov rbp, rsp
    push rbx
    push r12
    sub rsp, View_size + 8

    ; void ecs_view_init(View *view, const u32 *required, u32 required_count,
    ;                    const u32 *excluded, u32 excluded_count)
    mov rdi, rsp
    lea rsi, [render_required]
    mov edx, 2
    xor ecx, ecx
    xor r8d, r8d
    call ecs_view_init

.entity:
    ; Entity ecs_view_next(View *view)
    mov rdi, rsp
    call ecs_view_next
    test eax, eax
    jz .exit
    mov ebx, eax

    ; void *ecs_get(Entity e, u32 component)
    mov edi, ebx
    mov esi, COMPONENT_SHAPE
    call ecs_get
    mov r12, rax

    ; void *ecs_get(Entity e, u32 component)
    mov edi, ebx
    mov esi, COMPONENT_POSITION
    call ecs_get

    ; the position is the bottom center of the shape, in world units
    movss xmm2, [r12 + Shape.width]
    movss xmm3, [r12 + Shape.height]
    movaps xmm4, xmm2
    mulss xmm4, [half]
    movss xmm0, [rax + Position.x]
    subss xmm0, xmm4
    subss xmm0, [camera_x]
    movss xmm1, [rax + Position.y]
    subss xmm1, xmm3

    ; void platform_fill_rect(float x, float y, float w, float h, u32 color)
    mov edi, [r12 + Shape.color]
    call platform_fill_rect
    jmp .entity

.exit:
    add rsp, View_size + 8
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
    
