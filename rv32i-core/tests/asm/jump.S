# jump.S - JALR: jump to (rs1 + offset) with bit 0 cleared, save PC+4 in rd.
# This is how functions return ("ret" is really "jalr x0, 0(ra)").
#include "test.h"

TEST_BEGIN
    # plain jalr, saves the return address in ra
    addi x5, zero, %lo(target1)
    jalr ra, 0(x5)
ret1:
    FAIL_IF_HERE 2
target1:
    CHECK 3, ra, ret1

    # offset is added, then bit 0 is cleared: (target2 - 1) + 2 = target2 + 1 -> target2
    addi x5, zero, %lo(target2)
    addi x5, x5, -1
    jalr zero, 2(x5)
    FAIL_IF_HERE 4
target2:

    # rd == rs1: the jump must use the OLD value of x5
    addi x5, zero, %lo(target3)
    jalr x5, 0(x5)
ret3:
    FAIL_IF_HERE 5
target3:
    CHECK 6, x5, ret3

    jal  zero, pass
TEST_END
