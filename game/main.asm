default rel

%include "platform.inc"
%include "ecs.inc"
%include "components.inc"

WINDOW_WIDTH      equ 960
WINDOW_HEIGHT     equ 540
LOGICAL_WIDTH     equ 320
LOGICAL_HEIGHT    equ 180
PLATFORM_FLAGS    equ 0
GROUND_Y          equ 140
SKY_COLOR         equ 0x1c2a44ff
GROUND_COLOR      equ 0x2d4a2bff

STEP_NS           equ 16666667
FRAME_NS          equ 16666667
MAX_FRAME_TIME_NS equ 250000000

ECS_MEMORY_SIZE   equ ECS_COMPONENT_MEMORY(Position_size) + ECS_COMPONENT_MEMORY(Velocity_size) + ECS_COMPONENT_MEMORY(0) + ECS_COMPONENT_MEMORY(Shape_size)

SQUARE_SIZE       equ 12
SQUARE_COLOR      equ 0xf0d040ff

extern platform_init
extern platform_shutdown
extern platform_set_logical_size
extern platform_exit
extern platform_poll_event
extern platform_begin_render
extern platform_end_render
extern platform_fill_rect
extern platform_time_ns
extern platform_sleep_ns
extern platform_key_down
extern ecs_init
extern ecs_register
extern platform_log_error

global _start

section .rodata
window_title:       db "kingdomlike", 0
registration_error: db "Failed to register the game's components", 0
align 4
component_sizes:
    dd Position_size
    dd Velocity_size
    dd 0
    dd Shape_size
component_sizes_end:

times (component_sizes_end - component_sizes) - COMPONENT_COUNT * 4 db 0
times COMPONENT_COUNT * 4 - (component_sizes_end - component_sizes) db 0

step_seconds: dd 0.016666667
square_speed: dd 64.0

section .bss
alignb 8
ecs_memory:    resb ECS_MEMORY_SIZE
previous_time: resq 1
accumulator:   resq 1
event:         resb PlatformEvent_size
alignb 4
square_x:      resd 1

section .text

; noreturn void _start(void)
;   rbx = exit status, r12 = frame start time
_start:
    mov ebx, 1

    ; bool platform_init(const char *title, i32 width, i32 height, u32 flags)
    lea rdi, [window_title]
    mov esi, WINDOW_WIDTH
    mov edx, WINDOW_HEIGHT
    mov ecx, PLATFORM_FLAGS
    call platform_init
    test al, al
    jz .shutdown

    ; bool platform_set_logical_size(i32 width, i32 height)
    mov edi, LOGICAL_WIDTH
    mov esi, LOGICAL_HEIGHT
    call platform_set_logical_size
    test al, al
    jz .shutdown

    ; void ecs_init(void *memory, u64 size)
    lea rdi, [ecs_memory]
    mov rsi, ECS_MEMORY_SIZE
    call ecs_init

    ; bool register_components(void)
    call register_components
    test al, al
    jnz .registered

    ; void platform_log_error(const char *message)
    lea rdi, [registration_error]
    call platform_log_error
    jmp .shutdown

.registered:

    ; u64 platform_time_ns(void)
    call platform_time_ns
    mov [previous_time], rax

.frame:
    ; bool platform_poll_event(PlatformEvent *event)
    lea rdi, [event]
    call platform_poll_event
    test al, al
    jz .advance

    ; quit on window close or Escape
    mov eax, [event + PlatformEvent.type]
    cmp eax, PLATFORM_EVENT_QUIT
    je .done
    cmp eax, PLATFORM_EVENT_KEY_DOWN
    jne .frame
    cmp dword [event + PlatformEvent.scancode], KEY_ESCAPE
    je .done
    jmp .frame

.advance:
    ; u64 platform_time_ns(void)
    call platform_time_ns
    mov r12, rax

    ; add the time since the previous frame, capped, to the accumulator
    mov rcx, rax
    sub rcx, [previous_time]
    mov [previous_time], rax
    mov rdx, MAX_FRAME_TIME_NS
    cmp rcx, rdx
    cmova rcx, rdx
    add [accumulator], rcx

