# RV32I Single-Cycle Core

A 32-bit RISC-V processor written in Verilog. It implements the base integer
instruction set **RV32I** as a **single-cycle** design: every instruction is
fetched, decoded, executed and written back in one clock cycle.

It passes the official **riscv-tests** (rv32ui) in simulation and runs C programs
compiled with GCC. It has been verified in simulation only (Icarus Verilog);
it has not been run on an FPGA yet.

## Results

All numbers below come from `make check` (Icarus Verilog 12, GCC 13.2).

| Test suite | Result |
|---|---|
| Official [riscv-tests](https://github.com/riscv-software-src/riscv-tests), rv32ui | **41 of 43 pass**. The other 2 need features this core does not have: `fence_i` (FENCE.I) and `ma_data` (misaligned loads/stores) |
| Directed assembly tests (`tests/asm/`) | 11 of 11 pass |
| C program (`tests/c/demo.c`), built at `-O0` and `-O2` | 2 of 2 pass |
| Unit testbenches (`sim/tb_*.v`), one module at a time | 8 of 8 pass |

Output of the C program running on the core (`build/c/demo-O2.log`):

```
Hello from the RV32I single-cycle core!
fib(10) = 55  ok
10! = 3628800  ok
1000 / 7 = 142  ok
1000 % 7 = 6  ok
-1000 / 7 = -142  ok
sorted: -8 -3 0 1 5 7 12 42
array is sorted = 1  ok
smallest = -8  ok
largest = 42  ok
sum of squares = 2056  ok
strlen("RISC-V") = 6  ok
reversed: V-CSIR
reversed ok = 1  ok
day 4 is Fri = 1  ok
All checks passed.
RESULT: PASS (ecall, exit code 0, 8431 cycles)
```

## Block diagram

![Datapath of the RV32I single-cycle core](docs/block_diagram.svg)

## Supported instructions

All 37 user-level RV32I instructions, plus FENCE, ECALL and EBREAK:

| Group | Instructions |
|---|---|
| Register-register arithmetic | `add` `sub` `and` `or` `xor` `sll` `srl` `sra` `slt` `sltu` |
| Register-immediate arithmetic | `addi` `andi` `ori` `xori` `slli` `srli` `srai` `slti` `sltiu` |
| Loads | `lb` `lh` `lw` `lbu` `lhu` |
| Stores | `sb` `sh` `sw` |
| Branches | `beq` `bne` `blt` `bge` `bltu` `bgeu` |
| Jumps | `jal` `jalr` |
| Upper immediates | `lui` `auipc` |
| System | `fence`: does nothing, because this core has one hart and finishes every memory access in order. `ecall` and `ebreak` **stop the CPU** (there is no operating system or debugger to hand them to). |

An instruction the core does not know (an unknown opcode, an invalid `funct3`, the
all-zero word, or a CSR instruction) is flagged as **illegal**: it changes nothing
and stops the CPU. The `halt` and `illegal` outputs of `cpu` show why it stopped.

### Not supported (yet)

- **FENCE.I** (Zifencei). Code and data are in separate memories, so a program cannot modify its own code.
- **Misaligned loads and stores**, for example a word at an address that is not a multiple of 4.
- **CSRs, traps, interrupts and privilege modes.** ECALL, EBREAK and illegal instructions stop the CPU instead of trapping.
- **Multiply and divide** (the M extension). C programs still use `*`, `/` and `%`: GCC calls helper functions from `libgcc` that do them with shifts and adds.
- **Illegal-instruction detection** checks the opcode and `funct3`. Of the 7 `funct7` bits it only sees bit 30, so a few invalid encodings (for example M-extension instructions) are not flagged.

## Memory map

| Address | What |
|---|---|
| `0x0000 - 0x3FFF` | Instruction memory, 16 KB. Execution starts at address 0 after reset. |
| `0x0000 - 0x3FFF` | Data memory (RAM), 16 KB. A separate memory from the instruction memory (Harvard design). |
| `0xFFFFFFF8` | Console (simulation): a byte stored here is printed by the testbench. |
| `0xFFFFFFFC` | Test mailbox (simulation): the directed tests store their result here. |

The testbench loads the same program image into both memories, so constants and
initialised global variables are in RAM when the program starts. Stores outside
`0x0000 - 0x3FFF` do not change the RAM. The memory size is set in one place,
`MEM_ADDR_BITS` in `rtl/cpu.v`.

## How it is tested

1. **Directed assembly tests** (`tests/asm/`): one small self-checking program per
   instruction group, written before the fixes to show each bug. The checking code
   itself only uses the simplest instructions (ADDI, LW, BEQ, JAL), so a broken
   instruction cannot hide its own failure. A test reports by storing to the mailbox:
   1 = pass, any other value = the number of the failing check.
2. **Official riscv-tests** (`third_party/riscv-tests`, a git submodule, used
   unmodified). Their usual environment needs CSRs and traps, so
   `tests/riscv-tests-env/riscv_test.h` replaces it: each test ends with ECALL and
   an exit code (0 = pass, otherwise the number of the failing test case).
3. **A C program** (`tests/c/demo.c`) with recursion, loops, arrays, strings, global
   variables, a `switch`, and multiply/divide through `libgcc`. `tests/c/crt0.S`
   sets up the stack and calls `main()`; `main`'s return value becomes the exit
   code. It is built twice, without optimisation (`-O0`: everything goes through
   the stack) and with it (`-O2`: values stay in registers), and both must pass.
4. **Unit testbenches** (`sim/tb_*.v`) test each module on its own.

During development each fix was also checked the other way round: the fix was
deliberately broken (for example SRA without `$signed`, or SB writing all 4 bytes)
to confirm that a test fails.

## Quick start

You need Icarus Verilog, the RISC-V GNU toolchain and make (GTKWave is optional,
for waveforms). On Ubuntu or Linux Mint:

```bash
sudo apt install iverilog gcc-riscv64-unknown-elf make gtkwave
```

Get the code, including the riscv-tests submodule, and run everything:

```bash
git clone https://github.com/VedantK2010/rv32i-single-cycle-core.git
cd rv32i-single-cycle-core
git submodule update --init rv32i-core/third_party/riscv-tests
cd rv32i-core
make check
```

| Command | What it does |
|---|---|
| `make check` | all four test suites |
| `make test` | directed assembly tests (`make test T=shift` for one) |
| `make riscv-tests` | official riscv-tests (`make riscv-tests RT="add lb"` for some) |
| `make c-tests` | C programs; their printed output is in `build/c/*.log` |
| `make unit` | unit testbenches |
| `make wave T=shift` | run one directed test and open its waveform in GTKWave |
| `make dump T=shift` | show the machine code (disassembly) of one directed test |
| `make clean` | delete `build/` |

## Repository layout

```
rv32i-core/
├── rtl/                    the processor
│   ├── cpu.v               top level: connects everything below
│   ├── pc.v                program counter
│   ├── instr_mem.v         instruction memory
│   ├── control_unit.v      decodes the instruction into control signals
│   ├── register_file.v     32 registers, x0 = 0
│   ├── imm_generator.v     rebuilds the immediate from the instruction bits
│   ├── alu.v               arithmetic, logic, shifts, comparisons
│   ├── branch_comp.v       branch conditions (=, <, < unsigned)
│   ├── load_store_unit.v   byte/half/word loads and stores
│   └── data_mem.v          data memory with byte enables
├── sim/
│   ├── tb_riscv.v          testbench for all test programs (reports RESULT: ...)
│   └── tb_*.v              unit testbenches
├── tests/
│   ├── asm/                directed assembly tests
│   ├── c/                  C programs and their start-up code (crt0.S)
│   ├── riscv-tests-env/    our environment header for the official tests
│   ├── test.h              macros for the directed tests
│   └── link.ld             memory layout for every test program
├── third_party/riscv-tests official test suite (git submodule)
├── software/               the first hand-made program, used by sim/tb_cpu.v
├── docs/block_diagram.svg
└── Makefile
```

## Design notes

- **Single cycle.** One instruction per clock (CPI = 1). The clock period has to cover the longest path: instruction memory → register file → ALU → data memory → result mux → register file.
- **Branches use their own comparator** (`branch_comp.v`) rather than the ALU's result, so every branch condition is a direct compare of rs1 and rs2.
- **The ALU's first input can be rs1, the PC or 0.** That one mux gives AUIPC (PC + imm) and LUI (0 + imm). LUI needs a real 0 here, because its register field bits are part of the immediate, not a register number.
- **Stopping means "jump to yourself".** On ECALL, EBREAK or an illegal instruction the next PC is the current PC, so the CPU stays on that instruction.
- **Stores use byte enables.** The load/store unit moves the value into the right byte lane(s) and enables only those bytes, so SB and SH leave the rest of the word alone.

## History

The first version of this core ran a small hand-made program, but only part of
RV32I actually worked. BNE, BLT, BGE, BLTU and BGEU behaved like BEQ. The shifts,
SLTU and SLTIU fell through to ADD. Byte and half-word loads and stores accessed
whole words. JALR, LUI and AUIPC were missing. The test suites above were written
to find these problems, and each fix is a separate commit; see `git log`.

## Next steps

- Synthesise for the PYNQ-Z2 board (Zynq-7020) with Vivado: resource use, maximum clock frequency, and a program running on the board.
- Machine-mode CSRs and traps, so that ECALL and illegal instructions jump to a handler instead of stopping.
- Sv32 virtual memory (an MMU).
- Pipelining.
