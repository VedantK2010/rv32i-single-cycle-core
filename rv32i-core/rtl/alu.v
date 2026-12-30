module alu (
    input  wire [31:0] a,
    input  wire [31:0] b,
    input  wire [3:0]  alu_ctrl,
    
    output reg  [31:0] result,
    output wire        zero
);

    // The Zero flag is 1 if the result is exactly 0.
    // This is the magic behind RISC-V branches (like BEQ).
    assign zero = (result == 32'd0);

    always @(*) begin
        case (alu_ctrl)
            4'b0000: result = a + b;                     // ADD
            4'b0001: result = a - b;                     // SUB
            4'b0010: result = a & b;                     // AND
            4'b0011: result = a | b;                     // OR
            4'b0100: result = a ^ b;                     // XOR
            
            // SLT (Set Less Than) - Signed comparison. 
            // If a < b, result is 1. Otherwise, result is 0.
            4'b0101: result = ($signed(a) < $signed(b)) ? 32'd1 : 32'd0; 
            
            // Shifts (Shifts a by the bottom 5 bits of b)
            4'b0110: result = a << b[4:0];               // SLL (Shift Left Logical)
            4'b0111: result = a >> b[4:0];               // SRL (Shift Right Logical): fills with 0s

            // SRA (Shift Right Arithmetic): fills with copies of the sign bit,
            // so negative numbers stay negative (-16 >> 1 = -8).
            // ">>>" only copies the sign bit when its left side is signed,
            // so $signed(a) is required here.
            4'b1000: result = $signed(a) >>> b[4:0];

            // SLTU (Set Less Than Unsigned): same as SLT, but the bits are read
            // as a plain positive number, so 0xFFFFFFFF is the largest value, not -1.
            4'b1001: result = (a < b) ? 32'd1 : 32'd0;

            default: result = 32'd0;                     // Default fallback
        endcase
    end

endmodule
