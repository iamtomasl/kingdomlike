default rel

%include "ecs.inc"
%include "components.inc"

extern ecs_get
extern ecs_view_init
extern ecs_view_next
extern platform_fill_rect
extern camera_x

global system_render

section .rodata
align 4
render_required: dd COMPONENT_POSITION, COMPONENT_SHAPE
half:            dd 0.5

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

