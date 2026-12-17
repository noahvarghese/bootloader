OUTPUT_DIR=bin

# -----------------------------------------------
# BEGIN
# COMMON
# -----------------------------------------------

all: create_output_directory clean bootloader

create_output_directory:
	@printf "Starting step 'create_output_directory'\n\n"
	mkdir -p ./$(OUTPUT_DIR)/ 
	@printf "\nCompleted step 'create_output_directory'\n\n"

clean:
	@printf "Starting step 'clean'\n\n"
	rm -rf ./$(OUTPUT_DIR)/*;
	@printf "\nCompleted step 'clean'\n\n"

# -----------------------------------------------
# END
# COMMON
# -----------------------------------------------

# -----------------------------------------------
# BEGIN
# BOOTLOADER
# -----------------------------------------------

BOOTLOADER_GFLAGS=--32
BOOTLOADER_LDFLAGS=--oformat binary -nostdlib -ffreestanding -shared -melf_i386

BOOTLOADER_NAME=bootloader
BOOTLOADER_ENTRY_DIR=packages/$(BOOTLOADER_NAME)
BOOTLOADER_SOURCE_DIR=$(BOOTLOADER_ENTRY_DIR)/src
BOOTLOADER_BUILD_DIR=$(BOOTLOADER_ENTRY_DIR)/build
BOOTLOADER_OBJECT_DIR=$(BOOTLOADER_ENTRY_DIR)/obj
BOOTLOADER_SOURCES=$(wildcard $(BOOTLOADER_SOURCE_DIR)/*.asm)
BOOTLOADER_OBJECTS=$(patsubst $(BOOTLOADER_SOURCE_DIR)/%.asm, $(BOOTLOADER_OBJECT_DIR)/%.o, $(BOOTLOADER_SOURCES))

BOOTLOADER_ASSEMBLER=as

bootloader: bootloader_create_output_directory bootloader_clean bootloader_link_binary bootloader_write_iso

bootloader_create_output_directory:
	@printf "Starting step 'bootloader_create_output_directory'\n\n"
	mkdir -p {$(BOOTLOADER_BUILD_DIR),$(BOOTLOADER_OBJECT_DIR)}
	@printf "\nCompleted step 'bootloader_create_output_directory'\n\n"

bootloader_clean:
	@printf "Starting step 'bootloader_clean'\n\n"
	rm -rf  $(BOOTLOADER_BUILD_DIR)/*;
	rm -rf $(BOOTLOADER_OBJECT_DIR)/*;
	@printf "\nCompleted step 'bootloader_clean'\n\n"

# This will assemble all .asm (assembly) files to .o (object) files
# ASM is a Makefile variable for the assembler
$(BOOTLOADER_OBJECT_DIR)/%.o: $(BOOTLOADER_SOURCE_DIR)/%.asm
	$(BOOTLOADER_ASSEMBLER) -o $@ -c $< $(BOOTLOADER_GFLAGS)

# This will link the object files into a binary
# LD is a Makefile variable for the linker 
# -Ttext sets the address of the .text section
bootloader_link_binary: $(BOOTLOADER_OBJECTS)
	@printf "Starting step 'bootloader_link_binary'\n\n"
	$(LD) -o ./$(BOOTLOADER_BUILD_DIR)/$(BOOTLOADER_NAME) $^ $(BOOTLOADER_LDFLAGS) -Ttext 0x0
	@printf "\nCompleted step 'bootloader_link_binary'\n\n"

bootloader_write_iso:
	@printf "Starting step 'bootloader_write_iso'\n\n"
	dd if=/dev/zero of=./$(OUTPUT_DIR)/$(BOOTLOADER_NAME).iso bs=1 count=512 && \
	dd if=./$(BOOTLOADER_BUILD_DIR)/$(BOOTLOADER_NAME) of=./$(OUTPUT_DIR)/$(BOOTLOADER_NAME).iso conv=notrunc bs=512 count=1
	@printf "\nCompleted step 'bootloader_write_iso'\n\n"

# -----------------------------------------------
# END
# BOOTLOADER
# -----------------------------------------------