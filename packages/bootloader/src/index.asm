.code16
.global _start

.bss
  boot_drive: .zero 1
  idtr: .zero 6
  log_data: .zero 10
  log_data_read_offset: .zero 1

.text
_start:
  call disable_interrupts
  # setup stack and registers
  call enable_interrupts
  call save_boot_drive
  call print_a
  call halt

halt:
  hlt
  jmp halt

disable_interrupts:
  cli
  sidt [idtr]
  movl $idtr, %eax 
  call log
  movb $0, %al
  movb %al, [idtr + 2] # zero out the limit to prevent interrupts
  lidt [idtr]
  ret

store_idtr:
  sidt [idtr]

enable_interrupts:
  sti
  ret

log:
  movl %eax, %ebx # move address over so stosb can use eax
  movb $0x0e, %ah
  movl $0, %ecx
  movb (%ebx, %ecx), %al
  int $0x10
  incl %ecx
  cmpl $10, %ecx
  jne log 
  movl $0, %ecx
  ret

print_a:
  movl $0x0e41, %eax # sets AH to 0x0e (function teletype) and al to 0x41 (ASCII "A")
  int $0x10 # call the function in ah from interrupt 0x10
  ret

save_boot_drive:
  movb %dl, boot_drive # move the drive name to memory for later
  ret

/* MBR boot signature */
.org    510     # start at the 510th byte
.word   0xaa55  # Write this value to the 511th and 512th bytes
