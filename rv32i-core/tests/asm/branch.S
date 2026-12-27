# branch.S - all six conditional branches, taken and not taken.
# "Taken" means the branch jumps; "not taken" means it falls through.
#include "test.h"

TEST_BEGIN
    addi x1, zero, 5
    addi x2, zero, 7
    addi x4, zero, -1          # 0xFFFFFFFF: -1 if signed, huge if unsigned
    addi x5, zero, 1

    # BNE: branch if not equal
    bne  x1, x2, 1f            # 5 != 7 -> taken
    FAIL_IF_HERE 2
1:  addi gp, zero, 3
    bne  x1, x1, fail          # 5 != 5? no -> not taken

    # BLT: branch if less than (signed)
    blt  x4, x5, 1f            # -1 < 1 -> taken
    FAIL_IF_HERE 4
1:  addi gp, zero, 5
    blt  x5, x4, fail          # 1 < -1? no
    addi gp, zero, 6
    blt  x1, x1, fail          # 5 < 5? no

    # BGE: branch if greater or equal (signed)
    bge  x5, x4, 1f            # 1 >= -1 -> taken
    FAIL_IF_HERE 7
1:  bge  x1, x1, 1f            # 5 >= 5 -> taken
    FAIL_IF_HERE 8
1:  addi gp, zero, 9
    bge  x4, x5, fail          # -1 >= 1? no

    # BLTU: branch if less than (unsigned)
    bltu x5, x4, 1f            # 1 < 0xFFFFFFFF -> taken
    FAIL_IF_HERE 10
1:  addi gp, zero, 11
    bltu x4, x5, fail          # 0xFFFFFFFF < 1? no

    # BGEU: branch if greater or equal (unsigned)
    bgeu x4, x5, 1f            # 0xFFFFFFFF >= 1 -> taken
    FAIL_IF_HERE 12
1:  addi gp, zero, 13
    bgeu x5, x4, fail          # 1 >= 0xFFFFFFFF? no

    # BEQ (works today, kept so the file covers all six)
    beq  x1, x1, 1f
    FAIL_IF_HERE 14
1:  addi gp, zero, 15
    beq  x1, x2, fail

    jal  zero, pass
TEST_END
