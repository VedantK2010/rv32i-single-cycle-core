# From an 8-bit CPU to a RISC-V Core

This repository follows a journey from basic digital logic to a working 32-bit
RISC-V processor in Verilog: first a small 8-bit CPU with its own instruction
set, then a single-cycle core for the official RISC-V base instruction set, RV32I.

## Projects

* **[`/8-bit-cpu`](./8-bit-cpu/)**: a custom 8-bit CPU built from scratch with its
  own minimal instruction set (8 instructions, 4 registers). Single-cycle, Harvard
  memories. It runs a hand-assembled program (loads 5 and 7, adds them, outputs 12,
  halts), checked in simulation. It was the practical introduction to datapaths,
  control units and Verilog testbenches.
* **[`/rv32i-core`](./rv32i-core/)**: a 32-bit single-cycle RISC-V core that
  implements all 37 user-level RV32I instructions (plus FENCE, ECALL and EBREAK).
  In simulation it passes **41 of the 43 official riscv-tests** (rv32ui). The other
  two need FENCE.I and misaligned access, which it does not support. It also runs C
  programs compiled with GCC. See its [README](./rv32i-core/README.md) for the
  block diagram, test results and how to run everything with `make check`.

## Roadmap and progress

- [x] **Phase 0: Setup**
  - Installed Icarus Verilog and GTKWave, and set up the simulation environment.
- [x] **Phase 1: Verilog fundamentals**
  - Combinational and sequential logic, FSMs and testbenches.
  - Built basic components (adders, MUXes, flip-flops) in `8-bit-cpu/exercises/`.
- [x] **Phase 2: Design and build an 8-bit CPU**
  - Designed a minimal 8-bit instruction set on paper.
  - Built the datapath (registers, ALU, PC, memories) and the control unit.
  - Verified a hand-assembled test program in simulation.
- [x] **Phase 3: Bridge to RISC-V**
  - Moved from the custom instruction set to the RISC-V specification.
  - Mapped the 6 instruction formats (R, I, S, B, U, J) and the 32-register architecture.
- [x] **Phase 4: Single-cycle RV32I core**
  - 32-bit datapath with all 37 user-level RV32I instructions: arithmetic, logic,
    shifts, comparisons, byte/half/word loads and stores, all six branches, JAL,
    JALR, LUI and AUIPC, plus FENCE, ECALL and EBREAK.
  - The first version only ran a small hand-made program correctly; several
    instruction groups were broken or missing. They were found with the tests
    below and fixed one commit at a time.
- [x] **Phase 5: Toolchain integration**
  - C programs compiled with the RISC-V GNU toolchain (GCC) run on the core: function
    calls and recursion, loops, arrays, strings, and multiply/divide through `libgcc`.
- [x] **Phase 6: Verification**
  - The official riscv-tests (rv32ui) with a small environment header of our own:
    41 of 43 pass.
  - Directed assembly tests, a self-checking C program and unit testbenches, all
    run with one command (`make check`).
- [ ] **Phase 7: FPGA**
  - Synthesise the core for the PYNQ-Z2 board (Zynq-7020) with Vivado, run a program
    on the board, and report resource use and maximum clock frequency.
- [ ] **Phase 8: Privileged architecture**
  - Machine-mode CSRs and traps, then Sv32 virtual memory (an MMU).
- [ ] **Stretch goal: pipelining**
  - Turn the single-cycle core into a pipeline and handle hazards (forwarding, stalls).

## Tools used

* **Icarus Verilog** (iverilog): compilation and simulation
* **GTKWave**: waveform viewing and debugging
* **RISC-V GNU toolchain** (`riscv64-unknown-elf-gcc`): assembling and compiling test programs
* **GNU Make**: building and running all the tests
