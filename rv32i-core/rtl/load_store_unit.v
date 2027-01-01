// Load/store unit: lets the CPU read or write 1, 2 or 4 bytes, not only whole words.
//
// Memory is a list of 32-bit words. One word holds 4 bytes, little-endian:
//   address ...0 = bits  7:0   (lane 0)
//   address ...1 = bits 15:8   (lane 1)
//   address ...2 = bits 23:16  (lane 2)
//   address ...3 = bits 31:24  (lane 3)
// The lowest 2 address bits (addr_lo) say which lane we want.
// funct3 (instruction bits 14:12) says how many bytes and signed or unsigned:
//   000 = byte (LB/SB)   001 = half (LH/SH)   010 = word (LW/SW)
//   100 = byte unsigned (LBU)   101 = half unsigned (LHU)
//
// STORES: move the value into the right lane(s) and turn on only those
//         lanes' byte enables, so the other bytes in memory are left alone.
// LOADS:  memory gives the whole word; pick out the lane(s) we asked for and
//         fill the upper bits: copies of the top bit (signed) or zeros (unsigned).
//
// Misaligned accesses (a half at an odd address, a word not at a multiple of 4)
// are not supported: the low address bits that do not fit are ignored.

module load_store_unit (
    input  wire [2:0]  funct3,
    input  wire [1:0]  addr_lo,     // address bits 1:0
    input  wire [31:0] store_data,  // rs2, the value a store writes
    input  wire [31:0] mem_rdata,   // the whole word read from memory
    output reg  [3:0]  byte_en,     // which of the 4 bytes a store may change
    output reg  [31:0] mem_wdata,   // store value, moved into the right lane(s)
    output reg  [31:0] load_data    // the value a load writes into rd
);

    // ---------------- stores ----------------
    always @(*) begin
        case (funct3[1:0])
            2'b00: begin // SB: copy the byte into all 4 lanes, enable only one
                mem_wdata = {4{store_data[7:0]}};
                byte_en   = 4'b0001 << addr_lo;
            end
            2'b01: begin // SH: copy the half into both halves, enable one half
                mem_wdata = {2{store_data[15:0]}};
                byte_en   = addr_lo[1] ? 4'b1100 : 4'b0011;
            end
            default: begin // SW: the whole word
                mem_wdata = store_data;
                byte_en   = 4'b1111;
            end
        endcase
    end

    // ---------------- loads ----------------
    // Slide the word right so the byte/half we want sits at the bottom.
    wire [31:0] shifted = mem_rdata >> {addr_lo, 3'b000}; // addr_lo * 8 bits

    always @(*) begin
        case (funct3)
            3'b000:  load_data = {{24{shifted[7]}},  shifted[7:0]};  // LB  (signed)
            3'b001:  load_data = {{16{shifted[15]}}, shifted[15:0]}; // LH  (signed)
            3'b100:  load_data = {24'd0,             shifted[7:0]};  // LBU (zeros)
            3'b101:  load_data = {16'd0,             shifted[15:0]}; // LHU (zeros)
            default: load_data = mem_rdata;                          // LW
        endcase
    end

endmodule
