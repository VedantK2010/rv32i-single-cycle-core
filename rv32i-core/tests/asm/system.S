# system.S - FENCE and ECALL.
#   FENCE (Fence): orders memory accesses. On this one-core CPU it does nothing,
#                  so the program must simply carry on.
#   ECALL (Environment Call): asks the "environment" (OS) for help. This CPU has
#                  no OS, so ECALL stops it. The exit code is in a0 (0 = success),
#                  and the testbench reports PASS for exit code 0.
#include "test.h"

TEST_BEGIN
    addi x5, zero, 1
    fence
    addi x5, x5, 1
    CHECK 2, x5, 2          # FENCE did not stop or break anything

    addi a0, zero, 0        # exit code 0 = success
    ecall                   # the CPU must stop here
    FAIL_IF_HERE 3          # only reached if ECALL did not stop the CPU
TEST_END
