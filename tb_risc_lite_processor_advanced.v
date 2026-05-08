`timescale 1ns / 1ps

module tb_risc_lite_processor_advanced;

reg clk = 0;
reg reset = 1;

wire [31:0] pc, instruction;
wire signed [31:0] alu_result, r1, r2;
wire sleep;

// ============================================================
// DUT INSTANTIATION
// ============================================================

risc_lite_processor_advanced DUT (
    .clk(clk),
    .reset(reset),
    .pc(pc),
    .instruction(instruction),
    .alu_result(alu_result),
    .r1(r1),
    .r2(r2),
    .sleep(sleep)
);

// Extract HAMMING parity bits
wire [3:0] ham_pb;
assign ham_pb = alu_result[3:0];

// ============================================================
// CLOCK GENERATION
// ============================================================

always #5 clk = ~clk;

// ============================================================
// RESET RELEASE
// ============================================================

initial begin
    #2 reset = 0;
end

// ============================================================
// PRINT BINARY WITHOUT LEADING ZEROS
// ============================================================

task print_binary;
    input [31:0] value;
    integer i;
    reg started;
begin
    started = 0;

    for (i = 31; i >= 0; i = i - 1) begin
        if (value[i])
            started = 1;

        if (started)
            $write("%b", value[i]);
    end

    if (!started)
        $write("0");
end
endtask

// ============================================================
// PRINT OPERATION NAME (NO STRING REGISTER)
// ============================================================

task print_operation;
    input [3:0] opcode;
begin
    case(opcode)
        4'b0000: $write("ADD");
        4'b0001: $write("SUB");
        4'b0100: $write("HAMMING");
        4'b0110: $write("CRC");
        4'b1110: $write("NOP");
        4'b1111: $write("SLEEP");
        default: $write("UNKNOWN");
    endcase
end
endtask

// ============================================================
// PRINT OUTPUT TASK
// ============================================================

task print_output;
begin
    $write("T=%0t ns | PC=%0d | OPCODE=%b | ",
           $realtime/1000, pc, instruction[31:28]);

    // ---------------- HAMMING ----------------
    if (instruction[31:28] == 4'b0100) begin
        $write("R1=");
        print_binary(r1);

        $write(" | R2=PB=%b | OPERATION=",
               ham_pb);

        print_operation(instruction[31:28]);

        $write(" | ALU=");
        print_binary(alu_result);

        $display(" | SLEEP=%b", sleep);
    end

    // ---------------- CRC ----------------
    else if (instruction[31:28] == 4'b0110) begin
        $write("R1=");
        print_binary(r1);

        $write(" | R2=");
        print_binary(r2);

        $write(" | OPERATION=");
        print_operation(instruction[31:28]);

        $write(" | ALU=");
        print_binary(alu_result);

        $display(" | SLEEP=%b", sleep);
    end

    // ---------------- OTHER OPS ----------------
    else begin
        $write("R1=%0d | R2=%0d | OPERATION=",
               r1, r2);

        print_operation(instruction[31:28]);

        $display(" | ALU=%0d | SLEEP=%b",
                 alu_result, sleep);
    end
end
endtask

// ============================================================
// HEADER
// ============================================================

initial begin
    $display("--------------------------------------------------------------------------------------------------------------");
    $display("Time | PC | OPCODE | R1 | R2 | OPERATION | ALU | SLEEP");
    $display("--------------------------------------------------------------------------------------------------------------");
end

// ============================================================
// INITIAL PRINT
// ============================================================

initial begin
    #0.1;
    print_output();
end

// ============================================================
// PRINT EVERY CLOCK
// ============================================================

always @(posedge clk) begin
    #0.1;
    print_output();

    if (sleep) begin
        $display("-------------------------------------------------------------");
        $display(">>> SLEEP MODE ENTERED <<<");
        $display(">>> PC FROZEN AT %0d <<<", pc);
        $display(">>> PIPELINE CLOCK GATED <<<");
        $display("-------------------------------------------------------------");
        #10 $finish;
    end
end

endmodule