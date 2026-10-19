default rel

extern platform_exit

global _start

section .text

; noreturn void _start(void)
_start:
    ; noreturn void platform_exit(i32 status)
    xor edi, edi
    call platform_exit

