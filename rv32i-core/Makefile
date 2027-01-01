# Makefile for the RV32I single-cycle core
#
#   make test           run our own assembly tests (tests/asm/), print a PASS/FAIL table
#   make test T=shift   run only tests/asm/shift.S (T can also be a list: T="shift jump")
#   make riscv-tests    run the official riscv-tests (rv32ui), print a PASS/FAIL table
#   make riscv-tests RT="add lb"   run only some of them
#   make c-tests        compile the C programs in tests/c/ (at -O0 and -O2) and run them
#   make unit           run the unit testbenches (one module at a time, sim/tb_*.v)
#   make check          all four of the above
#   make wave T=shift   run one assembly test and open its waveform in GTKWave
#   make dump T=shift   print the disassembly (the instructions) of one assembly test
#   make clean          delete the build/ folder
#
# A test that should end by stopping at EBREAK or at an illegal instruction
# says so with a line "# EXPECT: EBREAK" or "# EXPECT: ILLEGAL" in its .S file.
#
# Flow for one test:  tests/asm/X.S --gcc--> X.elf --objcopy--> X.bin --od--> X.hex
#                     then: vvp sim.vvp +hex=X.hex  --> X.log (last line: "RESULT: ...")
# Everything a program prints (C programs) is in its .log file too.

RISCV_PREFIX ?= riscv64-unknown-elf-
CC      := $(RISCV_PREFIX)gcc
OBJCOPY := $(RISCV_PREFIX)objcopy
OBJDUMP := $(RISCV_PREFIX)objdump

# rv32i = base integer instructions only; ilp32 = int, long and pointers are 32 bits
ARCH    := -march=rv32i -mabi=ilp32
# No C library, no standard startup code, use our memory map, and no linker
# "relaxation" (it could rewrite instructions into forms we have not checked).
LDFLAGS := -nostdlib -nostartfiles -T tests/link.ld -Wl,--no-relax -Wl,--no-warn-rwx-segments

