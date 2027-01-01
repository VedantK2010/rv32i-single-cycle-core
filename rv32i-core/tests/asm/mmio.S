# mmio.S - a store to an address outside the RAM must not change the RAM.
# The RAM is 16 KB (addresses 0x0000 - 0x3FFF). Without an address check, a
# store to 0xFFFFFFF8 (the testbench console) would "wrap around" to 0x3FF8,
# the top of RAM, where C programs keep their stack.
#include "test.h"

TEST_BEGIN
    li   x5, 0x3FF8         # top of RAM
    li   x6, 0x12345678
    sw   x6, 0(x5)          # put a known value there
    addi x7, zero, 10       # 10 = newline character
    sw   x7, -8(zero)       # store to 0xFFFFFFF8: outside the RAM (console)
    lw   x8, 0(x5)
    CHECK 2, x8, 0x12345678 # the RAM word must be unchanged

    jal  zero, pass
TEST_END
