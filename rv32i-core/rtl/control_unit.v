module control_unit (
    input  wire [6:0] opcode,
    input  wire [2:0] funct3,
    input  wire       funct7_b5, // Bit 30 of the instruction (used to tell ADD from SUB)

    // Main Control Signals
    output reg        RegWrite,  // 1 = Write to Register File
    output reg [2:0]  ImmSrc,    // Tells Imm_Generator which format to use
    output reg        ALUSrc,    // 0 = ALU reads rs2, 1 = ALU reads Immediate
    output reg        MemWrite,  // 1 = Write to Data Memory
    output reg [1:0]  ResultSrc, // 00 = ALU Result, 01 = Data Memory, 10 = PC+4
    output reg        Branch,    // 1 = Conditional Branch instruction
    output reg        Jump,      // 1 = Unconditional Jump instruction
    output reg        JumpReg,   // 1 = JALR: jump target comes from the ALU (rs1 + imm), not PC + imm
    output reg [1:0]  ALUSrcA,   // ALU input A: 00 = rs1, 01 = PC (AUIPC), 10 = zero (LUI)
    output reg        Halt,      // 1 = ECALL or EBREAK: stop the CPU here
    output reg        Illegal,   // 1 = not an instruction this CPU knows: stop the CPU here

    // ALU Control Signal
    output reg [3:0]  ALUControl // 4-bit code telling the ALU what math to do
);

    reg [1:0] ALUOp; // Internal wire connecting Main Decoder to ALU Decoder

    // --- MAIN DECODER ---
    // Looks at the 7-bit opcode and flips the main hardware switches.
    always @(*) begin
        // Default values to prevent Verilog from creating unwanted memory (latches)
        RegWrite  = 0;
        ImmSrc    = 3'b000;
        ALUSrc    = 0;
        MemWrite  = 0;
        ResultSrc = 2'b00;
        Branch    = 0;
        Jump      = 0;
        JumpReg   = 0;
        ALUSrcA   = 2'b00;
        ALUOp     = 2'b00;
        Halt      = 0;
        Illegal   = 0;

        case (opcode)
            7'b0110011: begin // R-Type (Math with two registers)
                RegWrite = 1;
                ALUSrc   = 0;
                ALUOp    = 2'b10;
            end
            
            7'b0010011: begin // I-Type (Math with one register and one immediate)
                RegWrite = 1;
                ImmSrc   = 3'b000; // Extract I-Type immediate
                ALUSrc   = 1;      // Send Immediate into ALU
                ALUOp    = 2'b10;
            end
            
            7'b0000011: begin // Loads: LB, LH, LW, LBU, LHU (size from funct3, see load_store_unit)
                RegWrite  = 1;
                ImmSrc    = 3'b000; // Extract I-Type immediate (offset)
                ALUSrc    = 1;      // Send Immediate into ALU
                ResultSrc = 2'b01;  // Take data from RAM, not ALU!
                ALUOp     = 2'b00;  // Force ALU to ADD
                // valid funct3: 000 LB, 001 LH, 010 LW, 100 LBU, 101 LHU
                if (funct3 == 3'b011 || funct3 == 3'b110 || funct3 == 3'b111)
                    Illegal = 1;
            end
            
            7'b0100011: begin // Stores: SB, SH, SW (size from funct3, see load_store_unit)
                ImmSrc   = 3'b001; // Extract S-Type immediate
                ALUSrc   = 1;      // Send Immediate into ALU
                MemWrite = 1;      // Turn on RAM Write Enable
                ALUOp    = 2'b00;  // Force ALU to ADD
                // valid funct3: 000 SB, 001 SH, 010 SW
                if (funct3[2] || funct3 == 3'b011)
                    Illegal = 1;
            end
            
            7'b1100011: begin // Branches: BEQ, BNE, BLT, BGE, BLTU, BGEU
                ImmSrc = 3'b010; // Extract B-Type immediate
                Branch = 1;      // Alert the PC logic; branch_comp decides taken/not taken
                ALUOp  = 2'b01;  // ALU subtracts (result unused; kept so tb_control_unit still holds)
                // funct3 010 and 011 are not branches
                if (funct3 == 3'b010 || funct3 == 3'b011)
                    Illegal = 1;
            end
            
            7'b1101111: begin // JAL (Jump and Link)
                RegWrite  = 1;
                ImmSrc    = 3'b011; // Extract J-Type immediate
                Jump      = 1;      // Alert the PC logic
                ResultSrc = 2'b10;  // Save (PC + 4) into the return register!
            end

            7'b1100111: begin // JALR (Jump and Link Register): used for function return
                RegWrite  = 1;
                ImmSrc    = 3'b000; // I-Type immediate (offset)
                ALUSrc    = 1;      // ALU computes rs1 + offset = jump target
                ALUOp     = 2'b00;  // ADD
                Jump      = 1;      // always jumps
                JumpReg   = 1;      // ...to the ALU's answer, not to PC + imm
                ResultSrc = 2'b10;  // rd = PC + 4 (the return address)
                if (funct3 != 3'b000)
                    Illegal = 1;
            end

            7'b0110111: begin // LUI (Load Upper Immediate): rd = imm << 12
                RegWrite = 1;
                ImmSrc   = 3'b100;  // U-Type immediate (already shifted by 12)
                ALUSrcA  = 2'b10;   // ALU input A = 0
                ALUSrc   = 1;       // ALU input B = immediate
                ALUOp    = 2'b00;   // 0 + imm
            end

            7'b0010111: begin // AUIPC (Add Upper Immediate to PC): rd = PC + (imm << 12)
                RegWrite = 1;
                ImmSrc   = 3'b100;  // U-Type immediate
                ALUSrcA  = 2'b01;   // ALU input A = PC
                ALUSrc   = 1;       // ALU input B = immediate
                ALUOp    = 2'b00;   // PC + imm
            end

            7'b0001111: begin // FENCE: orders memory accesses between cores/devices.
                // This CPU has one core and finishes every access before the next
                // instruction, so there is nothing to wait for: FENCE does nothing.
                // funct3 001 is FENCE.I (an extension, Zifencei): not supported.
                if (funct3 != 3'b000)
                    Illegal = 1;
            end

            7'b1110011: begin // SYSTEM: ECALL (Environment Call), EBREAK (Environment Break)
                // A full CPU would jump to the operating system / debugger here
                // (a "trap"). This CPU has neither yet, so it simply stops.
                // funct3 != 000 are the CSR instructions: not supported yet.
                if (funct3 == 3'b000)
                    Halt = 1;
                else
                    Illegal = 1;
            end

            default: Illegal = 1; // unknown opcode (this includes an all-zero word)
        endcase

        // An illegal instruction must not change anything.
        if (Illegal) begin
            RegWrite = 0;
            MemWrite = 0;
            Branch   = 0;
            Jump     = 0;
            JumpReg  = 0;
        end
    end

    // --- ALU DECODER ---
    // Looks at ALUOp and funct3 to generate the final 4-bit ALU instruction.
    always @(*) begin
        case (ALUOp)
            2'b00: ALUControl = 4'b0000; // Load/Store always use ADD for address calculation
            2'b01: ALUControl = 4'b0001; // Branches always use SUB for comparison
            
            2'b10: begin // R-Type or I-Type Math
                case (funct3)
                    3'b000: begin
                        // ADD and SUB share the same funct3! 
                        // We check bit 30 (funct7_b5) AND the opcode to tell them apart.
                        if (opcode == 7'b0110011 && funct7_b5)
                            ALUControl = 4'b0001; // SUB
                        else
                            ALUControl = 4'b0000; // ADD (or ADDI)
                    end
                    3'b001: ALUControl = 4'b0110; // SLL / SLLI
                    3'b010: ALUControl = 4'b0101; // SLT / SLTI
                    3'b011: ALUControl = 4'b1001; // SLTU / SLTIU
                    3'b100: ALUControl = 4'b0100; // XOR
                    3'b101: begin
                        // SRL and SRA share funct3 101; bit 30 tells them apart.
                        // This works for the immediate forms too (SRLI/SRAI),
                        // because RISC-V puts the same bit 30 in their immediate field.
                        if (funct7_b5)
                            ALUControl = 4'b1000; // SRA / SRAI
                        else
                            ALUControl = 4'b0111; // SRL / SRLI
                    end
                    3'b110: ALUControl = 4'b0011; // OR
                    3'b111: ALUControl = 4'b0010; // AND
                    default: ALUControl = 4'b0000;
                endcase
            end
            default: ALUControl = 4'b0000;
        endcase
    end

endmodule
