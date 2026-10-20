default rel

%include "ecs.inc"

; struct Storage { u16 *sparse; Entity *dense; void *data; u32 size; u32 count; }
struc Storage
    .sparse:        resq 1
    .dense:         resq 1
    .data:          resq 1
    .size:          resd 1
    .count:         resd 1
endstruc

global ecs_init
global ecs_create
global ecs_destroy
global ecs_valid
global ecs_register

section .bss
alignb 8
arena_base:  resq 1
arena_size:  resq 1
arena_used:  resq 1
storages:    resb ECS_MAX_COMPONENTS * Storage_size
alignb 4
free_count:  resd 1
generations: resd ECS_MAX_ENTITIES
free_slots:  resw ECS_MAX_ENTITIES

section .text

; void ecs_init(void *memory, u64 size)
ecs_init:
    mov [arena_base], rdi
    mov [arena_size], rsi
    mov qword [arena_used], 0

    ; forget every registered component
    lea rdi, [storages]
    mov ecx, ECS_MAX_COMPONENTS * Storage_size / 8
    xor eax, eax
    rep stosq

    ; give every slot generation 1 and fill the free list from the highest slot down
    lea rdx, [generations]
    lea r8, [free_slots]
    xor ecx, ecx

.slot:
    mov dword [rdx + rcx*4], 1
    mov eax, ECS_MAX_ENTITIES - 1
    sub eax, ecx
    mov [r8 + rcx*2], ax
    inc ecx
    cmp ecx, ECS_MAX_ENTITIES
    jb .slot

    mov dword [free_count], ECS_MAX_ENTITIES
    ret

; Entity ecs_create(void)
ecs_create:
    mov ecx, [free_count]
    test ecx, ecx
    jz .full

    ; pop a slot from the top of the free list
    dec ecx
    mov [free_count], ecx
    lea rdx, [free_slots]
    movzx eax, word [rdx + rcx*2]

    ; combine the slot's generation and index into a handle
    lea rdx, [generations]
    mov edx, [rdx + rax*4]
    shl edx, ECS_INDEX_BITS
    or eax, edx
    ret

.full:
    mov eax, ENTITY_NULL
    ret

; void ecs_destroy(Entity e)
ecs_destroy:
    ; split the handle and reject it unless its generation is current
    mov eax, edi
    and eax, ECS_INDEX_MASK
    mov ecx, edi
    shr ecx, ECS_INDEX_BITS
    lea rdx, [generations]
    cmp ecx, [rdx + rax*4]
    jne .stale

    ; advance the slot's generation, skipping 0 when it wraps around
    inc ecx
    and ecx, ECS_GENERATION_MASK
    mov r8d, 1
    cmovz ecx, r8d
    mov [rdx + rax*4], ecx

    ; push the slot back onto the free list
    mov ecx, [free_count]
    lea rdx, [free_slots]
    mov [rdx + rcx*2], ax
    inc ecx
    mov [free_count], ecx

.stale:
    ret

; bool ecs_valid(Entity e)
ecs_valid:
    mov eax, edi
    and eax, ECS_INDEX_MASK
    mov ecx, edi
    shr ecx, ECS_INDEX_BITS
    lea rdx, [generations]
    cmp ecx, [rdx + rax*4]
    sete al
    ret

; bool ecs_register(u32 component, u32 size)
ecs_register:
    cmp edi, ECS_MAX_COMPONENTS
    jae .fail

    ; find the component's storage and refuse to register it twice
    mov eax, edi
    shl eax, 5
    lea r8, [storages]
    add r8, rax
    cmp qword [r8 + Storage.dense], 0
    jne .fail

    ; bytes needed: a u16 sparse entry, an Entity and the data for every slot
    mov esi, esi
    lea rax, [rsi + 6]
    imul rax, rax, ECS_MAX_ENTITIES

    ; take the three arrays from the arena if they fit
    mov rcx, [arena_used]
    lea rdx, [rcx + rax]
    cmp rdx, [arena_size]
    ja .fail
    mov [arena_used], rdx
    add rcx, [arena_base]

    mov [r8 + Storage.sparse], rcx
    add rcx, ECS_MAX_ENTITIES * 2
    mov [r8 + Storage.dense], rcx
    add rcx, ECS_MAX_ENTITIES * 4
    mov [r8 + Storage.data], rcx
    mov [r8 + Storage.size], esi
    mov dword [r8 + Storage.count], 0

    mov eax, 1
    ret

.fail:
    xor eax, eax
    ret

