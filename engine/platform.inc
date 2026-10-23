%ifndef PLATFORM_INC
%define PLATFORM_INC

PLATFORM_VSYNC          equ 1 << 0
PLATFORM_FLIP_X         equ 1 << 0

PLATFORM_EVENT_QUIT     equ 1
PLATFORM_EVENT_KEY_DOWN equ 2
PLATFORM_EVENT_KEY_UP   equ 3

; USB HID keyboard usage IDs
KEY_A                   equ 4
KEY_D                   equ 7
KEY_ESCAPE              equ 41
KEY_RIGHT               equ 79
KEY_LEFT                equ 80

; struct PlatformEvent { u32 type; u32 scancode; u32 key; u8 repeat; u8 padding[3]; }
struc PlatformEvent
    .type:          resd 1
    .scancode:      resd 1
    .key:           resd 1
    .repeat:        resb 1
    .padding:       resb 3
endstruc

; struct PlatformRect { f32 x; f32 y; f32 w; f32 h; }
struc PlatformRect
    .x:             resd 1
    .y:             resd 1
    .w:             resd 1
    .h:             resd 1
endstruc

%endif

