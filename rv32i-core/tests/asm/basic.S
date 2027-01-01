# basic.S - instructions that already work. This test should PASS today.
# It proves the referee (testbench + macros) can say PASS, not only FAIL.
#include "test.h"

TEST_BEGIN
    addi x1, zero, 5
    addi x2, zero, 7
    addi x4, zero, -1          # x4 = 0xFFFFFFFF
    CHECK 2, x1, 5

    add  x5, x1, x2
    CHECK 3, x5, 12
    sub  x5, x1, x2
    CHECK 4, x5, -2
    and  x5, x1, x2            # 0101 & 0111 = 0101
    CHECK 5, x5, 5
    or   x5, x1, x2            # 0101 | 0111 = 0111
    CHECK 6, x5, 7
    xor  x5, x1, x2            # 0101 ^ 0111 = 0010
    CHECK 7, x5, 2
    slt  x5, x4, x1            # signed: -1 < 5 -> 1
    CHECK 8, x5, 1

    # store a word, then load it back
    sw   x2, %lo(scratch)(zero)
    lw   x6, %lo(scratch)(zero)
    CHECK 9, x6, 7

    # beq taken and not taken
    addi gp, zero, 10
    beq  x1, x2, fail          # 5 == 7? no, so must NOT branch
    beq  x1, x1, 1f            # must branch
    FAIL_IF_HERE 11
1:
    # jal: jumps, and saves the return address (address of next instruction)
    jal  ra, 2f
after_jal:
    FAIL_IF_HERE 12
2:
    CHECK 13, ra, after_jal

    jal  zero, pass

    .pushsection .data
    .balign 4
scratch: .word 0
    .popsection

TEST_END
