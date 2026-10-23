default rel

%include "animations.inc"

global animations

section .rodata
align 4
animations:
    ; ANIM_MONARCH_IDLE
    istruc Animation
        at Animation.x,             dd 0.0
        at Animation.y,             dd 0.0
        at Animation.width,         dd 24.0
        at Animation.height,        dd 24.0
        at Animation.frame_count,   dd 2
        at Animation.frame_ns,      dd 500000000
    iend
    ; ANIM_MONARCH_WALK
    istruc Animation
        at Animation.x,             dd 48.0
        at Animation.y,             dd 0.0
        at Animation.width,         dd 24.0
        at Animation.height,        dd 24.0
        at Animation.frame_count,   dd 4
        at Animation.frame_ns,      dd 150000000
    iend
    ; ANIM_TREE_ROUND
    istruc Animation
        at Animation.x,             dd 0.0
        at Animation.y,             dd 40.0
        at Animation.width,         dd 32.0
        at Animation.height,        dd 48.0
        at Animation.frame_count,   dd 1
        at Animation.frame_ns,      dd 0
    iend
    ; ANIM_TREE_PINE
    istruc Animation
        at Animation.x,             dd 32.0
        at Animation.y,             dd 40.0
        at Animation.width,         dd 32.0
        at Animation.height,        dd 48.0
        at Animation.frame_count,   dd 1
        at Animation.frame_ns,      dd 0
    iend
    ; ANIM_TREE_BUSH
    istruc Animation
        at Animation.x,             dd 64.0
        at Animation.y,             dd 40.0
        at Animation.width,         dd 32.0
        at Animation.height,        dd 48.0
        at Animation.frame_count,   dd 1
        at Animation.frame_ns,      dd 0
    iend
animations_end:

times (animations_end - animations) - ANIM_COUNT * Animation_size db 0
times ANIM_COUNT * Animation_size - (animations_end - animations) db 0
    
