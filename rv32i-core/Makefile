# Makefile for the RV32I single-cycle core
#
#   make test           build and run every test in tests/asm/, print a PASS/FAIL table
#   make test T=shift   run only tests/asm/shift.S (T can also be a list: T="shift jump")
#   make wave T=shift   run one test and open its waveform in GTKWave
#   make dump T=shift   print the disassembly (the instructions) of one test
#   make clean          delete the build/ folder
#
# A test that should end by stopping at EBREAK or at an illegal instruction
# says so with a line "# EXPECT: EBREAK" or "# EXPECT: ILLEGAL" in its .S file.
#
# Flow for one test:  tests/asm/X.S --gcc--> X.elf --objcopy--> X.bin --od--> X.hex
#                     then: vvp sim.vvp +hex=X.hex  --> X.log (last line: "RESULT: ...")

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

ALL_TESTS := $(sort $(basename $(notdir $(wildcard tests/asm/*.S))))
T ?= $(ALL_TESTS)

.PHONY: test wave dump clean
.PRECIOUS: $(BUILD)/%.elf $(BUILD)/%.hex

test: $(foreach t,$(T),$(BUILD)/$(t).log)
	@echo ""
	@echo "Test           Result"
	@echo "-------------- --------------------------------------------"
	@fails=0; for t in $(T); do \
	    r=$$(grep '^RESULT:' $(BUILD)/$$t.log | sed 's/^RESULT: //'); \
	    printf "%-14s %s\n" "$$t" "$${r:-NO RESULT (simulation crashed?)}"; \
	    case "$$r" in PASS*) ;; *) fails=$$((fails+1));; esac; \
	done; \
	echo ""; echo "$$fails of $(words $(T)) tests failed"; \
	test $$fails -eq 0

# 1. Compile the Verilog once (rebuilt only when a .v file changes)
$(SIM): $(RTL) $(TB) | $(BUILD)
	iverilog -o $@ $(TB) $(RTL)

# 2. Assemble + link a test program
$(BUILD)/%.elf: tests/asm/%.S tests/test.h tests/link.ld | $(BUILD)
	$(CC) $(ARCH) $(LDFLAGS) -Itests -o $@ $<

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

wave: $(SIM) $(BUILD)/$(T).hex
	$(if $(filter 1,$(words $(T))),,$(error wave needs exactly one test, e.g. make wave T=shift))
	vvp -n $(SIM) +hex=$(BUILD)/$(T).hex $(call expect,$(T)) +vcd=$(BUILD)/$(T).vcd
	gtkwave $(BUILD)/$(T).vcd &

dump: $(BUILD)/$(T).hex
	@cat $(BUILD)/$(T).dump

$(BUILD):
	mkdir -p $@

clean:
	rm -rf $(BUILD)
