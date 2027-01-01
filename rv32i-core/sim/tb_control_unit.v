`timescale 1ns/1ps

module tb_control_unit;

    reg [6:0] opcode;
    reg [2:0] funct3;
    reg       funct7_b5;

    wire       RegWrite;
    wire [2:0] ImmSrc;
    wire       ALUSrc;
    wire       MemWrite;
    wire [1:0] ResultSrc;
    wire       Branch;
    wire       Jump;
    wire       JumpReg;
    wire [1:0] ALUSrcA;
    wire       Halt;
    wire       Illegal;
    wire [3:0] ALUControl;

    // Instantiate Control Unit
    control_unit uut (
        .opcode(opcode),
        .funct3(funct3),
        .funct7_b5(funct7_b5),
        .RegWrite(RegWrite),
        .ImmSrc(ImmSrc),
        .ALUSrc(ALUSrc),
        .MemWrite(MemWrite),
        .ResultSrc(ResultSrc),
        .Branch(Branch),
        .Jump(Jump),
        .JumpReg(JumpReg),
        .ALUSrcA(ALUSrcA),
        .Halt(Halt),
        .Illegal(Illegal),
        .ALUControl(ALUControl)
    );

    initial begin
        $dumpfile("wave_cu.vcd");
        $dumpvars(0, tb_control_unit);

        // 1. Test ADD (R-Type)
        opcode = 7'b0110011; funct3 = 3'b000; funct7_b5 = 0;
        #10;
        if (RegWrite == 1 && ALUSrc == 0 && ALUControl == 4'b0000)
            $display("PASS: ADD correctly decoded");
        else $display("FAIL: ADD");

        // 2. Test SUB (R-Type)
        opcode = 7'b0110011; funct3 = 3'b000; funct7_b5 = 1;
        #10;
        if (RegWrite == 1 && ALUControl == 4'b0001)
            $display("PASS: SUB correctly decoded");
        else $display("FAIL: SUB");

        // 3. Test LW (Load Word)
        opcode = 7'b0000011; funct3 = 3'b010; funct7_b5 = 0;
        #10;
        if (RegWrite == 1 && MemWrite == 0 && ALUSrc == 1 && ResultSrc == 2'b01)
            $display("PASS: LW perfectly configured datapath routing");
        else $display("FAIL: LW");

        // 4. Test BEQ (Branch): no register or memory write, B-type immediate.
        //    (Whether the branch is taken is decided by branch_comp, not here.)
        opcode = 7'b1100011; funct3 = 3'b000; funct7_b5 = 0;
        #10;
        if (Branch == 1 && RegWrite == 0 && MemWrite == 0 && ImmSrc == 3'b010)
            $display("PASS: BEQ correctly decoded");
        else $display("FAIL: BEQ");

        // 5. Test JALR: jump to rs1 + imm, save PC + 4
        opcode = 7'b1100111; funct3 = 3'b000; funct7_b5 = 0;
        #10;
        if (Jump == 1 && JumpReg == 1 && RegWrite == 1 && ResultSrc == 2'b10)
            $display("PASS: JALR correctly decoded");
        else $display("FAIL: JALR");

        // 6. Test LUI: ALU input A = 0, so the result is just the immediate
        opcode = 7'b0110111; funct3 = 3'b000; funct7_b5 = 0;
        #10;
        if (RegWrite == 1 && ALUSrcA == 2'b10 && ImmSrc == 3'b100)
            $display("PASS: LUI correctly decoded");
        else $display("FAIL: LUI");

        // 7. Test ECALL: stop the CPU, change nothing
        opcode = 7'b1110011; funct3 = 3'b000; funct7_b5 = 0;
        #10;
        if (Halt == 1 && Illegal == 0 && RegWrite == 0 && MemWrite == 0)
            $display("PASS: ECALL stops the CPU");
        else $display("FAIL: ECALL");

        // 8. Test an unknown opcode (all zeros): illegal, changes nothing
        opcode = 7'b0000000; funct3 = 3'b000; funct7_b5 = 0;
        #10;
        if (Illegal == 1 && RegWrite == 0 && MemWrite == 0 && Jump == 0)
            $display("PASS: unknown opcode flagged as illegal");
        else $display("FAIL: unknown opcode");

        $display("All Control Unit tests completed!");
        $finish;
    end

endmodule
