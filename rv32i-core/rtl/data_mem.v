module data_mem (
    input  wire        clk,
    input  wire        we,       // Write Enable: 1 = Write, 0 = Read
    input  wire [3:0]  be,       // Byte Enables: which of the 4 bytes a write may change
    input  wire [31:0] addr,     // Memory address (byte-addressed)
    input  wire [31:0] wdata,    // Data to store (for 'sw' instruction)
    output wire [31:0] rdata     // Data loaded (for 'lw' instruction)
);

    // 256 words of memory (1 Kilobyte of RAM)
    reg [31:0] mem [0:255];

    integer i;
    initial begin
        // Initialize RAM to 0
        for (i = 0; i < 256; i = i + 1) begin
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
            if (be[0]) mem[addr[9:2]][ 7: 0] <= wdata[ 7: 0];
            if (be[1]) mem[addr[9:2]][15: 8] <= wdata[15: 8];
            if (be[2]) mem[addr[9:2]][23:16] <= wdata[23:16];
            if (be[3]) mem[addr[9:2]][31:24] <= wdata[31:24];
        end
    end

    // --- READ LOGIC (Combinational) ---
    // Loads read the whole word instantly so the Register File can save it
    // on the very same clock cycle. The load_store_unit picks out the bytes.
    assign rdata = mem[addr[9:2]];

endmodule
