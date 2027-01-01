# illegal.S - an instruction the CPU does not know must stop it, not be skipped.
# The all-zero word is defined as illegal by RISC-V, so a program that runs
# off into empty memory stops at once instead of running on silently.
# EXPECT: ILLEGAL
#include "test.h"

TEST_BEGIN
    addi x5, zero, 1
    .word 0x00000000        # not an instruction
    FAIL_IF_HERE 2          # only reached if the CPU skipped it
TEST_END
