# loadstore.S - byte and half-word loads and stores.
# Memory is little-endian: the lowest byte of a word sits at the lowest address.
#   src = 0x8180FF7F is stored as bytes: [src+0]=7F [src+1]=FF [src+2]=80 [src+3]=81
# LB/LH sign-extend (copy the top bit upward); LBU/LHU zero-extend.
#include "test.h"

TEST_BEGIN
    addi x10, zero, %lo(src)
    addi x11, zero, %lo(buf)

    lw   x5, 0(x10)
    CHECK 2, x5, 0x8180FF7F    # LW works today

    lb   x5, 0(x10)
    CHECK 3, x5, 0x0000007F
    lb   x5, 1(x10)
    CHECK 4, x5, 0xFFFFFFFF
    lbu  x5, 1(x10)
    CHECK 5, x5, 0x000000FF
    lb   x5, 2(x10)
    CHECK 6, x5, 0xFFFFFF80
    lbu  x5, 3(x10)
    CHECK 7, x5, 0x00000081

    lh   x5, 0(x10)
    CHECK 8, x5, 0xFFFFFF7F
    lhu  x5, 0(x10)
    CHECK 9, x5, 0x0000FF7F
    lh   x5, 2(x10)
    CHECK 10, x5, 0xFFFF8180
    lhu  x5, 2(x10)
    CHECK 11, x5, 0x00008180

    # stores must change ONLY the bytes they target
    addi x20, zero, 0xAB
    sb   x20, 1(x11)
    lw   x5, 0(x11)
    CHECK 12, x5, 0x0000AB00
    addi x21, zero, -2         # 0xFFFFFFFE
    sh   x21, 2(x11)
    lw   x5, 0(x11)
    CHECK 13, x5, 0xFFFEAB00
    sb   x21, 0(x11)
    lw   x5, 0(x11)
    CHECK 14, x5, 0xFFFEABFE

    jal  zero, pass

    .pushsection .data
    .balign 4
src: .word 0x8180FF7F
buf: .word 0x00000000
    .popsection
TEST_END
