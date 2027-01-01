// riscv_test.h - our own small "environment" for the official riscv-tests.
//
// Every riscv-tests program includes "riscv_test.h" and uses a few macros
// from it: where the code starts, and how to report PASS or FAIL.
// The official version does this with CSRs and traps (machine mode), which
// this CPU does not have, so this file replaces it. The test files
// themselves (third_party/riscv-tests/isa/...) are used unmodified.
//
// How results are reported (same idea as the official environment):
//   PASS: a0 = 0, then ECALL                 -> testbench prints PASS
//   FAIL: a0 = number of the failing test,
//         then ECALL                         -> testbench prints FAIL with that number
// (a7 = 93 is the "exit" request number on Linux; set only to match the
//  official environment, our testbench does not look at it.)

#ifndef _ENV_RV32I_SINGLE_CYCLE_H
#define _ENV_RV32I_SINGLE_CYCLE_H

// The tests keep the current test number in register gp (x3).
#define TESTNUM gp

// "Which kind of machine is this test for?" Nothing to set up here.
#define RVTEST_RV32U
#define RVTEST_RV64U

// Start of the program: our linker script puts .text.init at address 0,
// which is where the CPU starts after reset. All registers are 0 after reset.
#define RVTEST_CODE_BEGIN       \
        .section .text.init;    \
        .align  2;              \
        .globl  _start;         \
_start:

// The tests never fall through to here; if they do, this CSR instruction is
// illegal on this CPU, so the CPU stops and the testbench reports it.
#define RVTEST_CODE_END         \
        unimp

#define RVTEST_PASS             \
        li      a7, 93;         \
        li      a0, 0;          \
        ecall

// TESTNUM is never 0 when a check fails; loop if it is, like the official file.
#define RVTEST_FAIL             \
1:      beqz    TESTNUM, 1b;    \
        li      a7, 93;         \
        mv      a0, TESTNUM;    \
        ecall

#define RVTEST_DATA_BEGIN       \
        .align 4;               \
        .global begin_signature; \
begin_signature:

#define RVTEST_DATA_END         \
        .align 4;               \
        .global end_signature;  \
end_signature:

#endif
