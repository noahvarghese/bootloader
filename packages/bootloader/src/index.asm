.code16
.global _start

.bss
  boot_drive: .zero 1

.text
_start:
  movb %dl, boot_drive # move the drive name to memory for later
  cli # ignore interrupts
  movl $0, %eax
  movl $0, %ebx
  movl $0, %ecx
  movl $0, %edx
  movl $0, %ebp
  movl $0, %esi
  movl $0, %edi
  movl $0, %esp
  movw %ax, %cs
  movw %ax, %ss
  movw %ax, %ds
  movw %ax, %es
  movw %ax, %fs
  movw %ax, %gs
  sti # enable interrupts
  call print_a
  call halt

halt:
  hlt
  jmp halt

print_a:
  movl $0x0e41, %eax # sets AH to 0x0e (function teletype) and al to 0x41 (ASCII "A")
  int $0x10 # call the function in ah from interrupt 0x10
  ret

/* MBR boot signature */
.org    510     # start at the 510th byte
.word   0xaa55  # Write this value to the 511th and 512th bytes
