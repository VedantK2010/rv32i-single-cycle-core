# shift.S - SLL/SRL/SRA and their immediate forms SLLI/SRLI/SRAI.
# SRL fills the top with zeros; SRA copies the sign bit (keeps negatives negative).
#include "test.h"

TEST_BEGIN
    addi x1, zero, 5
    addi x2, zero, -16         # 0xFFFFFFF0
    addi x10, zero, 3
    addi x11, zero, 33         # only the low 5 bits count: 33 -> 1

    slli x5, x1, 2
    CHECK 2, x5, 20
    srli x5, x2, 1
    CHECK 3, x5, 0x7FFFFFF8
    srai x5, x2, 2
    CHECK 4, x5, -4

    sll  x5, x1, x10
    CHECK 5, x5, 40
    srl  x5, x2, x10
    CHECK 6, x5, 0x1FFFFFFE
    sra  x5, x2, x10
    CHECK 7, x5, -2
    sll  x5, x1, x11
    CHECK 8, x5, 10

    jal  zero, pass
TEST_END
