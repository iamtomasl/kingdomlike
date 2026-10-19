default rel

%include "platform.inc"

SYS_EXIT_GROUP               equ 231
SDL_INIT_VIDEO               equ 0x00000020
SDL_LOG_CATEGORY_APPLICATION equ 0

extern SDL_Init
extern SDL_Quit
extern SDL_GetError
extern SDL_LogError
extern SDL_CreateWindow
extern SDL_DestroyWindow
extern SDL_CreateRenderer
extern SDL_DestroyRenderer
extern SDL_SetRenderVSync
extern SDL_SetRenderDrawColor
extern SDL_RenderClear
extern SDL_RenderPresent

global platform_exit
global platform_init
global platform_shutdown
global platform_begin_render
global platform_end_render

section .rodata
error_format:              db "%s failed: %s", 0
ctx_init:                  db "SDL_Init", 0
ctx_create_window:         db "SDL_CreateWindow", 0
ctx_create_renderer:       db "SDL_CreateRenderer", 0
ctx_set_render_vsync:      db "SDL_SetRenderVSync", 0
ctx_set_render_draw_color: db "SDL_SetRenderDrawColor", 0
ctx_render_clear:          db "SDL_RenderClear", 0
ctx_render_present:        db "SDL_RenderPresent", 0

section .bss
alignb 8
window:   resq 1
renderer: resq 1

section .text

; noreturn void platform_exit(i32 status)
platform_exit:
    ; void exit_group(int status)
    mov eax, SYS_EXIT_GROUP
    syscall

; bool platform_init(const char *title, i32 width, i32 height, u32 flags)
;   r12 = title, r13 = width, r14 = height, r15 = flags
platform_init:
    push rbp
    mov rbp, rsp
    push r12
    push r13
    push r14
    push r15

    mov r12, rdi
    mov r13d, esi
    mov r14d, edx
    mov r15d, ecx

    ; bool SDL_Init(SDL_InitFlags flags)
    mov edi, SDL_INIT_VIDEO
    call SDL_Init wrt ..plt
    lea rdi, [ctx_init]
    test al, al
    jz .fail

    ; SDL_Window *SDL_CreateWindow(const char *title, int w, int h, SDL_WindowFlags flags)
    mov rdi, r12
    mov esi, r13d
    mov edx, r14d
    xor ecx, ecx
    call SDL_CreateWindow wrt ..plt
    lea rdi, [ctx_create_window]
    test rax, rax
    jz .fail
    mov [window], rax

    ; SDL_Renderer *SDL_CreateRenderer(SDL_Window *window, const char *name)
    mov rdi, [window]
    xor esi, esi
    call SDL_CreateRenderer wrt ..plt
    lea rdi, [ctx_create_renderer]
    test rax, rax
    jz .fail
    mov [renderer], rax

    test r15d, PLATFORM_VSYNC
    jz .success

    ; bool SDL_SetRenderVSync(SDL_Renderer *renderer, int vsync)
    mov rdi, [renderer]
    mov esi, 1
    call SDL_SetRenderVSync wrt ..plt
    lea rdi, [ctx_set_render_vsync]
    test al, al
    jz .fail

.success:
    mov eax, 1
    jmp .exit

.fail:
    ; void log_sdl_error(const char *context)
    call log_sdl_error
    xor eax, eax

.exit:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    ret

; void platform_shutdown(void)
platform_shutdown:
    push rbp
    mov rbp, rsp

    mov rdi, [renderer]
    test rdi, rdi
    jz .destroy_window

    ; void SDL_DestroyRenderer(SDL_Renderer *renderer)
    call SDL_DestroyRenderer wrt ..plt
    mov qword [renderer], 0

.destroy_window:
    mov rdi, [window]
    test rdi, rdi
    jz .quit

    ; void SDL_DestroyWindow(SDL_Window *window)
    call SDL_DestroyWindow wrt ..plt
    mov qword [window], 0

.quit:
    ; void SDL_Quit(void)
    call SDL_Quit wrt ..plt

    pop rbp
    ret

; bool platform_begin_render(u32 color)
platform_begin_render:
    push rbp
    mov rbp, rsp

    ; bool set_draw_color(u32 color)
    call set_draw_color
    lea rdi, [ctx_set_render_draw_color]
    test al, al
    jz .fail

    ; bool SDL_RenderClear(SDL_Renderer *renderer)
    mov rdi, [renderer]
    call SDL_RenderClear wrt ..plt
    lea rdi, [ctx_render_clear]
    test al, al
    jz .fail

    mov eax, 1
    pop rbp
    ret

.fail:
    ; void log_sdl_error(const char *context)
    call log_sdl_error
    xor eax, eax
    pop rbp
    ret

; bool platform_end_render(void)
platform_end_render:
    push rbp
    mov rbp, rsp

    ; bool SDL_RenderPresent(SDL_Renderer *renderer)
    mov rdi, [renderer]
    call SDL_RenderPresent wrt ..plt
    lea rdi, [ctx_render_present]
    test al, al
    jz .fail

    mov eax, 1
    pop rbp
    ret

.fail:
    ; void log_sdl_error(const char *context)
    call log_sdl_error
    xor eax, eax
    pop rbp
    ret

; bool set_draw_color(u32 color)
set_draw_color:
    push rbp
    mov rbp, rsp

    ; split 0xRRGGBBAA into the four color arguments
    mov eax, edi
    movzx r8d, al
    shr eax, 8
    movzx ecx, al
    shr eax, 8
    movzx edx, al
    shr eax, 8
    mov esi, eax

    ; bool SDL_SetRenderDrawColor(SDL_Renderer *renderer, Uint8 r, Uint8 g, Uint8 b, Uint8 a)
    mov rdi, [renderer]
    call SDL_SetRenderDrawColor wrt ..plt

    pop rbp
    ret

; void log_sdl_error(const char *context)
;   rbx = context
log_sdl_error:
    push rbp
    mov rbp, rsp
    push rbx
    sub rsp, 8

    mov rbx, rdi

    ; const char *SDL_GetError(void)
    call SDL_GetError wrt ..plt

    ; void SDL_LogError(int category, const char *fmt, ...)
    mov edi, SDL_LOG_CATEGORY_APPLICATION
    lea rsi, [error_format]
    mov rdx, rbx
    mov rcx, rax
    xor eax, eax
    call SDL_LogError wrt ..plt

    add rsp, 8
    pop rbx
    pop rbp
    ret

