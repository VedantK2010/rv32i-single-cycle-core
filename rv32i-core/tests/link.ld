/*
 * Linker script: tells the linker WHERE in memory each part of a program goes.
 *
 * Our core starts running at address 0 after reset, so the code (.text) must
 * start at 0. Data (.data) is placed right after the code. The whole image is
 * loaded into BOTH instruction memory and data memory by the testbench, so
 * loads can read constants that live in the same file as the code.
 *
 * Memory is only 1 KB for now (addresses 0x000 - 0x3FF). The test macros load
 * values with "lw rd, %lo(label)(zero)", which needs every label below 0x800.
 */
OUTPUT_ARCH(riscv)
ENTRY(_start)

SECTIONS
{
    . = 0x00000000;
    .text : { *(.text.init) *(.text*) }
    .data : { *(.data*) *(.rodata*) *(.sdata*) *(.bss*) *(.sbss*) }
    _end = .;
    ASSERT(_end <= 0x400, "Program is larger than the 1 KB memory")
}
