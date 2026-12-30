# ebreak.S - EBREAK (Environment Break) is for debuggers: "stop here".
# This CPU has no debugger, so EBREAK stops it.
# EXPECT: EBREAK
#include "test.h"

TEST_BEGIN
    addi x5, zero, 1
    ebreak                  # the CPU must stop here
    FAIL_IF_HERE 2          # only reached if EBREAK did not stop the CPU
TEST_END
