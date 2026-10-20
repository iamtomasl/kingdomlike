default rel

%include "ecs.inc"

NOT_FOUND equ 0xFFFFFFFF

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
global ecs_add
global ecs_get
global ecs_has
global ecs_remove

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
;   rbx = entity, r12 = component
ecs_destroy:
    push rbp
    mov rbp, rsp
    push rbx
    push r12

    mov ebx, edi

    ; bool ecs_valid(Entity e)
    call ecs_valid
    test al, al
    jz .exit

    ; remove the entity from every component storage
    xor r12d, r12d

.component:
    ; void ecs_remove(Entity e, u32 component)
    mov edi, ebx
    mov esi, r12d
    call ecs_remove

    inc r12d
    cmp r12d, ECS_MAX_COMPONENTS
    jb .component
    
    ; advance the slot's generation, skipping 0 when it wraps around
    mov eax, ebx
    and eax, ECS_INDEX_MASK
    lea rdx, [generations]
    mov ecx, [rdx + rax*4]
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

.exit:
    pop r12
    pop rbx
    pop rbp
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

; void *ecs_add(Entity e, u32 component)
;   rbx = entity, r12 = component
ecs_add:
    push rbp
    mov rbp, rsp
    push rbx
    push r12

    mov ebx, edi
    mov r12d, esi

    ; bool ecs_valid(Entity e)
    call ecs_valid
    test al, al
    jz .null

    ; Lookup lookup(Entity e, u32 component)
    mov edi, ebx
    mov esi, r12d
    call lookup
    test rax, rax
    jz .null
    cmp edx, NOT_FOUND
    jne .address

    ; append the entity to the end of the dense array
    mov edx, [rax + Storage.count]
    mov r8, [rax + Storage.dense]
    mov [r8 + rdx*4], ebx
    mov ecx, ebx
    and ecx, ECS_INDEX_MASK
    mov r8, [rax + Storage.sparse]
    mov [r8 + rcx*2], dx
    lea ecx, [rdx + 1]
    mov [rax + Storage.count], ecx

    ; zero the new component's data and return its address
    mov ecx, [rax + Storage.size]
    mov r8, rdx
    imul r8, rcx
    add r8, [rax + Storage.data]
    mov rdi, r8
    xor eax, eax
    rep stosb
    mov rax, r8
    jmp .exit

.address:
    mov ecx, [rax + Storage.size]
    imul rdx, rcx
    add rdx, [rax + Storage.data]
    mov rax, rdx
    jmp .exit

.null:
    xor eax, eax

.exit:
    pop r12
    pop rbx
    pop rbp
    ret

; void *esc_get(Entity e, u32 component)
ecs_get:
    push rbp
    mov rbp, rsp

    ; Lookup lookup(Entity e, u32 component)
    call lookup
    cmp edx, NOT_FOUND
    je .null

    mov ecx, [rax + Storage.size]
    imul rdx, rcx
    add rdx, [rax + Storage.data]
    mov rax, rdx
    pop rbp
    ret

.null:
    xor eax, eax
    pop rbp
    ret

; bool ecs_has(Entity e, u32 component)
ecs_has:
    push rbp
    mov rbp, rsp

    ; Lookup lookup(Entity e, u32 component)
    call lookup
    cmp edx, NOT_FOUND
    setne al

    pop rbp
    ret

; void ecs_remove(Entity e, u32 component)
ecs_remove:
    push rbp
    mov rbp, rsp

    ; Lookup lookup(Entity e, u32 component)
    call lookup
    cmp edx, NOT_FOUND
    je .exit

    mov ecx, [rax + Storage.count]
    dec ecx
    mov [rax + Storage.count], ecx
    cmp edx, ecx
    je .exit

    ; move the last entity into the hole and point its sparse entry there
    mov r8, [rax + Storage.dense]
    mov r9d, [r8 + rcx*4]
    mov [r8 + rdx*4], r9d
    and r9d, ECS_INDEX_MASK
    mov r8, [rax + Storage.sparse]
    mov [r8 + r9*2], dx

    ; move the last entity's data into the hole
    mov r8d, [rax + Storage.size]
    mov r9, [rax + Storage.data]
    mov rsi, rcx
    imul rsi, r8
    add rsi, r9
    mov rdi, rdx
    imul rdi, r8
    add rdi, r9
    mov rcx, r8
    rep movsb

.exit:
    pop rbp
    ret

; struct Lookup { Storage *storage; u64 position; }
; Lookup lookup(Entity e, u32 component)
lookup:
    xor eax, eax
    mov edx, NOT_FOUND
    cmp esi, ECS_MAX_COMPONENTS
    jae .exit

    ; find the component's storage, if it is registered
    mov ecx, esi
    shl ecx, 5
    lea rax, [storages]
    add rax, rcx
    cmp qword [rax + Storage.dense], 0
    je .unregistered

    ; follow the entity's sparse entry and confirm that dense holds the same handle
    mov ecx, edi
    and ecx, ECS_INDEX_MASK
    mov r8, [rax + Storage.sparse]
    movzx ecx, word [r8 + rcx*2]
    cmp ecx, [rax + Storage.count]
    jae .exit
    mov r8, [rax + Storage.dense]
    cmp [r8 + rcx*4], edi
    jne .exit
    mov edx, ecx

.exit:
    ret

.unregistered:
    xor eax, eax
    ret

