default rel

%include "ecs.inc"
%include "game.inc"
%include "components.inc"
%include "animations.inc"

; struct TreePlacement { i32 x; u32 animation; }
struc TreePlacement
    .x:             resd 1
    .animation:     resd 1
endstruc

extern ecs_create
extern ecs_add

global spawn_world

section .rodata
align 4
tree_placements:
    dd 40, ANIM_TREE_ROUND
    dd 95, ANIM_TREE_PINE
    dd 150, ANIM_TREE_BUSH
    dd 215, ANIM_TREE_PINE
    dd 290, ANIM_TREE_ROUND
    dd 345, ANIM_TREE_PINE
    dd 380, ANIM_TREE_PINE
    dd 460, ANIM_TREE_BUSH
    dd 520, ANIM_TREE_ROUND
    dd 600, ANIM_TREE_PINE
    dd 655, ANIM_TREE_BUSH
    dd 730, ANIM_TREE_ROUND
    dd 870, ANIM_TREE_PINE
    dd 925, ANIM_TREE_ROUND
    dd 1010, ANIM_TREE_BUSH
    dd 1065, ANIM_TREE_PINE
    dd 1100, ANIM_TREE_PINE
    dd 1185, ANIM_TREE_ROUND
    dd 1260, ANIM_TREE_BUSH
    dd 1330, ANIM_TREE_PINE
    dd 1395, ANIM_TREE_ROUND
    dd 1470, ANIM_TREE_PINE
    dd 1520, ANIM_TREE_BUSH
    dd 1575, ANIM_TREE_ROUND
tree_placements_end:

section .text

; void spawn_world(void)
;   rbx = placement, r12 = entity
spawn_world:
    push rbp
    mov rbp, rsp
    push rbx
    push r12

    lea rbx, [tree_placements]

.tree:
    ; Entity ecs_create(void)
    call ecs_create
    test eax, eax
    jz .exit
    mov r12d, eax

    ; void *ecs_add(Entity e, u32 component)
    mov edi, r12d
    mov esi, COMPONENT_POSITION
    call ecs_add
    cvtsi2ss xmm0, dword [rbx + TreePlacement.x]
    movss [rax + Position.x], xmm0
    mov dword [rax + Position.y], GROUND_Y_F32

    ; void *ecs_add(Entity e, u32 component)
    mov edi, r12d
    mov esi, COMPONENT_SPRITE
    call ecs_add
    mov ecx, [rbx + TreePlacement.animation]
    mov [rax + Sprite.animation], ecx
    mov byte [rax + Sprite.layer], LAYER_BACKGROUND

    add rbx, TreePlacement_size
    lea rax, [tree_placements_end]
    cmp rbx, rax
    jb .tree

.exit:
    pop r12
    pop rbx
    pop rbp
    ret
    
