default rel

%include "platform.inc"

WINDOW_WIDTH  equ 960
WINDOW_HEIGHT equ 540
SKY_COLOR     equ 0x1c2a44ff

extern platform_init
extern platform_shutdown
extern platform_exit
extern platform_begin_render
extern platform_end_render

global _start

section .rodata
window_title: db "kingdomlike", 0

section .text

; noreturn void _start(void)
;   rbx = exit status
_start:
    mov ebx, 1

    ; bool platform_init(const char *title, i32 width, i32 height, u32 flags)
    lea rdi, [window_title]
    mov esi, WINDOW_WIDTH
    mov edx, WINDOW_HEIGHT
    mov ecx, PLATFORM_VSYNC
    call platform_init
    test al, al
    jz .shutdown

    ; bool platform_begin_render(u32 color)
    mov edi, SKY_COLOR
    call platform_begin_render
    test al, al
    jz .shutdown

    ; bool platform_end_render(void)
    call platform_end_render
    test al, al
    jz .shutdown

    xor ebx, ebx

.shutdown:
    ; void platform_shutdown(void)
    call platform_shutdown
    
    ; noreturn void platform_exit(i32 status)
    mov edi, ebx
    call platform_exit

