module cpu (
    input  wire clk,
    input  wire rst,
    output wire halt,      // 1 = stopped at an ECALL or EBREAK
    output wire illegal    // 1 = stopped at an instruction it does not know
);

    // ==========================================
    // 1. INTERNAL WIRES
    // ==========================================
    
    // PC & Instruction
    wire [31:0] PC, PCPlus4, PCTarget;
    wire [31:0] Instr;
    
    // Control Signals
    wire       RegWrite, ALUSrc, MemWrite, Branch, Jump, Zero, PCSrc;
    wire       BranchTaken; // from branch_comp: 1 = branch condition is true
    wire       JumpReg;     // 1 = JALR (jump target = rs1 + imm, from the ALU)
    wire [1:0] ALUSrcA;     // ALU input A select: 00 = rs1, 01 = PC, 10 = zero
    wire       Stop;        // halt or illegal: keep the PC where it is
    wire [1:0] ResultSrc;
    wire [2:0] ImmSrc;
    wire [3:0] ALUControl;
    
    // Memory size: 2^MEM_ADDR_BITS bytes each for instruction and data memory
    // (14 -> 16 KB, addresses 0x0000 - 0x3FFF).
    localparam MEM_ADDR_BITS = 14;

    // Data Wires
    wire [31:0] ImmExt;
    wire [31:0] RD1, RD2;
    wire [31:0] SrcA, SrcB;
    wire [31:0] NextTarget;
    wire [31:0] ALUResult;
    wire [31:0] MemRData;   // whole word read from data memory
    wire [31:0] MemWData;   // store value moved into the right byte lane(s)
    wire [3:0]  ByteEn;     // which bytes a store may change
    wire [31:0] ReadData;   // load result: the byte/half/word, sign- or zero-extended
    wire [31:0] Result;

    // ==========================================
    // 2. FETCH STAGE
    // ==========================================
    
    // PC Logic Adders
    assign PCPlus4 = PC + 32'd4;
    assign PCTarget = PC + ImmExt; // Branch/JAL target address

    // Where to go when we jump:
    //   branches and JAL -> PC + imm
    //   JALR             -> rs1 + imm (computed by the ALU), with bit 0 forced to 0
    //                       (the RISC-V spec says JALR always clears the lowest bit)
    //   ECALL / EBREAK / illegal -> the same PC: "jump to yourself", so the CPU
    //                       sits on that instruction forever (it has stopped)
    assign Stop       = halt | illegal;
    assign NextTarget = Stop    ? PC :
                        JumpReg ? {ALUResult[31:1], 1'b0} : PCTarget;

    // PCSrc determines if we step forward by 4, or jump!
    // Jump: always. Branch: only if the branch comparator says the condition is true.
    assign PCSrc = Stop | Jump | (Branch & BranchTaken);
    
    pc pc_inst (
        .clk(clk),
        .rst(rst),
        .pc_src(PCSrc),
        .target_addr(NextTarget),
        .pc_out(PC)
    );

    instr_mem #(.ADDR_BITS(MEM_ADDR_BITS)) imem (
        .addr(PC),
        .instruction(Instr)
    );

    // ==========================================
    // 3. DECODE & CONTROL STAGE
    // ==========================================
    
    control_unit cu (
        .opcode(Instr[6:0]),
        .funct3(Instr[14:12]),
        .funct7_b5(Instr[30]),
        .RegWrite(RegWrite),
        .ImmSrc(ImmSrc),
        .ALUSrc(ALUSrc),
        .MemWrite(MemWrite),
        .ResultSrc(ResultSrc),
        .Branch(Branch),
        .Jump(Jump),
        .JumpReg(JumpReg),
        .ALUSrcA(ALUSrcA),
        .Halt(halt),
        .Illegal(illegal),
        .ALUControl(ALUControl)
    );

    register_file rf (
        .clk(clk),
        .rst(rst),
        .we(RegWrite),
        .waddr(Instr[11:7]),   // rd
        .wdata(Result),        // Data writing back to register
        .raddr1(Instr[19:15]), // rs1
        .raddr2(Instr[24:20]), // rs2
        .rdata1(RD1),
        .rdata2(RD2)
    );

    imm_generator imm_gen (
        .instruction(Instr),
        .imm_src(ImmSrc),
        .imm_ext(ImmExt)
    );

    // ==========================================
    // 4. EXECUTE STAGE
    // ==========================================
    
    // ALUSrcA Multiplexer (MUX): what goes into ALU input A?
    //   00 = rs1 (normal), 01 = PC (AUIPC: PC + imm), 10 = zero (LUI: 0 + imm)
    assign SrcA = (ALUSrcA == 2'b01) ? PC    :
                  (ALUSrcA == 2'b10) ? 32'd0 :
                                       RD1;

    // ALUSrc Multiplexer (MUX): 0 = Read from Register, 1 = Read Immediate
    assign SrcB = ALUSrc ? ImmExt : RD2;

    alu alu_inst (
        .a(SrcA),
        .b(SrcB),
        .alu_ctrl(ALUControl),
        .result(ALUResult),
        .zero(Zero)          // no longer used for branches (see branch_comp)
    );

    // Branch comparator: compares rs1 and rs2 directly. funct3 picks
    // BEQ / BNE / BLT / BGE / BLTU / BGEU.
    branch_comp bcmp (
        .a(RD1),
        .b(RD2),
        .funct3(Instr[14:12]),
        .taken(BranchTaken)
    );

    // ==========================================
    // 5. MEMORY STAGE
    // ==========================================
    
    // Load/store unit: handles byte (LB/LBU/SB) and half-word (LH/LHU/SH)
    // accesses. funct3 says the size; address bits 1:0 say which byte(s).
    load_store_unit lsu (
        .funct3(Instr[14:12]),
        .addr_lo(ALUResult[1:0]),
        .store_data(RD2),
        .mem_rdata(MemRData),
        .byte_en(ByteEn),
        .mem_wdata(MemWData),
        .load_data(ReadData)
    );

    // Only addresses inside the RAM may change it. Stores to other addresses
    // (e.g. 0xFFFFFFF8 / 0xFFFFFFFC, which the testbench uses as a console and a
    // result mailbox) must not wrap around and overwrite the top of RAM,
    // where the stack lives. Later, devices such as LEDs or a UART can be
    // placed at such addresses ("memory-mapped I/O").
    wire InRAM = (ALUResult[31:MEM_ADDR_BITS] == 0);

    data_mem #(.ADDR_BITS(MEM_ADDR_BITS)) dmem (
        .clk(clk),
        .we(MemWrite & InRAM),
        .be(ByteEn),
        .addr(ALUResult),
        .wdata(MemWData),
        .rdata(MemRData)
    );

    // ==========================================
    // 6. WRITEBACK STAGE
    // ==========================================
    
    // ResultSrc Multiplexer (MUX): What data do we save back to the register?
    // 00 = ALU Math Result
    // 01 = Data Memory Load
    // 10 = PC+4 (For Jumps, so we can return later)
    assign Result = (ResultSrc == 2'b01) ? ReadData :
                    (ResultSrc == 2'b10) ? PCPlus4 : 
                                           ALUResult;

endmodule
