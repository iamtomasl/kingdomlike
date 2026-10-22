default rel

%include "ecs.inc"
%include "platform.inc"
%include "game.inc"
%include "components.inc"

MONARCH_SPEED_F32   equ __?float32?__(48.0)
MONARCH_WIDTH_F32   equ __?float32?__(10.0)
MONARCH_HEIGHT_F32  equ __?float32?__(16.0)
MONARCH_COLOR       equ 0xf0d040ff

extern ecs_create
extern ecs_add
extern ecs_get
extern ecs_view_init
extern ecs_view_next
extern platform_key_down

global spawn_monarch
global system_monarch_input

section .rodata
align 4
input_required: dd COMPONENT_VELOCITY, COMPONENT_MONARCH

section .text

; Entity spawn_monarch(f32 x)
;   rbx = entity, r12 = x
spawn_monarch:
    push rbp
    mov rbp, rsp
    push rbx
    push r12

    movd r12d, xmm0

    ; Entity ecs_create(void)
    call ecs_create
    mov ebx, eax
    test eax, eax
    jz .exit

    ; void *ecs_add(Entity e, u32 component)
    mov edi, ebx
    mov esi, COMPONENT_POSITION
    call ecs_add
    mov [rax + Position.x], r12d
    mov dword [rax + Position.y], GROUND_Y_F32

    ; void *ecs_add(Entity e, u32 component)
    mov edi, ebx
    mov esi, COMPONENT_VELOCITY
    call ecs_add

    ; void *ecs_add(Entity e, u32 component)
    mov edi, ebx
    mov esi, COMPONENT_MONARCH
    call ecs_add

    ; void *ecs_add(Entity e, u32 component)
    mov edi, ebx
    mov esi, COMPONENT_SHAPE
    call ecs_add
    mov dword [rax + Shape.color], MONARCH_COLOR
    mov dword [rax + Shape.width], MONARCH_WIDTH_F32
    mov dword [rax + Shape.height], MONARCH_HEIGHT_F32
    
.exit:
    mov eax, ebx
    pop r12
    pop rbx
    pop rbp
    ret

; void system_monarch_input(void)
;   rbx = entity, r12 = left held
system_monarch_input:
    push rbp
    mov rbp, rsp
    push rbx
    push r12
    sub rsp, View_size + 8

    ; bool platform_key_down(u32 scancode)
    mov edi, KEY_D
    call platform_key_down
    movzx ebx, al
    mov edi, KEY_RIGHT
    call platform_key_down
    or bl, al

    ; bool platform_key_down(u32 scancode)
    mov edi, KEY_A
    call platform_key_down
    movzx r12d, al
    mov edi, KEY_LEFT
    call platform_key_down
    or r12b, al

    ; keep the horizontal speed, (right - left) * MONARCH_SPEED, below the view
    sub ebx, r12d
    cvtsi2ss xmm0, ebx
    mov eax, MONARCH_SPEED_F32
    movd xmm1, eax
    mulss xmm0, xmm1
    movss [rsp + View_size], xmm0

    ; void ecs_view_init(View *view, const u32 *required, u32 required_count,
    ;                    const u32 *excluded, u32 excluded_count)
    mov rdi, rsp
    lea rsi, [input_required]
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

    ; void *ecs_get(Entity e, u32 component)
    mov edi, eax
    mov esi, COMPONENT_VELOCITY
    call ecs_get
    movss xmm0, [rsp + View_size]
    movss [rax + Velocity.x], xmm0
    jmp .entity

.exit:
    add rsp, View_size + 8
    pop r12
    pop rbx
    pop rbp
    ret
    
