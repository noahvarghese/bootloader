.code16
.global _start

.text
_start:
  call save_boot_drive
  call print_a
  call halt

halt:
  hlt
  jmp halt

boot_drive:
  .byte 0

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
