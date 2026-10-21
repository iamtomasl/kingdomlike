%ifndef ECS_INC
%define ECS_INC

ECS_MAX_ENTITIES    equ 4096
ECS_INDEX_BITS      equ 12
ECS_INDEX_MASK      equ (1 << ECS_INDEX_BITS) - 1
ECS_GENERATION_MASK equ 0xFFFFF
ECS_MAX_COMPONENTS  equ 64

ENTITY_NULL         equ 0

%define ECS_COMPONENT_MEMORY(size) (ECS_MAX_ENTITIES * (2 + 4 + (size)))

; struct View { const u32 *required; const u32 *excluded; void *storage;
;               u32 required_count; u32 excluded_count; u32 position; u32 padding; }
struc View
    .required:          resq 1
    .excluded:          resq 1
    .storage:           resq 1
    .required_count:    resd 1
    .excluded_count:    resd 1
    .position:          resd 1
    .padding:           resd 1
endstruc

%endif