BUILD   := build
RTL     := $(wildcard rtl/*.v)
TB      := sim/tb_riscv.v
SIM     := $(BUILD)/sim.vvp

# ---- our own assembly tests (tests/asm/) ----
ALL_TESTS := $(sort $(basename $(notdir $(wildcard tests/asm/*.S))))
T ?= $(ALL_TESTS)

# ---- official riscv-tests (git submodule in third_party/riscv-tests) ----
# The test files are used unmodified. tests/riscv-tests-env/riscv_test.h is our
# own small replacement for their "environment" (start-up and PASS/FAIL code).
RT_DIR   := third_party/riscv-tests/isa
RT_BUILD := $(BUILD)/rt
# the list of rv32ui tests, read from the suite's own Makefrag
RT_ALL   := $(shell sed -n 's/^\t\([a-z_ ]*[a-z_]\) *\\$$/\1/p' $(RT_DIR)/rv32ui/Makefrag 2>/dev/null)
RT ?= $(RT_ALL)
# Tests this core is known not to pass, and why (shown in the table):
#   fence_i - needs FENCE.I (Zifencei extension), not supported
#   ma_data - needs misaligned loads/stores, not supported
RT_XFAIL := fence_i ma_data
# rv32i_zifencei only so that the assembler accepts fence_i.S
RT_ARCH  := -march=rv32i_zifencei -mabi=ilp32
RT_INC   := -Itests/riscv-tests-env -I$(RT_DIR)/macros/scalar

# ---- C programs (tests/c/) ----
# Each program is built twice: -O0 (no optimisation: everything goes through
# the stack) and -O2 (optimised: values stay in registers, tighter code).
# tests/c/crt0.S is the start-up code; -lgcc adds gcc's helper functions
# (multiply and divide in software, since RV32I has no such instructions).
C_BUILD := $(BUILD)/c
C_NAMES := $(sort $(basename $(notdir $(wildcard tests/c/*.c))))
C_ALL   := $(foreach p,$(C_NAMES),$(p)-O0 $(p)-O2)
C ?= $(C_ALL)
CFLAGS  := -ffreestanding -Wall -Wextra

# ---- unit testbenches (sim/tb_<module>.v test rtl/<module>.v on its own) ----
# They print "PASS: ..." / "FAIL: ..." lines; a testbench passes when it
# printed at least one PASS and no FAIL. tb_cpu runs the small hand-made
# program in software/program.hex on the whole CPU.
UNIT_BUILD := $(BUILD)/unit
UNIT_MODS  := alu control_unit data_mem imm_generator instr_mem pc register_file
UNIT       := $(addprefix tb_,$(UNIT_MODS) cpu)

.PHONY: test riscv-tests c-tests unit rt-missing check wave dump clean
.PRECIOUS: $(BUILD)/%.elf $(BUILD)/%.hex $(RT_BUILD)/%.elf $(C_BUILD)/%-O0.elf $(C_BUILD)/%-O2.elf

# Print a PASS/FAIL table from the RESULT lines of the .log files.
#   $(1) = table title, $(2) = folder with the logs, $(3) = tests,
#   $(4) = tests that are expected to fail (not supported)
define table
@echo ""
@printf "%-21s %s\n" "$(1)" "Result"
@echo "--------------------- --------------------------------------------"
@pass=0; fails=0; xfails=0; for t in $(3); do \
    r=$$(grep '^RESULT:' $(2)/$$t.log | sed 's/^RESULT: //'); \
    r=$${r:-NO RESULT (simulation crashed?)}; \
    case " $(4) " in *" $$t "*) xf=1;; *) xf=0;; esac; \
    case "$$r" in \
      PASS*) pass=$$((pass+1));; \
      *) if [ $$xf = 1 ]; then xfails=$$((xfails+1)); r="expected: not supported ($$r)"; \
         else fails=$$((fails+1)); fi;; \
    esac; \
    printf "%-21s %s\n" "$$t" "$$r"; \
done; \
echo ""; \
printf "%d passed, %d failed" $$pass $$fails; \
if [ $$xfails -gt 0 ]; then printf ", %d expected failures (not supported)" $$xfails; fi; \
echo " - $(words $(3)) tests"; \
test $$fails -eq 0
endef

test: $(foreach t,$(T),$(BUILD)/$(t).log)
	$(call table,Test,$(BUILD),$(T),)

riscv-tests: $(if $(RT_ALL),,rt-missing) $(foreach t,$(RT),$(RT_BUILD)/$(t).log)
	$(call table,riscv-tests (rv32ui),$(RT_BUILD),$(RT),$(RT_XFAIL))

c-tests: $(foreach t,$(C),$(C_BUILD)/$(t).log)
	$(call table,C program,$(C_BUILD),$(C),)

unit: $(foreach t,$(UNIT),$(UNIT_BUILD)/$(t).log)
	$(call table,Unit testbench,$(UNIT_BUILD),$(UNIT),)

rt-missing:
	$(error riscv-tests not found. Run: git submodule update --init third_party/riscv-tests)

check: test riscv-tests c-tests unit

# 1. Compile the Verilog once (rebuilt only when a .v file changes)
$(SIM): $(RTL) $(TB) | $(BUILD)
	iverilog -o $@ $(TB) $(RTL)

# 2. Assemble + link a test program
$(BUILD)/%.elf: tests/asm/%.S tests/test.h tests/link.ld | $(BUILD)
	$(CC) $(ARCH) $(LDFLAGS) -Itests -o $@ $<

# 2b. Assemble + link one official riscv-test with our environment header
$(RT_BUILD)/%.elf: $(RT_DIR)/rv32ui/%.S tests/riscv-tests-env/riscv_test.h tests/link.ld | $(RT_BUILD)
	$(CC) $(RT_ARCH) $(LDFLAGS) $(RT_INC) -o $@ $<

# 2c. Compile + link one C program (crt0.S first, so it starts at address 0)
$(C_BUILD)/%-O0.elf: tests/c/%.c tests/c/crt0.S tests/link.ld | $(C_BUILD)
	$(CC) $(ARCH) -O0 $(CFLAGS) $(LDFLAGS) -o $@ tests/c/crt0.S $< -lgcc

$(C_BUILD)/%-O2.elf: tests/c/%.c tests/c/crt0.S tests/link.ld | $(C_BUILD)
	$(CC) $(ARCH) -O2 $(CFLAGS) $(LDFLAGS) -o $@ tests/c/crt0.S $< -lgcc

# 3. Turn it into a hex file ($readmemh format: one 32-bit word per line)
#    od -t x4 reads 4 bytes at a time as one little-endian word, which matches
#    how RISC-V stores words in memory.
$(BUILD)/%.hex: $(BUILD)/%.elf
	$(OBJCOPY) -O binary $< $(BUILD)/$*.bin
	od -An -v -t x4 -w4 $(BUILD)/$*.bin | tr -d ' ' > $@
	$(OBJDUMP) -d $< > $(BUILD)/$*.dump

# 4. Run the simulation and keep its output.
#    A test that is meant to stop at EBREAK or at an illegal instruction says so
#    with a line "# EXPECT: EBREAK" (or ILLEGAL); that is passed as +expect=...
expect = $(addprefix +expect=,$(shell sed -n 's/^# *EXPECT: *\([A-Z]*\).*/\1/p' tests/asm/$(1).S))

$(BUILD)/%.log: $(BUILD)/%.hex $(SIM) tests/asm/%.S
	@vvp -n $(SIM) +hex=$< $(call expect,$*) > $@ 2>&1

# 4b. Run one official riscv-test (they end with ECALL: exit code 0 = PASS,
#     otherwise the exit code is the number of the failing test case)
$(RT_BUILD)/%.log: $(RT_BUILD)/%.hex $(SIM)
	@vvp -n $(SIM) +hex=$< +timeout=100000 > $@ 2>&1

# 4c. Run one C program (main's return value is the exit code: 0 = PASS)
$(C_BUILD)/%.log: $(C_BUILD)/%.hex $(SIM)
	@vvp -n $(SIM) +hex=$< +timeout=2000000 > $@ 2>&1

# 5. Unit testbenches: compile, run (inside build/unit, where their .vcd files
#    go), then add a RESULT line from the PASS/FAIL lines they printed.
define unit_result
cd $(UNIT_BUILD) && vvp -n $(1).vvp > $(1).log 2>&1; \
p=$$(grep -c '^PASS' $(1).log); f=$$(grep -c '^FAIL' $(1).log); \
if [ $$f -eq 0 ] && [ $$p -gt 0 ]; then echo "RESULT: PASS ($$p checks)" >> $(1).log; \
else echo "RESULT: FAIL ($$f of $$((p+f)) checks failed)" >> $(1).log; fi
endef

$(UNIT_BUILD)/tb_%.log: sim/tb_%.v rtl/%.v | $(UNIT_BUILD)
	@iverilog -o $(UNIT_BUILD)/tb_$*.vvp $^
	@$(call unit_result,tb_$*)

$(UNIT_BUILD)/tb_cpu.log: sim/tb_cpu.v $(RTL) software/program.hex | $(UNIT_BUILD)
	@mkdir -p $(UNIT_BUILD)/software && cp software/program.hex $(UNIT_BUILD)/software/
	@iverilog -o $(UNIT_BUILD)/tb_cpu.vvp sim/tb_cpu.v $(RTL)
	@$(call unit_result,tb_cpu)

wave: $(SIM) $(BUILD)/$(T).hex
	$(if $(filter 1,$(words $(T))),,$(error wave needs exactly one test, e.g. make wave T=shift))
	vvp -n $(SIM) +hex=$(BUILD)/$(T).hex $(call expect,$(T)) +vcd=$(BUILD)/$(T).vcd
	gtkwave $(BUILD)/$(T).vcd &

dump: $(BUILD)/$(T).hex
	@cat $(BUILD)/$(T).dump

$(BUILD) $(RT_BUILD) $(C_BUILD) $(UNIT_BUILD):
	mkdir -p $@

clean:
	rm -rf $(BUILD)
