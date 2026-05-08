`timescale 1ns / 1ps

// ==========================================================
// ADVANCED LOW POWER 32-BIT RISC LITE PROCESSOR
// WITH HAMMING + CRC + SLEEP MODE + OPERAND ISOLATION
// ==========================================================







// ==========================================================
// ADVANCED LOW POWER 32-BIT RISC LITE PROCESSOR
// WITH HAMMING + NORMAL CRC + SLEEP MODE + OPERAND ISOLATION
// SYNTHESIS-FRIENDLY
// ==========================================================

// ==========================================================
// PROGRAM COUNTER
// ==========================================================
module pc (
    input clk,
    input reset,
    input sleep,
    output reg [31:0] pc_out
);
    always @(posedge clk or posedge reset) begin
    if (reset)
        pc_out <= 0;
    else if (sleep)
        pc_out <= 0;          // restart after sleep ?
    else
        pc_out <= pc_out + 4;
end
endmodule

// ==========================================================
// INSTRUCTION MEMORY
// ==========================================================
module instruction_memory (
    input  [31:0] addr,
    output [31:0] instruction
);
    reg [31:0] mem [0:6];

    initial begin
        mem[0] = 32'h00800000;   // ADD
        mem[1] = 32'h10800000;   // SUB
        mem[2] = 32'h40800000;   // HAM
        mem[3] = 32'h60800000;   // CRC
        mem[4] = 32'hE0000000;   // NOP
        mem[5] = 32'hE0000000;   // NOP
        mem[6] = 32'hF0000000;   // SLEEP
    end

    assign instruction = mem[(addr >> 2) % 7];
endmodule

// ==========================================================
// CONTROL UNIT
// ==========================================================
module control_unit(
    input [3:0] opcode,
    output reg [3:0] ctrl,
    output reg sleep
);
    always @(*) begin
        sleep = 0;
        case(opcode)
            4'b0000: ctrl = 4'b0000; // ADD
            4'b0001: ctrl = 4'b0001; // SUB
            4'b0100: ctrl = 4'b0100; // HAM
            4'b0110: ctrl = 4'b0110; // CRC
            4'b1111: begin ctrl = 0; sleep = 1; end
            default: ctrl = 4'b1110; // NOP
        endcase
    end
endmodule

// ==========================================================
// OPERAND SELECTOR
// ==========================================================
module operand_selector(
    input  [3:0] opcode,
    output reg [31:0] op1,
    output reg [31:0] op2
);
    always @(*) begin
        case(opcode)
            4'b0000: begin op1 = 10; op2 = 90; end
            4'b0001: begin op1 = 20; op2 = 40; end
            4'b0100: begin op1 = 25; op2 = 0;  end
            4'b0110: begin op1 = 6'b100100; op2 = 4'b1101;  end // Example: 6-bit data + 4-bit divisor
            default: begin op1 = 0;  op2 = 0;  end
        endcase
    end
endmodule

// ==========================================================
// HAMMING ENCODER
// ==========================================================
module hamming_encoder(
    input [7:0] d,
    output [11:0] c
);
    wire p1,p2,p4,p8;

    assign p1 = d[0]^d[1]^d[3]^d[4]^d[6];
    assign p2 = d[0]^d[2]^d[3]^d[5]^d[6];
    assign p4 = d[1]^d[2]^d[3]^d[7];
    assign p8 = d[4]^d[5]^d[6]^d[7];

    assign c = {d[7:4],p8,d[3:1],p4,d[0],p2,p1};
endmodule

// ==========================================================
// SYNTHESIS-FRIENDLY NORMAL CRC GENERATOR
// 6-bit data block + 4-bit divisor -> 3-bit CRC
// ==========================================================
module crc_binary_generator(
    input [5:0] data,      // 6-bit data block
    input [3:0] divisor,   // 4-bit divisor
    output reg [8:0] transmitted  // 6-bit data + 3-bit CRC
);
    integer i;
    reg [8:0] remainder;

    always @(*) begin
        remainder = {data, 3'b000}; // append 3 zeros for CRC
        for(i = 8; i >= 3; i = i - 1) begin
            if(remainder[i])
                remainder[i -: 4] = remainder[i -: 4] ^ divisor;
        end
        transmitted = {data, remainder[2:0]}; // data + CRC
    end
endmodule

// ==========================================================
// ADVANCED ALU
// ==========================================================
module advanced_alu(
    input [31:0] a,
    input [31:0] b,
    input [3:0] ctrl,
    input sleep,
    output reg [31:0] result
);
    wire [11:0] ham_enc;
    wire [8:0] crc_transmitted;

    hamming_encoder HE(a[7:0], ham_enc);
    crc_binary_generator CRC(a[5:0], b[3:0], crc_transmitted);

    always @(*) begin
        if(sleep)
            result = 0;
        else begin
            case(ctrl)
                4'b0000: result = a + b;                    // ADD
                4'b0001: result = a - b;                    // SUB
                4'b0100: result = {20'b0, ham_enc};         // HAMMING
                4'b0110: result = {23'b0, crc_transmitted}; // CRC (binary)
                default: result = 0;                        // NOP
            endcase
        end
    end
endmodule

// ==========================================================
// TOP MODULE
// ==========================================================
module risc_lite_processor_advanced(
    input clk,
    input reset,
    output [31:0] pc,
    output [31:0] instruction,
    output [31:0] alu_result,
    output [31:0] r1,
    output [31:0] r2,
    output sleep
);
    wire [3:0] ctrl;

    pc PC(clk,reset,sleep,pc);
    instruction_memory IM(pc,instruction);
    control_unit CU(instruction[31:28],ctrl,sleep);
    operand_selector OPS(instruction[31:28],r1,r2);
    advanced_alu ALU(r1,r2,ctrl,sleep,alu_result);
    
    
endmodule