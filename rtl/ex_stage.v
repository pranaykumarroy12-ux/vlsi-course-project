`default_nettype none
`include "rv16_defs.vh"

module ex_stage (
    input  wire          clk, rst,
    input  wire          ex_valid,
    input  wire [15:0]   ex_pc,
    input  wire [`CTRL_W-1:0] ex_ctrl,
    input  wire [15:0]   ex_imm, ex_rs1_data, ex_rs2_data,
    input  wire [3:0]    ex_rs1, ex_rs2,
    input  wire          ex_pred_taken,
    input  wire          ex_exc_in,
    input  wire [3:0]    ex_exc_cause_in,
    input  wire [15:0]   ex_exc_tval_in,
    input  wire [3:0]    mem_rd,
    input  wire          mem_rf_wen,
    input  wire [15:0]   mem_result,
    input  wire [3:0]    wb_rd,
    input  wire          wb_rf_wen,
    input  wire [15:0]   wb_wdata,
    input  wire          ex_advance, ex_kill,
    output wire [15:0]   ex_result, ex_store_data,
    output wire          ex_redirect,
    output wire [15:0]   ex_redirect_pc,
    output wire          md_stall,
    output wire          ex_exc,
    output wire [3:0]    ex_exc_cause,
    output wire [15:0]   ex_exc_tval,
    output wire          bht_upd_en,
    output wire [15:0]   bht_upd_pc,
    output wire          bht_upd_taken
);
    wire [1:0] fwd_a, fwd_b;
    reg  [15:0] rs1_val, rs2_val;
    wire [15:0] op_a, op_b, alu_y, md_y;
    wire branch_taken, branch_exc;
    wire [15:0] branch_target, branch_exc_tval;
    wire branch_redirect;
    wire [15:0] branch_redirect_pc;

    forward_unit u_fwd (
        .ex_rs1(ex_rs1), .ex_rs2(ex_rs2),
        .mem_rd(mem_rd), .mem_rf_wen(mem_rf_wen),
        .wb_rd(wb_rd), .wb_rf_wen(wb_rf_wen),
        .fwd_a(fwd_a), .fwd_b(fwd_b)
    );

    always @* begin
        rs1_val = ex_rs1_data;
        rs2_val = ex_rs2_data;

        case (fwd_a)
            `FWD_RF:  rs1_val = ex_rs1_data;
            `FWD_WB:  rs1_val = wb_wdata;
            `FWD_MEM: rs1_val = mem_result;
            default:  rs1_val = ex_rs1_data;
        endcase

        case (fwd_b)
            `FWD_RF:  rs2_val = ex_rs2_data;
            `FWD_WB:  rs2_val = wb_wdata;
            `FWD_MEM: rs2_val = mem_result;
            default:  rs2_val = ex_rs2_data;
        endcase
    end

    ex_opsel u_opsel (
        .a_sel(ex_ctrl[`C_A_SEL]), .b_sel(ex_ctrl[`C_B_SEL]),
        .rs1_val(rs1_val), .rs2_val(rs2_val),
        .pc(ex_pc), .imm(ex_imm), .op_a(op_a), .op_b(op_b)
    );

    alu u_alu (
        .a(op_a), .b(op_b), .op(ex_ctrl[`C_ALU_OP]),
        .y(alu_y), .zero(), .neg(), .carry(), .ovf()
    );

    // Suppress branch/jump side effects when an older stage has already
    // attached an exception to this instruction.
    branch_unit u_branch (
        .valid(ex_valid & ~ex_exc_in),
        .br(ex_ctrl[`C_BR]), .br_f3(ex_ctrl[`C_BR_F3]),
        .jal(ex_ctrl[`C_JAL]), .jalr(ex_ctrl[`C_JALR]),
        .pc(ex_pc), .rs1(rs1_val), .rs2(rs2_val), .imm(ex_imm),
        .pred_taken(ex_pred_taken),
        .taken(branch_taken), .target(branch_target),
        .redirect(branch_redirect), .redirect_pc(branch_redirect_pc),
        .exc(branch_exc), .exc_tval(branch_exc_tval),
        .upd_en(bht_upd_en), .upd_pc(bht_upd_pc),
        .upd_taken(bht_upd_taken)
    );

    muldiv u_muldiv (
        .clk(clk), .rst(rst),
        .valid_in(ex_valid & ex_ctrl[`C_MD_EN]),
        .op(ex_ctrl[`C_MD_OP]), .a(rs1_val), .b(rs2_val),
        .advance(ex_advance), .kill(ex_kill),
        .result(md_y), .md_stall(md_stall)
    );

    assign ex_result = ex_ctrl[`C_MD_EN] ? md_y : alu_y;
    assign ex_store_data = rs2_val;
    assign ex_redirect = branch_redirect;
    assign ex_redirect_pc = branch_redirect_pc;

    assign ex_exc = ex_exc_in | branch_exc;
    assign ex_exc_cause = ex_exc_in ? ex_exc_cause_in :
                          (branch_exc ? `CAUSE_MISALIGNED_FETCH : 4'd0);
    assign ex_exc_tval = ex_exc_in ? ex_exc_tval_in :
                         (branch_exc ? branch_exc_tval : 16'd0);

endmodule

`default_nettype wire
