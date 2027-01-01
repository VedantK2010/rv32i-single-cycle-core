# crt0.S - start-up code for C programs ("C runtime zero").
#
# A C program cannot start by itself: something must first give it a stack
# and then call main(). After reset the CPU starts here, at address 0.
#
#   1. sp = top of RAM. The stack grows downwards from there; each function
#      call pushes its saved registers and local variables onto it.
#   2. call main().
#   3. main's return value is in a0. ECALL with it as the exit code:
#      0 = success (the testbench prints PASS), anything else = FAIL.
#
# Global variables need no copying: the testbench loads the whole program
# image (code and data, including zero-filled .bss) into RAM before reset.

    .section .text.init
    .globl _start
_start:
    la      sp, _stack_top      # from tests/link.ld: the end of the 16 KB RAM
    call    main                # a0 = return value of main()
    li      a7, 93              # 93 = "exit" request number (as on Linux)
    ecall                       # stop; a0 = exit code
1:  j       1b                  # never reached
