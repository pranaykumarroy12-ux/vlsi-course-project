`default_nettype none
`include "rv16_defs.vh"

// TEMPORARY SIMULATION STUBS ONLY.
// Replace these with the actual implementations from G13, G07, G08 and G09
// before final integration and synthesis.


// ============================================================
// 1. FORWARD UNIT
// ============================================================

module forward_unit (
    input wire [3:0] ex_rs1, ex_rs2, mem_rd,
    input wire mem_rf_wen,
    input wire [3:0] wb_rd,
    input wire wb_rf_wen,
    output reg [1:0] fwd_a, fwd_b
);

    always @* begin
        fwd_a = `FWD_RF;
        fwd_b = `FWD_RF;

        // MEM forwarding has priority over WB forwarding.
        if (mem_rf_wen && mem_rd != 4'd0 && mem_rd == ex_rs1)
            fwd_a = `FWD_MEM;
        else if (wb_rf_wen && wb_rd != 4'd0 && wb_rd == ex_rs1)
            fwd_a = `FWD_WB;

        if (mem_rf_wen && mem_rd != 4'd0 && mem_rd == ex_rs2)
            fwd_b = `FWD_MEM;
        else if (wb_rf_wen && wb_rd != 4'd0 && wb_rd == ex_rs2)
            fwd_b = `FWD_WB;
    end

endmodule


// ============================================================
// 2. ALU
// ============================================================

module alu (
    input wire [15:0] a, b,
    input wire [3:0] op,
    output reg [15:0] y,
    output wire zero, neg,
    output reg carry, ovf
);

    always @* begin
        y = 16'd0;
        carry = 1'b0;
        ovf = 1'b0;

        case (op)
            `ALU_ADD: y = a + b;
            `ALU_SUB: y = a - b;
            `ALU_AND: y = a & b;
            `ALU_OR:  y = a | b;
            `ALU_XOR: y = a ^ b;
            default:  y = 16'd0;
        endcase
    end

    assign zero = (y == 16'd0);
    assign neg = y[15];

endmodule


// ============================================================
// 3. BRANCH UNIT
// ============================================================

module branch_unit (
    input wire valid, br,
    input wire [2:0] br_f3,
    input wire jal, jalr,
    input wire [15:0] pc, rs1, rs2, imm,
    input wire pred_taken,

    output wire taken,
    output wire [15:0] target,
    output wire redirect,
    output wire [15:0] redirect_pc,

    output wire exc,
    output wire [15:0] exc_tval,

    output wire upd_en,
    output wire [15:0] upd_pc,
    output wire upd_taken
);

    wire [15:0] computed_target;
    wire branch_condition;

    assign computed_target =
        jalr ? ((rs1 + imm) & 16'hFFFE) : (pc + imm);

    assign branch_condition =
        (br_f3 == `BR_EQ) ? (rs1 == rs2) :
        (br_f3 == `BR_NE) ? (rs1 != rs2) :
        1'b0;

    assign taken = valid & (jal | jalr | (br & branch_condition));

    assign target = computed_target;

    // Simplified instruction alignment check.
    assign exc = taken & computed_target[1];

    assign exc_tval = computed_target;

    assign redirect = valid & ~exc & (taken != pred_taken);

    assign redirect_pc =
        taken ? computed_target : (pc + 16'd4);

    assign upd_en = valid & br;
    assign upd_pc = pc;
    assign upd_taken = branch_condition;

endmodule


// ============================================================
// 4. MUL/DIV UNIT
// ============================================================

module muldiv (
    input wire clk, rst, valid_in,
    input wire [2:0] op,
    input wire [15:0] a, b,
    input wire advance, kill,

    output reg [15:0] result,
    output wire md_stall
);

    reg busy;
    reg done;
    reg [1:0] count;

    assign md_stall = busy;

    always @(posedge clk) begin

        if (rst) begin
            busy <= 1'b0;
            done <= 1'b0;
            count <= 2'd0;
            result <= 16'd0;
        end

        else if (kill) begin
            busy <= 1'b0;
            done <= 1'b0;
            count <= 2'd0;
            result <= 16'd0;
        end

        else if (busy) begin

            if (count == 2'd1) begin
                busy <= 1'b0;
                done <= 1'b1;
                count <= 2'd0;
            end

            else begin
                count <= count - 1'b1;
            end

        end

        else if (done) begin

            // Hold the completed result until EX consumes it.
            if (advance)
                done <= 1'b0;

        end

        else if (valid_in) begin

            // Start a simplified two-cycle operation.
            busy <= 1'b1;
            count <= 2'd2;

            case (op)

                `MD_MUL:
                    result <= a * b;

                `MD_DIV:
                    result <= (b != 16'd0) ? (a / b) : 16'hFFFF;

                `MD_REM:
                    result <= (b != 16'd0) ? (a % b) : a;

                default:
                    result <= 16'd0;

            endcase

        end

    end

endmodule


`default_nettype wire