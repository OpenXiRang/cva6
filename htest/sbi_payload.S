.section .text.init
.globl _start
_start:
  /* S-mode: query sbi_get_spec_version (EID=0x10, FID=0) */
  li a7, 0x10
  li a6, 0
  ecall
  bnez a0, fail

  /* S-mode: query sbi_get_impl_id (EID=0x10, FID=1) -> must be 1 (OpenSBI) */
  li a7, 0x10
  li a6, 1
  ecall
  bnez a0, fail
  li t0, 1
  bne a1, t0, fail

  /* Print banner via SBI legacy console_putchar (EID=1) */
  la s0, msg_pass
1:
  lbu a0, 0(s0)
  beqz a0, 2f
  li a7, 1
  ecall
  addi s0, s0, 1
  j 1b
2:
  li t0, 0x10001000
  li t1, 1
  sw t1, 0(t0)
fail:
  wfi
  j fail

.section .rodata
msg_pass:
  .asciz "OPENSBI_CVA6_RTL_PASS impl=1\n"
