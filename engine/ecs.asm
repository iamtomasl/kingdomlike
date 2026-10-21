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
global ecs_view_init
global ecs_view_next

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

; void *ecs_get(Entity e, u32 component)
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

; void ecs_view_init(View *view, const u32 *required, u32 required_count,
;                    const u32 *excluded, u32 excluded_count)
ecs_view_init:
    mov [rdi + View.required], rsi
    mov [rdi + View.excluded], rcx
    mov [rdi + View.required_count], edx
    mov [rdi + View.excluded_count], r8d
    mov qword [rdi + View.storage], 0
    mov dword [rdi + View.position], 0

    ; drive the view with the first required component, if it is registered
    test edx, edx
    jz .exit
    mov eax, [rsi]
    cmp eax, ECS_MAX_COMPONENTS
    jae .exit
    shl eax, 5
    lea rcx, [storages]
    add rax, rcx
    cmp qword [rax + Storage.dense], 0
    je .exit

    mov [rdi + View.storage], rax
    mov ecx, [rax + Storage.count]
    mov [rdi + View.position], ecx

.exit:
    ret

; Entity ecs_view_next(View *view)
;   rbx = view, r12 = candidate, r13 = component index
ecs_view_next:
    push rbp
    mov rbp, rsp
    push rbx
    push r12
    push r13
    sub rsp, 8

    mov rbx, rdi

.candidate:
    ; step backwards, never past the end of the storage if it has shrunk
    mov rcx, [rbx + View.storage]
    test rcx, rcx
    jz .end
    mov eax, [rbx + View.position]
    mov edx, [rcx + Storage.count]
    cmp eax, edx
    cmova eax, edx
    test eax, eax
    jz .end
    dec eax
    mov [rbx + View.position], eax
    mov rcx, [rcx + Storage.dense]
    mov r12d, [rcx + rax*4]

    ; the candidate must have every other required component
    mov r13d, 1

.required:
    cmp r13d, [rbx + View.required_count]
    jae .excluded_check

    ; bool ecs_has(Entity e, u32 component)
    mov rcx, [rbx + View.required]
    mov esi, [rcx + r13*4]
    mov edi, r12d
    call ecs_has
    test al, al
    jz .candidate

    inc r13d
    jmp .required

.excluded_check:
    ; and none of the excluded ones
    xor r13d, r13d

.excluded:
    cmp r13d, [rbx + View.excluded_count]
    jae .found

    ; bool ecs_has(Entity e, u32 component)
    mov rcx, [rbx + View.excluded]
    mov esi, [rcx + r13*4]
    mov edi, r12d
    call ecs_has
    test al, al
    jnz .candidate

    inc r13d
    jmp .excluded

.found:
    mov eax, r12d
    jmp .exit

.end:
    mov eax, ENTITY_NULL

.exit:
    add rsp, 8
    pop r13
    pop r12
    pop rbx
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

