default rel

%include "ecs.inc"
%include "game.inc"
%include "components.inc"

POST_SPACING        equ 100
POST_WIDTH_F32      equ __?float32?__(2.0)
POST_HEIGHT_F32     equ __?float32?__(12.0)
POST_COLOR          equ 0x6bb42fff

extern ecs_create
extern ecs_add

global spawn_world

section .text

; void spawn_world(void)
;   rbx = post x, r12 = entity
spawn_world:
    push rbp
    mov rbp, rsp
    push rbx
    push r12

    xor ebx, ebx

.post:
    ; Entity ecs_create(void)
    call ecs_create
    test eax, eax
    jz .exit
    mov r12d, eax

    ; void *ecs_add(Entity e, u32 component)
    mov edi, r12d
    mov esi, COMPONENT_POSITION
    call ecs_add
    cvtsi2ss xmm0, ebx
    movss [rax + Position.x], xmm0
    mov dword [rax + Position.y], GROUND_Y_F32

    ; void *ecs_add(Entity e, u32 component)
    mov edi, r12d
    mov esi, COMPONENT_SHAPE
    call ecs_add
    mov dword [rax + Shape.color], POST_COLOR
    mov dword [rax + Shape.width], POST_WIDTH_F32
    mov dword [rax + Shape.height], POST_HEIGHT_F32

    add ebx, POST_SPACING
    cmp ebx, WORLD_WIDTH
    jbe .post

.exit:
    pop r12
    pop rbx
    pop rbp
    ret
    
