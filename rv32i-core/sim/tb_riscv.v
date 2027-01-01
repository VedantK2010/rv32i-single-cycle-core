`timescale 1ns/1ps

// tb_riscv.v - one testbench for every self-checking test program.
//
// Usage (the Makefile does this for you):
//   vvp sim.vvp +hex=build/branch.hex [+vcd=build/branch.vcd] [+timeout=20000]
//               [+expect=EBREAK|ILLEGAL]
//
// How it decides PASS or FAIL:
//   1. Mailbox: the test program stores a word to address 0xFFFFFFFC.
//        stored value 1     -> PASS
//        any other value    -> FAIL, value = number of the check that failed
//   2. ECALL (Environment Call): the CPU stops; the program's "exit code" is
//      in register a0 (x10), like a C program's `return 0` from main:
//        a0 = 0             -> PASS
//        anything else      -> FAIL
//   3. EBREAK (Environment Break) or an illegal instruction: the CPU stops.
//        -> FAIL, unless the test said +expect=EBREAK / +expect=ILLEGAL
//   4. None of these within `timeout` clock cycles -> FAIL (TIMEOUT).
//
// Console: a byte stored to address 0xFFFFFFF8 is printed as a character,
// so C programs can print text (see tests/c/demo.c).
//   The last line printed always starts with "RESULT:" so scripts can read it.

module tb_riscv;

    localparam [31:0] MAILBOX = 32'hFFFF_FFFC;
    localparam [31:0] CONSOLE = 32'hFFFF_FFF8;

    reg clk = 1'b0;
    reg rst = 1'b1;

    cpu uut (
        .clk(clk),
        .rst(rst)
    );

    always #5 clk = ~clk;   // 10 ns period = 100 MHz in simulation time

    reg [1023:0] hex_file;
    reg [1023:0] vcd_file;
    reg [8*8-1:0] expect;   // "" (normal), "EBREAK" or "ILLEGAL"
    reg [8*8-1:0] stop_why; // why the CPU stopped
    integer      timeout;
    integer      cycles;

    initial begin
        if (!$value$plusargs("hex=%s", hex_file)) begin
            $display("RESULT: ERROR no program given (use +hex=file.hex)");
            $finish;
        end
        if (!$value$plusargs("timeout=%d", timeout))
            timeout = 10000;
        if (!$value$plusargs("expect=%s", expect))
            expect = "";
        if ($value$plusargs("vcd=%s", vcd_file)) begin
            $dumpfile(vcd_file);
            $dumpvars(0, tb_riscv);
        end

        // The same program image goes into both memories: code is fetched
        // from instr_mem, and constants placed in .data are read from data_mem.
        $readmemh(hex_file, uut.imem.mem);
        $readmemh(hex_file, uut.dmem.mem);

        // hold reset for two clock edges, then let the CPU run
        repeat (2) @(posedge clk);
        #1 rst = 1'b0;
    end

    // Watch the store path. These signals are inside cpu.v; peeking at them
    // from the testbench is fine in simulation and needs no change to the CPU.
    always @(posedge clk) begin
        if (!rst && uut.MemWrite && uut.ALUResult == MAILBOX) begin
            if (uut.RD2 == 32'd1)
                $display("RESULT: PASS (%0d cycles)", cycles);
            else
                $display("RESULT: FAIL at check %0d (PC=0x%08h, %0d cycles)",
                         uut.RD2, uut.PC, cycles);
            $finish;
        end
    end

    // Console: print each byte stored to CONSOLE.
    always @(posedge clk) begin
        if (!rst && uut.MemWrite && uut.ALUResult == CONSOLE)
            $write("%c", uut.RD2[7:0]);
    end

    // Watch for the CPU stopping (ECALL, EBREAK or an illegal instruction).
    // When it says "stop", wait 3 more cycles and check that it really stayed
    // put (same PC, still stopped) before reporting.
    reg [31:0] stop_pc;
    integer    stop_cycle = -1;
    always @(posedge clk) begin
        if (!rst && stop_cycle < 0 && (uut.halt || uut.illegal)) begin
            if (uut.illegal)          stop_why = "ILLEGAL";
            else if (uut.Instr[20])   stop_why = "EBREAK";
            else                      stop_why = "ECALL";
            stop_pc    = uut.PC;
            stop_cycle = cycles;
        end
        else if (stop_cycle >= 0 && cycles >= stop_cycle + 3) begin
            if (uut.PC !== stop_pc || !(uut.halt || uut.illegal))
                $display("RESULT: FAIL the CPU did not stay stopped at %0s (PC=0x%08h, now 0x%08h)",
                         stop_why, stop_pc, uut.PC);
            else if (stop_why == "ECALL" && expect == "") begin
                if (uut.rf.regs[10] == 32'd0)
                    $display("RESULT: PASS (ecall, exit code 0, %0d cycles)", stop_cycle);
                else
                    $display("RESULT: FAIL ecall with exit code %0d (PC=0x%08h, %0d cycles)",
                             uut.rf.regs[10], uut.PC, stop_cycle);
            end else if (stop_why == expect)
                $display("RESULT: PASS (stopped at %0s as expected, PC=0x%08h, %0d cycles)",
                         stop_why, uut.PC, stop_cycle);
            else
                $display("RESULT: FAIL stopped at %0s instruction 0x%08h (PC=0x%08h, %0d cycles)",
                         stop_why, uut.Instr, uut.PC, stop_cycle);
            $finish;
        end
    end

    // Count cycles and stop runaway programs.
    initial cycles = 0;
    always @(posedge clk) begin
        if (!rst) begin
            cycles = cycles + 1;
            if (cycles >= timeout) begin
                $display("RESULT: FAIL TIMEOUT after %0d cycles (PC=0x%08h)",
                         cycles, uut.PC);
                $finish;
            end
        end
    end

endmodule
