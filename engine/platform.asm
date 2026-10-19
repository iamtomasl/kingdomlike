default rel

SYS_EXIT_GROUP equ 231

global platform_exit

section .text

; noreturn void platform_exit(i32 status)
platform_exit:
    ; void exit_group(int status)
    mov eax, SYS_EXIT_GROUP
    syscall

