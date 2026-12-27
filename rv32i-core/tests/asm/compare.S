# compare.S - SLTU/SLTIU (unsigned "set if less than"), with SLT/SLTI for contrast.
# The same bits 0xFFFFFFFF are -1 when signed but 4294967295 when unsigned.
#include "test.h"

TEST_BEGIN
    addi x1, zero, 5
    addi x2, zero, 7
    addi x4, zero, -1          # 0xFFFFFFFF

    sltu  x5, x1, x2           # 5 < 7 -> 1
    CHECK 2, x5, 1
    sltu  x5, x2, x1           # 7 < 5 -> 0
    CHECK 3, x5, 0
    sltu  x5, x1, x4           # 5 < 4294967295 -> 1   (signed would say 0)
    CHECK 4, x5, 1
    sltiu x5, x1, -1           # immediate -1 is also 0xFFFFFFFF here -> 1
    CHECK 5, x5, 1
    sltiu x5, x1, 3            # 5 < 3 -> 0
    CHECK 6, x5, 0

    slt   x5, x4, x1           # signed: -1 < 5 -> 1
    CHECK 7, x5, 1
    slti  x5, x4, 0            # signed: -1 < 0 -> 1
    CHECK 8, x5, 1

    jal  zero, pass
TEST_END
