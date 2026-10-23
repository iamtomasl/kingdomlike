ENGINE_DIR  := engine
GAME_DIR    := game
BUILD_DIR   := build
TARGET      := $(BUILD_DIR)/kingdomlike
ENGINE_LIB  := $(BUILD_DIR)/libengine.a

ASM         := nasm
LD          := ld
AR          := ar
ASFLAGS     := -f elf64 -g -F dwarf -w+all -w-reloc-rel-dword
LDFLAGS     := -pie -dynamic-linker /lib64/ld-linux-x86-64.so.2 -z noexecstack -z relro -z now
LDLIBS      := -lSDL3 -lSDL3_image

ENGINE_SRCS := $(wildcard $(ENGINE_DIR)/*.asm)
ENGINE_OBJS := $(patsubst $(ENGINE_DIR)/%.asm,$(BUILD_DIR)/engine/%.o,$(ENGINE_SRCS))
GAME_SRCS   := $(wildcard $(GAME_DIR)/*.asm)
GAME_OBJS   := $(patsubst $(GAME_DIR)/%.asm,$(BUILD_DIR)/game/%.o,$(GAME_SRCS))
DEPS        := $(ENGINE_OBJS:.o=.d) $(GAME_OBJS:.o=.d)

.PHONY: all run clean

all: $(TARGET)

$(TARGET): $(GAME_OBJS) $(ENGINE_LIB)
	$(LD) $(LDFLAGS) -o $@ $(GAME_OBJS) $(ENGINE_LIB) $(LDLIBS)

$(ENGINE_LIB): $(ENGINE_OBJS)
	rm -f $@
	$(AR) rcs $@ $^

$(BUILD_DIR)/engine/%.o: $(ENGINE_DIR)/%.asm | $(BUILD_DIR)/engine
	$(ASM) $(ASFLAGS) -I $(ENGINE_DIR)/ -MD $(@:.o=.d) -MP -o $@ $<

$(BUILD_DIR)/game/%.o: $(GAME_DIR)/%.asm | $(BUILD_DIR)/game
	$(ASM) $(ASFLAGS) -I $(ENGINE_DIR)/ -I $(GAME_DIR)/ -MD $(@:.o=.d) -MP -o $@ $<

$(BUILD_DIR)/engine $(BUILD_DIR)/game:
	mkdir -p $@

run: $(TARGET)
	./$(TARGET)

clean:
	rm -rf $(BUILD_DIR)

-include $(DEPS)

