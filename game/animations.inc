%ifndef ANIMATIONS_INC
%define ANIMATIONS_INC

ANIM_MONARCH_IDLE       equ 0
ANIM_MONARCH_WALK       equ 1
ANIM_TREE_ROUND         equ 2
ANIM_TREE_PINE          equ 3
ANIM_TREE_BUSH          equ 4
ANIM_COUNT              equ 5

; struct Animation { f32 x; f32 y; f32 width; f32 height; u32 frame_count; u32 frame_ns; }
struc Animation
    .x:             resd 1
    .y:             resd 1
    .width:         resd 1
    .height:        resd 1
    .frame_count:   resd 1
    .frame_ns:      resd 1
endstruc

%endif
    
