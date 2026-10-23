%ifndef COMPONENTS_INC
%define COMPONENTS_INC

COMPONENT_POSITION      equ 0
COMPONENT_VELOCITY      equ 1
COMPONENT_MONARCH       equ 2
COMPONENT_SPRITE        equ 3
COMPONENT_COUNT         equ 4

; struct Position { f32 x; f32 y; }
struc Position
    .x:             resd 1
    .y:             resd 1
endstruc

; struct Velocity { f32 x; f32 y; }
struc Velocity
    .x:             resd 1
    .y:             resd 1
endstruc

LAYER_BACKGROUND        equ 0
LAYER_UNITS             equ 1
LAYER_COUNT             equ 2

SPRITE_FLIP_X           equ 1 << 0

; struct Sprite { u32 animation; u32 frame; f32 elapsed; u8 layer; u8 flags; u16 padding; }
struc Sprite
    .animation:     resd 1
    .frame:         resd 1
    .elapsed:       resd 1
    .layer:         resb 1
    .flags:         resb 1
    .padding:       resw 1
endstruc

%endif

