default rel

%include "ecs.inc"
%include "game.inc"
%include "components.inc"

extern ecs_get
extern ecs_view_init
extern ecs_view_next

global camera_x
global camera_update

section .rodata
align 4
camera_required: dd COMPONENT_MONARCH, COMPONENT_POSITION

section .bss
alignb 4
camera_x: resd 1

section .text

; void camera_update(void)
camera_update:
    push rbp
    mov rbp, rsp
    sub rsp, View_size + 8

    ; void ecs_view_init(View *view, const u32 *required, u32 required_count,
    ;                    const u32 *excluded, u32 excluded_count)
    mov rdi, rsp
    lea rsi, [camera_required]
    mov edx, 2
    xor ecx, ecx
    xor r8d, r8d
    call ecs_view_init

    ; Entity ecs_view_next(View *view)
    mov rdi, rsp
    call ecs_view_next
    test eax, eax
    jz .exit

    ; void *ecs_get(Entity e, u32 component)
    mov edi, eax
    mov esi, COMPONENT_POSITION
    call ecs_get

    ; center the monarch, without showing anything beyond the world's ends
    movss xmm0, [rax + Position.x]
    mov ecx, LOGICAL_WIDTH / 2
    cvtsi2ss xmm1, ecx
    subss xmm0, xmm1
    xorps xmm1, xmm1
    maxss xmm0, xmm1
    mov ecx, WORLD_WIDTH - LOGICAL_WIDTH
    cvtsi2ss xmm1, ecx
    minss xmm0, xmm1
    movss [camera_x], xmm0

.exit:
    add rsp, View_size + 8
    pop rbp
    ret
    
