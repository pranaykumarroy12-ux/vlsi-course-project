`timescale 1ns / 1ps
`default_nettype none
`include "rv16_defs.vh"

module tb_ex_stage;

    // =========================================================
    // Clock and reset
    // =========================================================

    reg clk;
    reg rst;

    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    // =========================================================
    // EX-stage inputs
    // =========================================================

    reg ex_valid;
    reg [15:0] ex_pc;
    reg [`CTRL_W-1:0] ex_ctrl;

    reg [15:0] ex_imm;
    reg [15:0] ex_rs1_data;
    reg [15:0] ex_rs2_data;

    reg [3:0] ex_rs1;
    reg [3:0] ex_rs2;

    reg ex_pred_taken;

    reg ex_exc_in;
    reg [3:0] ex_exc_cause_in;
    reg [15:0] ex_exc_tval_in;

    reg [3:0] mem_rd;
    reg mem_rf_wen;
    reg [15:0] mem_result;

    reg [3:0] wb_rd;
    reg wb_rf_wen;
    reg [15:0] wb_wdata;

    reg ex_advance;
    reg ex_kill;

    // =========================================================
    // EX-stage outputs
    // =========================================================

    wire [15:0] ex_result;
    wire [15:0] ex_store_data;

    wire ex_redirect;
    wire [15:0] ex_redirect_pc;

    wire md_stall;

    wire ex_exc;
    wire [3:0] ex_exc_cause;
    wire [15:0] ex_exc_tval;

    wire bht_upd_en;
    wire [15:0] bht_upd_pc;
    wire bht_upd_taken;

    // =========================================================
    // Failure counter
    // =========================================================

    integer failures;

    // =========================================================
    // DUT
    // =========================================================

    ex_stage dut (
        .clk(clk),
        .rst(rst),

        .ex_valid(ex_valid),
        .ex_pc(ex_pc),
        .ex_ctrl(ex_ctrl),

        .ex_imm(ex_imm),
        .ex_rs1_data(ex_rs1_data),
        .ex_rs2_data(ex_rs2_data),

        .ex_rs1(ex_rs1),
        .ex_rs2(ex_rs2),

        .ex_pred_taken(ex_pred_taken),

        .ex_exc_in(ex_exc_in),
        .ex_exc_cause_in(ex_exc_cause_in),
        .ex_exc_tval_in(ex_exc_tval_in),

        .mem_rd(mem_rd),
        .mem_rf_wen(mem_rf_wen),
        .mem_result(mem_result),

        .wb_rd(wb_rd),
        .wb_rf_wen(wb_rf_wen),
        .wb_wdata(wb_wdata),

        .ex_advance(ex_advance),
        .ex_kill(ex_kill),

        .ex_result(ex_result),
        .ex_store_data(ex_store_data),

        .ex_redirect(ex_redirect),
        .ex_redirect_pc(ex_redirect_pc),

        .md_stall(md_stall),

        .ex_exc(ex_exc),
        .ex_exc_cause(ex_exc_cause),
        .ex_exc_tval(ex_exc_tval),

        .bht_upd_en(bht_upd_en),
        .bht_upd_pc(bht_upd_pc),
        .bht_upd_taken(bht_upd_taken)
    );

    // =========================================================
    // Helper tasks
    // =========================================================

    task check_result;
        input [15:0] expected;
        input [255:0] test_name;
        begin
            #1;
            if (ex_result !== expected) begin
                $display("FAIL %0s: expected %h, got %h",
                         test_name, expected, ex_result);
                failures = failures + 1;
            end
            else begin
                $display("PASS %0s", test_name);
            end
        end
    endtask

    task check_store;
        input [15:0] expected;
        input [255:0] test_name;
        begin
            #1;
            if (ex_store_data !== expected) begin
                $display("FAIL %0s: expected %h, got %h",
                         test_name, expected, ex_store_data);
                failures = failures + 1;
            end
            else begin
                $display("PASS %0s", test_name);
            end
        end
    endtask

    task check_stall;
        input expected;
        input [255:0] test_name;
        begin
            #1;
            if (md_stall !== expected) begin
                $display("FAIL %0s: expected %b, got %b",
                         test_name, expected, md_stall);
                failures = failures + 1;
            end
            else begin
                $display("PASS %0s", test_name);
            end
        end
    endtask

    // =========================================================
    // Main test sequence
    // =========================================================

    initial begin

        failures = 0;

        // -----------------------------------------------------
        // Initialize inputs
        // -----------------------------------------------------

        rst = 1'b1;

        ex_valid = 0;
        ex_pc = 0;
        ex_ctrl = 0;

        ex_imm = 0;
        ex_rs1_data = 0;
        ex_rs2_data = 0;

        ex_rs1 = 0;
        ex_rs2 = 0;

        ex_pred_taken = 0;

        ex_exc_in = 0;
        ex_exc_cause_in = 0;
        ex_exc_tval_in = 0;

        mem_rd = 0;
        mem_rf_wen = 0;
        mem_result = 0;

        wb_rd = 0;
        wb_rf_wen = 0;
        wb_wdata = 0;

        ex_advance = 0;
        ex_kill = 0;

        repeat (2) @(posedge clk);
        @(negedge clk);
        rst = 0;

        // =====================================================
        // T05-3: Forwarding tests
        // =====================================================

        ex_valid = 1;
        ex_ctrl = 0;

        ex_ctrl[`C_A_SEL] = `A_RS1;
        ex_ctrl[`C_B_SEL] = `B_RS2;
        ex_ctrl[`C_ALU_OP] = `ALU_ADD;

        ex_rs1 = 4'd1;
        ex_rs2 = 4'd2;

        ex_rs1_data = 16'd10;
        ex_rs2_data = 16'd20;

        // RF operands
        mem_rf_wen = 0;
        wb_rf_wen = 0;

        check_result(16'd30, "RF operands");

        // MEM forwarding RS1
        mem_rf_wen = 1;
        mem_rd = 4'd1;
        mem_result = 16'd100;

        check_result(16'd120, "MEM forwarding RS1");

        // WB forwarding RS1
        mem_rf_wen = 0;
        wb_rf_wen = 1;
        wb_rd = 4'd1;
        wb_wdata = 16'd200;

        check_result(16'd220, "WB forwarding RS1");

        // MEM priority over WB
        mem_rf_wen = 1;
        mem_rd = 4'd1;
        mem_result = 16'd300;

        check_result(16'd320, "MEM priority RS1");

        // =====================================================
        // T05-6: Store data forwarding
        // =====================================================

        ex_ctrl = 0;
        ex_ctrl[`C_A_SEL] = `A_ZERO;
        ex_ctrl[`C_B_SEL] = `B_ZERO;

        // RF store data
        mem_rf_wen = 0;
        wb_rf_wen = 0;

        ex_rs2_data = 16'h1234;

        check_store(16'h1234, "RF store data");

        // MEM forwarding RS2
        mem_rf_wen = 1;
        mem_rd = ex_rs2;
        mem_result = 16'hAAAA;

        check_store(16'hAAAA, "MEM forwarding RS2");

        // WB forwarding RS2
        mem_rf_wen = 0;
        wb_rf_wen = 1;
        wb_rd = ex_rs2;
        wb_wdata = 16'hBBBB;

        check_store(16'hBBBB, "WB forwarding RS2");

        // MEM priority RS2
        mem_rf_wen = 1;
        mem_rd = ex_rs2;
        mem_result = 16'hCCCC;

        check_store(16'hCCCC, "MEM priority RS2");

        // No forwarding from x0
        ex_rs2 = 0;
        ex_rs2_data = 16'h1111;

        mem_rd = 0;
        wb_rd = 0;

        mem_rf_wen = 1;
        wb_rf_wen = 1;

        check_store(16'h1111, "No forwarding from x0");

        // Write enable disabled
        mem_rf_wen = 0;
        wb_rf_wen = 0;

        check_store(16'h1111, "Write enable disabled");

        // =====================================================
        // T05-4: JAL
        // =====================================================

        @(negedge clk);

        ex_valid = 1;
        ex_ctrl = 0;

        ex_ctrl[`C_JAL] = 1'b1;
        ex_ctrl[`C_A_SEL] = `A_PC;
        ex_ctrl[`C_B_SEL] = `B_FOUR;
        ex_ctrl[`C_ALU_OP] = `ALU_ADD;

        ex_pc = 16'h1000;
        ex_imm = 16'h0020;

        check_result(16'h1004, "JAL link address");

        #1;
        if (ex_redirect !== 1'b1) begin
            $display("FAIL JAL redirect");
            failures = failures + 1;
        end
        else if (ex_redirect_pc !== 16'h1020) begin
            $display("FAIL JAL redirect target: got %h",
                     ex_redirect_pc);
            failures = failures + 1;
        end
        else begin
            $display("PASS JAL redirect target");
        end

        // =====================================================
        // T05-4: JALR
        // =====================================================

        @(negedge clk);

        ex_ctrl = 0;

        ex_ctrl[`C_JALR] = 1'b1;
        ex_ctrl[`C_A_SEL] = `A_PC;
        ex_ctrl[`C_B_SEL] = `B_FOUR;
        ex_ctrl[`C_ALU_OP] = `ALU_ADD;

        ex_pc = 16'h2000;
        ex_imm = 16'h0011;

        ex_rs1_data = 16'h3000;

        check_result(16'h2004, "JALR link address");

        #1;
        if (ex_redirect !== 1'b1) begin
            $display("FAIL JALR redirect");
            failures = failures + 1;
        end
        else if (ex_redirect_pc !== 16'h3010) begin
            $display("FAIL JALR redirect target: got %h",
                     ex_redirect_pc);
            failures = failures + 1;
        end
        else begin
            $display("PASS JALR redirect target");
        end

        // =====================================================
        // T05-5: CSR operand forms
        // =====================================================

        @(negedge clk);

        ex_valid = 1;
        ex_ctrl = 0;

        ex_ctrl[`C_A_SEL] = `A_RS1;
        ex_ctrl[`C_B_SEL] = `B_ZERO;
        ex_ctrl[`C_ALU_OP] = `ALU_ADD;

        ex_rs1_data = 16'h0055;

        check_result(16'h0055, "CSR register operand");

        // Immediate form
        ex_ctrl[`C_A_SEL] = `A_ZERO;
        ex_ctrl[`C_B_SEL] = `B_IMM;

        ex_imm = 16'h000A;

        check_result(16'h000A, "CSR immediate operand");

        // =====================================================
        // T05-7: MUL
        // =====================================================

        @(negedge clk);

        ex_valid = 1;
        ex_ctrl = 0;

        ex_ctrl[`C_MD_EN] = 1'b1;
        ex_ctrl[`C_MD_OP] = `MD_MUL;

        ex_rs1_data = 16'd6;
        ex_rs2_data = 16'd7;

        ex_advance = 0;
        ex_kill = 0;

        @(posedge clk);
        #1;
        check_stall(1'b1, "MUL stall after start");

        @(posedge clk);
        #1;
        check_stall(1'b1, "MUL stall during operation");

        @(posedge clk);
        #1;
        check_stall(1'b0, "MUL stall after completion");

        check_result(16'd42, "MUL result 6 x 7");

        // Result stability while advance is low
        ex_rs1_data = 16'd100;
        ex_rs2_data = 16'd100;

        check_result(16'd42, "MUL result stable when advance=0");

        // Consume result
        @(negedge clk);
        ex_advance = 1;

        @(posedge clk);
        #1;

        ex_advance = 0;
        ex_valid = 0;
        ex_ctrl = 0;

        // =====================================================
        // T05-7: DIV
        // =====================================================

        @(negedge clk);

        ex_valid = 1;
        ex_ctrl = 0;

        ex_ctrl[`C_MD_EN] = 1'b1;
        ex_ctrl[`C_MD_OP] = `MD_DIV;

        ex_rs1_data = 16'd84;
        ex_rs2_data = 16'd7;

        ex_advance = 0;
        ex_kill = 0;

        @(posedge clk);
        #1;
        check_stall(1'b1, "DIV stall after start");

        @(posedge clk);
        #1;
        check_stall(1'b1, "DIV stall during operation");

        @(posedge clk);
        #1;
        check_stall(1'b0, "DIV stall after completion");

        check_result(16'd12, "DIV result 84 / 7");

        // Consume result
        @(negedge clk);
        ex_advance = 1;

        @(posedge clk);
        #1;

        ex_advance = 0;
        ex_valid = 0;
        ex_ctrl = 0;

        // =====================================================
        // T05-7: MUL kill
        // =====================================================

        @(negedge clk);

        ex_valid = 1;
        ex_ctrl = 0;

        ex_ctrl[`C_MD_EN] = 1'b1;
        ex_ctrl[`C_MD_OP] = `MD_MUL;

        ex_rs1_data = 16'd9;
        ex_rs2_data = 16'd9;

        ex_kill = 0;
        ex_advance = 0;

        @(posedge clk);
        #1;
        check_stall(1'b1, "MUL stall before kill");

        // Abort operation
        @(negedge clk);
        ex_kill = 1;

        @(posedge clk);
        #1;

        check_stall(1'b0, "MUL stall cleared after kill");
        check_result(16'd0, "MUL result cleared after kill");

        @(negedge clk);

        ex_kill = 0;
        ex_valid = 0;
        ex_ctrl = 0;

        // =====================================================
        // T05-8: Incoming exception passthrough
        // =====================================================

        @(negedge clk);

        ex_valid = 1;
        ex_exc_in = 1;

        ex_exc_cause_in = 4'hB;
        ex_exc_tval_in = 16'hCAFE;

        ex_ctrl = 0;

        #1;

        if (ex_exc !== 1'b1) begin
            $display("FAIL incoming exception");
            failures = failures + 1;
        end
        else if (ex_exc_cause !== 4'hB) begin
            $display("FAIL incoming exception cause");
            failures = failures + 1;
        end
        else if (ex_exc_tval !== 16'hCAFE) begin
            $display("FAIL incoming exception tval");
            failures = failures + 1;
        end
        else begin
            $display("PASS incoming exception");
        end

        // =====================================================
        // T05-8: Incoming exception priority over branch
        // =====================================================

        @(negedge clk);

        ex_valid = 1;
        ex_exc_in = 1;

        ex_exc_cause_in = 4'hB;
        ex_exc_tval_in = 16'hCAFE;

        ex_ctrl = 0;
        ex_ctrl[`C_JAL] = 1'b1;

        ex_pc = 16'h1000;
        ex_imm = 16'h0002;

        #1;

        if (ex_exc !== 1'b1) begin
            $display("FAIL T05-8: ex_exc");
            failures = failures + 1;
        end
        else if (ex_exc_cause !== 4'hB) begin
            $display("FAIL T05-8: incoming exception cause");
            failures = failures + 1;
        end
        else if (ex_exc_tval !== 16'hCAFE) begin
            $display("FAIL T05-8: incoming exception tval");
            failures = failures + 1;
        end
        else if (ex_redirect !== 1'b0) begin
            $display("FAIL T05-8: branch redirect not suppressed");
            failures = failures + 1;
        end
        else begin
            $display("PASS T05-8 incoming exception priority");
        end

        // =====================================================
        // Final result
        // =====================================================

        ex_valid = 0;
        ex_exc_in = 0;
        ex_ctrl = 0;
        ex_imm = 0;

        $display("--------------------------------------------");

        if (failures == 0) begin
            $display("ALL TESTS PASSED");
            $display("T05-3, T05-4, T05-5, T05-6, T05-7 AND T05-8");
        end
        else begin
            $display("TESTS FAILED: %0d", failures);
        end

        $display("--------------------------------------------");

        #10;
        $finish;

    end

endmodule

`default_nettype wire