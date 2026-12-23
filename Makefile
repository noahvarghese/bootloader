OUTPUT_DIR=bin
OS_NAME=os
OS_ISO=$(OUTPUT_DIR)/$(OS_NAME).iso

# -----------------------------------------------
# BEGIN
# COMMON
# -----------------------------------------------

all: create_output_directory clean bootloader kernel write_os_iso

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
BOOTLOADER_BINARY=$(BOOTLOADER_BUILD_DIR)/$(BOOTLOADER_NAME)
BOOTLOADER_ISO=$(OUTPUT_DIR)/$(BOOTLOADER_NAME).iso

BOOTLOADER_ASSEMBLER=as

bootloader: bootloader_create_output_directory bootloader_clean bootloader_link_binary bootloader_write_iso

bootloader_create_output_directory:
	@printf "Starting step 'bootloader_create_output_directory'\n\n"
	mkdir -p {$(BOOTLOADER_BUILD_DIR),$(BOOTLOADER_OBJECT_DIR)}
	@printf "\nCompleted step 'bootloader_create_output_directory'\n\n"

bootloader_clean:
	@printf "Starting step 'bootloader_clean'\n\n"
	rm -rf $(BOOTLOADER_BUILD_DIR)/*;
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
	dd if=/dev/zero of=$(BOOTLOADER_ISO) bs=1 count=512
	dd if=$(BOOTLOADER_BINARY) of=$(BOOTLOADER_ISO) conv=notrunc bs=512 count=1
	@printf "\nCompleted step 'bootloader_write_iso'\n\n"

# -----------------------------------------------
# END
# BOOTLOADER
# -----------------------------------------------

# -----------------------------------------------
# BEGIN
# KERNEL
# -----------------------------------------------


KERNEL_NAME=kernel
KERNEL_ENTRY_DIR=packages/$(KERNEL_NAME)
KERNEL_SOURCE_DIR=$(KERNEL_ENTRY_DIR)/src
KERNEL_BUILD_DIR=$(KERNEL_ENTRY_DIR)/build
KERNEL_OBJECT_DIR=$(KERNEL_ENTRY_DIR)/obj
KERNEL_COMPILER=i686-elf-gcc
KERNAL_C_FLAGS=-std=gnu99 -ffreestanding -O2 -Wall -Wextra
KERNEL_BINARY=$(KERNEL_BUILD_DIR)/$(KERNEL_NAME)
KERNEL_ISO=$(OUTPUT_DIR)/$(KERNEL_NAME).iso

KERNEL_SOURCES=$(wildcard $(KERNEL_SOURCE_DIR)/*.c)
KERNEL_OBJECTS=$(patsubst $(KERNEL_SOURCE_DIR)/%.c, $(KERNEL_OBJECT_DIR)/%.o, $(KERNEL_SOURCES))

kernel: kernal_create_output_directory kernel_clean kernel_link_binary kernel_write_iso

kernal_create_output_directory:
	@printf "Starting step 'kernel_create_output_directory'\n\n"
	mkdir -p {$(KERNEL_BUILD_DIR),$(KERNEL_OBJECT_DIR)}
	@printf "\nCompleted step 'kernel_create_output_directory'\n\n"

kernel_clean:
	@printf "Starting step 'kernel_clean'\n\n"
	rm -rf $(KERNEL_BUILD_DIR)/*;
	rm -rf $(KERNEL_OBJECT_DIR)/*;
	@printf "\nCompleted step 'kernel_clean'\n\n"

$(KERNEL_OBJECT_DIR)/%.o: $(KERNEL_SOURCE_DIR)/%.c
	$(KERNEL_COMPILER) -o $@ -c $< $(KERNAL_C_FLAGS)

kernel_link_binary: $(KERNEL_OBJECTS)
	@printf "Starting step 'kernel_link_binary'\n\n"
	$(LD) -o ./$(KERNEL_BUILD_DIR)/$(KERNEL_NAME) $^ $(BOOTLOADER_LDFLAGS) -Ttext 0x0
	@printf "\nCompleted step 'kernel_link_binary'\n\n"

kernel_write_iso:
	@printf "Starting step 'kernel_write_iso'\n\n"
	dd if=$(KERNEL_BINARY) of=$(KERNEL_ISO) conv=notrunc bs=4 count=1
	@printf "\nCompleted step 'kernel_write_iso'\n\n"

# -----------------------------------------------
# END
# KERNEL
# -----------------------------------------------


# -----------------------------------------------
# BEGIN
# OS
# -----------------------------------------------

write_os_iso:
	@printf "Starting step 'write_os_iso'\n\n"
	dd if=$(BOOTLOADER_ISO) of=$(OS_ISO) conv=notrunc bs=512 count=1
	dd if=$(KERNEL_ISO) of=$(OS_ISO) oflag=append conv=notrunc bs=512 count=1
	@printf "\nCompleted step 'write_os_iso'\n\n"

# -----------------------------------------------
# END
# OS
# -----------------------------------------------