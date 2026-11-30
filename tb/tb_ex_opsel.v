`timescale 1ns/1ps
`default_nettype none
`include "rv16_defs.vh"

module tb_ex_opsel;
    reg [1:0] a_sel, b_sel;
    reg [15:0] rs1_val, rs2_val, pc, imm;
    wire [15:0] op_a, op_b;
    integer a, b, errors;
    reg [15:0] exp_a, exp_b;

    ex_opsel dut(.a_sel(a_sel), .b_sel(b_sel),
        .rs1_val(rs1_val), .rs2_val(rs2_val),
        .pc(pc), .imm(imm), .op_a(op_a), .op_b(op_b));

    initial begin
        errors=0;
        rs1_val=16'h1234; rs2_val=16'h5678;
        pc=16'h1000; imm=16'hABCD;
        for (a=0; a<4; a=a+1) begin
            for (b=0; b<4; b=b+1) begin
                a_sel=a[1:0]; b_sel=b[1:0]; #1;
                case (a)
                    `A_RS1: exp_a=rs1_val;
                    `A_PC: exp_a=pc;
                    default: exp_a=0;
                endcase
                case (b)
                    `B_RS2: exp_b=rs2_val;
                    `B_IMM: exp_b=imm;
                    `B_FOUR: exp_b=16'd4;
                    default: exp_b=0;
                endcase
                if (op_a !== exp_a || op_b !== exp_b) begin
                    $display("FAIL T05-2 a_sel=%0d b_sel=%0d A=%h B=%h",
                             a, b, op_a, op_b);
                    errors=errors+1;
                end
            end
        end
        if (errors==0) $display("PASS T05-2 all 16 selector encodings");
        else $display("FAIL T05-2 errors=%0d", errors);
        $finish;
    end
endmodule
`default_nettype wire
