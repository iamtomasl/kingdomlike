default rel

%include "ecs.inc"
%include "game.inc"
%include "components.inc"

extern ecs_get
extern ecs_view_init
extern ecs_view_next

global system_movement

section .rodata
align 4
movement_required: dd COMPONENT_POSITION, COMPONENT_VELOCITY

section .text

; void system_movement(void)
;   rbx = entity, r12 = velocity
system_movement:
    push rbp
    mov rbp, rsp
    push rbx
    push r12
    sub rsp, View_size + 8

    ; void ecs_view_init(View *view, const u32 *required, u32 required_count,
    ;                    const u32 *excluded, u32 excluded_count)
    mov rdi, rsp
    lea rsi, [movement_required]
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
    mov esi, COMPONENT_VELOCITY
    call ecs_get
    mov r12, rax

    ; void *ecs_get(Entity e, u32 component)
    mov edi, ebx
    mov esi, COMPONENT_POSITION
    call ecs_get

    mov ecx, STEP_SECONDS_F32
    movd xmm2, ecx

    ; x += velocity.x * step, kept within the canvas
    movss xmm0, [r12 + Velocity.x]
    mulss xmm0, xmm2
    addss xmm0, [rax + Position.x]
    xorps xmm1, xmm1
    maxss xmm0, xmm1
    mov ecx, LOGICAL_WIDTH
    cvtsi2ss xmm1, ecx
    minss xmm0, xmm1
    movss [rax + Position.x], xmm0

    ; y += velocity.y * step
    movss xmm0, [r12 + Velocity.y]
    mulss xmm0, xmm2
    addss xmm0, [rax + Position.y]
    movss [rax + Position.y], xmm0
    jmp .entity

.exit:
    add rsp, View_size + 8
    pop r12
    pop rbx
    pop rbp
    ret
    
