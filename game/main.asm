default rel

%include "platform.inc"

WINDOW_WIDTH  equ 960
WINDOW_HEIGHT equ 540
GROUND_Y      equ 420
SKY_COLOR     equ 0x1c2a44ff
GROUND_COLOR  equ 0x2d4a2bff

extern platform_init
extern platform_shutdown
extern platform_exit
extern platform_poll_event
extern platform_begin_render
extern platform_end_render
extern platform_fill_rect

global _start

section .rodata
window_title: db "kingdomlike", 0

section .bss
alignb 4
event: resb PlatformEvent_size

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

.frame:
    ; bool platform_poll_event(PlatformEvent *event)
    lea rdi, [event]
    call platform_poll_event
    test al, al
    jz .render

    ; quit on window close or Escape
    mov eax, [event + PlatformEvent.type]
    cmp eax, PLATFORM_EVENT_QUIT
    je .done
    cmp eax, PLATFORM_EVENT_KEY_DOWN
    jne .frame
    cmp dword [event + PlatformEvent.scancode], KEY_ESCAPE
    je .done
    jmp .frame

.render:
    ; bool platform_begin_render(u32 color)
    mov edi, SKY_COLOR
    call platform_begin_render
    test al, al
    jz .shutdown

    ; void platform_fill_rect(float x, float y, float w, float h, u32 color)
    xor eax, eax
    cvtsi2ss xmm0, eax
    mov eax, GROUND_Y
    cvtsi2ss xmm1, eax
    mov eax, WINDOW_WIDTH
    cvtsi2ss xmm2, eax
    mov eax, WINDOW_HEIGHT - GROUND_Y
    cvtsi2ss xmm3, eax
    mov edi, GROUND_COLOR
    call platform_fill_rect

    ; bool platform_end_render(void)
    call platform_end_render
    test al, al
    jz .shutdown

    jmp .frame

.done:
    xor ebx, ebx

.shutdown:
    ; void platform_shutdown(void)
    call platform_shutdown
    
    ; noreturn void platform_exit(i32 status)
    mov edi, ebx
    call platform_exit

