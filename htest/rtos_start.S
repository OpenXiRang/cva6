.section .text.init
.globl _start
_start:
  csrw mie, zero
  la sp, _stack_top
  la t0, freertos_risc_v_trap_handler
  csrw mtvec, t0
  la t0, __bss_start
  la t1, __bss_end
1:
  bge t0, t1, 2f
  sd zero, 0(t0)
  addi t0, t0, 8
  j 1b
2:
  call main
3:
  wfi
  j 3b
