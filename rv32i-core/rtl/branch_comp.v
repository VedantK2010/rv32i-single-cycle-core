// branch_comp.v - decides whether a conditional branch is taken.
//
// It compares the two source registers (rs1 and rs2) directly and uses
// funct3 (instruction bits [14:12]) to pick which question to answer:
//
//   funct3  instruction  taken when ...
//   000     BEQ          rs1 == rs2
//   001     BNE          rs1 != rs2
//   100     BLT          rs1 <  rs2   (signed:   0xFFFFFFFF means -1)
//   101     BGE          rs1 >= rs2   (signed)
//   110     BLTU         rs1 <  rs2   (unsigned: 0xFFFFFFFF means 4294967295)
//   111     BGEU         rs1 >= rs2   (unsigned)
//   010/011 (not used by RISC-V) -> never taken
//
// Each "greater or equal" is simply the opposite of the matching "less than".

module branch_comp (
    input  wire [31:0] a,       // value of rs1
    input  wire [31:0] b,       // value of rs2
    input  wire [2:0]  funct3,  // which kind of branch
    output reg         taken    // 1 = jump to the branch target
);

    wire equal     = (a == b);
    wire less_s    = ($signed(a) < $signed(b));   // signed compare
    wire less_u    = (a < b);                     // unsigned compare

    always @(*) begin
        case (funct3)
            3'b000:  taken =  equal;    // BEQ
            3'b001:  taken = ~equal;    // BNE
            3'b100:  taken =  less_s;   // BLT
            3'b101:  taken = ~less_s;   // BGE
            3'b110:  taken =  less_u;   // BLTU
            3'b111:  taken = ~less_u;   // BGEU
            default: taken = 1'b0;
        endcase
    end

endmodule
