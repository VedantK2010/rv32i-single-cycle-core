module instr_mem #(
    parameter ADDR_BITS = 14            // memory size = 2^ADDR_BITS bytes (14 -> 16 KB)
) (
    input  wire [31:0] addr,
    output wire [31:0] instruction
);

    // 2^(ADDR_BITS-2) words, each 32 bits wide (default 4096 words = 16 KB).
    localparam WORDS = 1 << (ADDR_BITS - 2);
    reg [31:0] mem [0:WORDS-1];

    integer i;
    initial begin
        // Initialize everything to 0 by default
        for (i = 0; i < WORDS; i = i + 1) begin
            mem[i] = 32'h00000000;
        end
    end

    // --- The Byte-Addressable Trick ---
    // RISC-V addresses go up by 4 (0, 4, 8, 12, 16...).
    // But our Verilog array goes up by 1 (index 0, 1, 2, 3, 4...).
    // By ignoring the bottom 2 bits of the address (addr[1:0]), we are effectively 
    // dividing the address by 4. (e.g., Address 12 is binary 1100. Drop the 00, 
    // and you get binary 11, which is index 3!).
    // We use bits [ADDR_BITS-1:2] so the index never goes out of bounds
    // (addresses past the end wrap around to the start).

    assign instruction = mem[addr[ADDR_BITS-1:2]];

endmodule
