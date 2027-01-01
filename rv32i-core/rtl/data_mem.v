module data_mem #(
    parameter ADDR_BITS = 14            // memory size = 2^ADDR_BITS bytes (14 -> 16 KB)
) (
    input  wire        clk,
    input  wire        we,       // Write Enable: 1 = Write, 0 = Read
    input  wire [3:0]  be,       // Byte Enables: which of the 4 bytes a write may change
    input  wire [31:0] addr,     // Memory address (byte-addressed)
    input  wire [31:0] wdata,    // Data to store (for 'sw' instruction)
    output wire [31:0] rdata     // Data loaded (for 'lw' instruction)
);

    // 2^(ADDR_BITS-2) words of RAM (default 4096 words = 16 KB)
    localparam WORDS = 1 << (ADDR_BITS - 2);
    reg [31:0] mem [0:WORDS-1];
    wire [ADDR_BITS-3:0] index = addr[ADDR_BITS-1:2]; // byte address -> word number

    integer i;
    initial begin
        // Initialize RAM to 0
        for (i = 0; i < WORDS; i = i + 1) begin
            mem[i] = 32'd0;
        end
    end

    // --- WRITE LOGIC (Synchronous) ---
    // Stores modify memory on the clock edge. Just like the Instruction Memory,
    // we drop addr[1:0] to convert the byte address to a word index.
    // Each byte is written only if its byte enable is on, so SB and SH change
    // just their own bytes (SW turns all 4 on).
    always @(posedge clk) begin
        if (we) begin
            if (be[0]) mem[index][ 7: 0] <= wdata[ 7: 0];
            if (be[1]) mem[index][15: 8] <= wdata[15: 8];
            if (be[2]) mem[index][23:16] <= wdata[23:16];
            if (be[3]) mem[index][31:24] <= wdata[31:24];
        end
    end

    // --- READ LOGIC (Combinational) ---
    // Loads read the whole word instantly so the Register File can save it
    // on the very same clock cycle. The load_store_unit picks out the bytes.
    assign rdata = mem[index];

endmodule
