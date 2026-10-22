%ifndef COMPONENTS_INC
%define COMPONENTS_INC

COMPONENT_POSITION equ 0
COMPONENT_VELOCITY equ 1
COMPONENT_MONARCH  equ 2
COMPONENT_SHAPE    equ 3
COMPONENT_COUNT    equ 4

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

; struct Shape { u32 color; f32 width; f32 height; }
struc Shape
    .color:         resd 1
    .width:         resd 1
    .height:        resd 1
endstruc

%endif

