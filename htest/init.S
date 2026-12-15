.section .rodata
msg:
  .ascii "\nLINUX_CVA6_RTL_INIT_PASS\n"
.equ msg_len, . - msg

.section .data
.align 4
ts:
  .dword 0
  .dword 30000000

.section .text
.globl _start
_start:
  /* write(1, msg, msg_len) -> SYS_write = 64 */
  li a0, 1
  la a1, msg
  li a2, msg_len
  li a7, 64
  ecall

  /* nanosleep(&ts, NULL) -> SYS_nanosleep = 101 */
  la a0, ts
  li a1, 0
  li a7, 101
  ecall

  /* reboot(0xfee1dead, 672274793, 0x4321fedc, 0) -> SYS_reboot = 142 (POWER_OFF) */
  li a0, 0xfee1dead
  li a1, 672274793
  li a2, 0x4321fedc
  li a3, 0
  li a7, 142
  ecall

1:
  wfi
  j 1b
