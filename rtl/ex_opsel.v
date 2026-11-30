`default_nettype none
`include "rv16_defs.vh"

module ex_opsel (
    input  wire [1:0]  a_sel,
    input  wire [1:0]  b_sel,
    input  wire [15:0] rs1_val,
    input  wire [15:0] rs2_val,
    input  wire [15:0] pc,
    input  wire [15:0] imm,
    output reg  [15:0] op_a,
    output reg  [15:0] op_b
);
    always @* begin
        case (a_sel)
            `A_RS1:  op_a = rs1_val;
            `A_PC:   op_a = pc;
            `A_ZERO: op_a = 16'd0;
            default: op_a = 16'd0;
        endcase

        case (b_sel)
            `B_RS2:  op_b = rs2_val;
            `B_IMM:  op_b = imm;
            `B_FOUR: op_b = 16'd4;
            `B_ZERO: op_b = 16'd0;
            default: op_b = 16'd0;
        endcase
    end
endmodule

`default_nettype wire