.step:
    ; run one fixed update for every whole step in the accumulator
    cmp qword [accumulator], STEP_NS
    jb .render
    sub qword [accumulator], STEP_NS

    ; void update(void)
    call update
    jmp .step

.render:
    ; bool platform_begin_render(u32 color)
    mov edi, SKY_COLOR
    call platform_begin_render
    test al, al
    jz .shutdown

    ; void render(void)
    call render

    ; bool platform_end_render(void)
    call platform_end_render
    test al, al
    jz .shutdown

    mov eax, PLATFORM_FLAGS
    test eax, PLATFORM_VSYNC
    jnz .frame

    ; without VSync, sleep for the rest of the frame
    ; u64 platform_time_ns(void)
    call platform_time_ns
    sub rax, r12
    cmp rax, FRAME_NS
    jae .frame

    ; void platform_sleep_ns(u64 ns)
    mov edi, FRAME_NS
    sub rdi, rax
    call platform_sleep_ns
    jmp .frame

.done:
    xor ebx, ebx

.shutdown:
    ; void platform_shutdown(void)
    call platform_shutdown
    
    ; noreturn void platform_exit(i32 status)
    mov edi, ebx
    call platform_exit

; bool register_components(void)
;   rbx = component
register_components:
    push rbp
    mov rbp, rsp
    push rbx
    sub rsp, 8

    xor ebx, ebx

.component:
    ; bool ecs_register(u32 component, u32 size)
    mov edi, ebx
    lea rcx, [component_sizes]
    mov esi, [rcx + rbx*4]
    call ecs_register
    test al, al
    jz .fail

    inc ebx
    cmp ebx, COMPONENT_COUNT
    jb .component

    mov eax, 1
    jmp .exit

.fail:
    xor eax, eax

.exit:
    add rsp, 8
    pop rbx
    pop rbp
    ret

; void update(void)
;   rbx = right held, r12 = left held
update:
    push rbp
    mov rbp, rsp
    push rbx
    push r12

    ; bool platform_key_down(u32 scancode)
    mov edi, KEY_D
    call platform_key_down
    movzx ebx, al
    mov edi, KEY_RIGHT
    call platform_key_down
    or bl, al
    
    ; bool platform_key_down(u32 scancode)
    mov edi, KEY_A
    call platform_key_down
    movzx r12d, al
    mov edi, KEY_LEFT
    call platform_key_down
    or r12b, al

    ; move the square by (right - left) * speed * step
    sub ebx, r12d
    cvtsi2ss xmm0, ebx
    mulss xmm0, [square_speed]
    mulss xmm0, [step_seconds]
    addss xmm0, [square_x]
    
    ; wrap around at the right edge of the window
    mov eax, LOGICAL_WIDTH
    cvtsi2ss xmm1, eax
    ucomiss xmm0, xmm1
    jb .left_edge
    subss xmm0, xmm1

.left_edge:
    xorps xmm2, xmm2
    ucomiss xmm0, xmm2
    jae .store
    addss xmm0, xmm1

.store:
    movss [square_x], xmm0

    pop r12
    pop rbx
    pop rbp
    ret

; void render(void)
render:
    push rbp
    mov rbp, rsp

    ; void platform_fill_rect(float x, float y, float w, float h, u32 color)
    xor eax, eax
    cvtsi2ss xmm0, eax
    mov eax, GROUND_Y
    cvtsi2ss xmm1, eax
    mov eax, LOGICAL_WIDTH
    cvtsi2ss xmm2, eax
    mov eax, LOGICAL_HEIGHT - GROUND_Y
    cvtsi2ss xmm3, eax
    mov edi, GROUND_COLOR
    call platform_fill_rect

    ; void platform_fill_rect(float x, float y, float w, float h, u32 color)
    movss xmm0, [square_x]
    mov eax, GROUND_Y - SQUARE_SIZE
    cvtsi2ss xmm1, eax
    mov eax, SQUARE_SIZE
    cvtsi2ss xmm2, eax
    movaps xmm3, xmm2
    mov edi, SQUARE_COLOR
    call platform_fill_rect

    pop rbp
    ret

