/*
 * Linker script: tells the linker WHERE in memory each part of a program goes.
 *
 * Our core starts running at address 0 after reset, so the code (.text) must
 * start at 0. Data (.data) is placed right after the code. The whole image is
 * loaded into BOTH instruction memory and data memory by the testbench, so
 * loads can read constants that live in the same file as the code.
 *
 * Memory is 16 KB (addresses 0x0000 - 0x3FFF), set by ADDR_BITS in
 * rtl/instr_mem.v and rtl/data_mem.v. Our own test macros (tests/test.h) load
 * values with "lw rd, %lo(label)(zero)", which needs their labels below 0x800;
 * our small tests easily fit.
 */
OUTPUT_ARCH(riscv)
ENTRY(_start)

SECTIONS
{
    . = 0x00000000;
    .text : { *(.text.init) *(.text*) }
    .data : { *(.data*) *(.rodata*) *(.srodata*) *(.sdata*) *(.bss*) *(.sbss*) *(COMMON) }
    _end = .;
    ASSERT(_end <= 0x4000, "Program is larger than the 16 KB memory")

    /* C programs: the stack starts at the end of RAM and grows downwards
       (tests/c/crt0.S sets sp to this). */
    _stack_top = 0x4000;
}
