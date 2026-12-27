`timescale 1ns/1ps

// tb_riscv.v - one testbench for every self-checking test program.
//
// Usage (the Makefile does this for you):
//   vvp sim.vvp +hex=build/branch.hex [+vcd=build/branch.vcd] [+timeout=20000]
//
// How it decides PASS or FAIL:
//   The test program finishes by storing a word to the mailbox address
//   0xFFFFFFFC. This testbench watches every store the CPU makes:
//     stored value 1     -> PASS
//     any other value    -> FAIL, value = number of the check that failed
//   If no mailbox store happens within `timeout` clock cycles -> FAIL (TIMEOUT).
//   The last line printed always starts with "RESULT:" so scripts can read it.

module tb_riscv;

    localparam [31:0] MAILBOX = 32'hFFFF_FFFC;

    reg clk = 1'b0;
    reg rst = 1'b1;

    cpu uut (
        .clk(clk),
        .rst(rst)
    );

    always #5 clk = ~clk;   // 10 ns period = 100 MHz in simulation time

    reg [1023:0] hex_file;
    reg [1023:0] vcd_file;
    integer      timeout;
    integer      cycles;

    initial begin
        if (!$value$plusargs("hex=%s", hex_file)) begin
            $display("RESULT: ERROR no program given (use +hex=file.hex)");
            $finish;
        end
        if (!$value$plusargs("timeout=%d", timeout))
            timeout = 10000;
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
