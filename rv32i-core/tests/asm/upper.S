# upper.S - LUI and AUIPC (the "upper immediate" instructions).
# LUI   rd, imm : rd = imm << 12
# AUIPC rd, imm : rd = PC + (imm << 12)
#include "test.h"

TEST_BEGIN
    lui   x6, 0x12345
    CHECK 2, x6, 0x12345000
    lui   x7, 0xFFFFF
    CHECK 3, x7, 0xFFFFF000

here1:
    auipc x8, 0
    CHECK 4, x8, here1
here2:
    auipc x9, 1
    CHECK 5, x9, here2 + 0x1000

    jal  zero, pass
TEST_END
