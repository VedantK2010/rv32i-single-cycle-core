/*
 * test.h - small macros shared by every self-checking test program.
 *
 * HOW A TEST REPORTS ITS RESULT
 *   The program writes one word to the "mailbox" address 0xFFFFFFFC:
 *     value 1        -> PASS
 *     any other value -> FAIL, and the value is the number of the check that failed
 *   Check numbers start at 2 (same rule as the official riscv-tests, where
 *   1 means "pass"). The testbench watches for this write and stops the run.
 *
 *   0xFFFFFFFC is -4, so "sw rX, -4(zero)" reaches it with a single store.
 *   (When this harness was written LUI did not work yet, so this mattered.)
 *
 * WHY THE CHECKS ONLY USE ADDI, LW, BEQ AND JAL
 *   The test code runs on the core we are testing. If a check used an
 *   instruction that is broken (BNE was, when this was written), the referee
 *   itself would give wrong answers. So the checking code only uses the
 *   simplest instructions, which were known to work.
 *
 * REGISTERS RESERVED BY THE MACROS: gp (x3) = current check number,
 *                                   t6 (x31) = expected value.
 * Tests must not use gp or t6 for their own values.
 */

#define MAILBOX_OFFSET -4

    .section .text.init
    .globl _start

/* TEST_BEGIN: the first instruction executed after reset. */
.macro TEST_BEGIN
_start:
    addi gp, zero, 0
.endm

/*
 * CHECK num, reg, expected
 *   If register `reg` does not equal `expected`, jump to fail with check
 *   number `num`. The expected value is stored as a data word and loaded
 *   with LW, so any 32-bit value works without needing LUI.
 *   \@ is a counter the assembler bumps on every macro use, which gives
 *   each CHECK its own unique label names.
 */
.macro CHECK num, reg, expected
    .pushsection .data
    .balign 4
expected_\@:
    .word \expected
    .popsection
    addi gp, zero, \num
    lw   t6, %lo(expected_\@)(zero)
    beq  \reg, t6, ok_\@
    jal  zero, fail
ok_\@:
.endm

/*
 * FAIL_IF_HERE num
 *   For branch and jump tests: put this right after a branch or jump that
 *   should NOT fall through. If the core does fall through, we fail.
 */
.macro FAIL_IF_HERE num
    addi gp, zero, \num
    jal  zero, fail
.endm

/* TEST_END: the pass and fail exits. Every test finishes here. */
.macro TEST_END
pass:
    addi a0, zero, 1
    sw   a0, MAILBOX_OFFSET(zero)
pass_loop:
    jal  zero, pass_loop
fail:
    sw   gp, MAILBOX_OFFSET(zero)
fail_loop:
    jal  zero, fail_loop
.endm
