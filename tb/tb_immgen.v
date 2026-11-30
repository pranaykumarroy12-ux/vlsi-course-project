
`timescale 1ns/1ps
`default_nettype none
`include "rv16_defs.vh"

module tb_immgen;

    reg [31:0] inst;
    reg [2:0] imm_type;
    wire [15:0] imm;

    integer errors;
    integer i, j;
    integer seed;

    reg [31:0] random_word;
    reg [2:0] random_type;

    immgen dut (
        .inst(inst),
        .imm_type(imm_type),
        .imm(imm)
    );

    // Independent reference model
    function [15:0] ref_imm;
        input [31:0] word;
        input [2:0] typ;

        begin
            case (typ)

                `IMM_I:
                    ref_imm = {{4{word[31]}}, word[31:20]};

                `IMM_S:
                    ref_imm = {{4{word[31]}},
                               word[31:25], word[11:7]};

                `IMM_B:
                    ref_imm = {{4{word[31]}}, word[7],
                               word[30:25], word[11:8], 1'b0};

                `IMM_U:
                    ref_imm = {word[15:12], 12'b0};

                `IMM_J:
                    ref_imm = {word[15:12], word[20],
                               word[30:21], 1'b0};

                `IMM_Z:
                    ref_imm = {11'b0, word[19:15]};

                default:
                    ref_imm = 16'b0;

            endcase
        end
    endfunction

    // Compare DUT output against reference model
    task check;
        input [2:0] typ;
        input [31:0] word;
        input [15:0] expected;

        begin
            imm_type = typ;
            inst = word;
            #1;

            if (imm !== expected) begin
                errors = errors + 1;

                if (errors <= 20)
                    $display("FAIL type=%0d inst=%h got=%h expected=%h",
                             typ, word, imm, expected);
            end
        end
    endtask

    initial begin

        errors = 0;
        seed = 12345;
        inst = 0;
        imm_type = 0;

        // --------------------------------
        // TEST 1: Basic test vectors
        // --------------------------------

        $display("Starting basic tests...");

        check(`IMM_I, 32'h00500093, 16'h0005);
        check(`IMM_I, 32'hFFF00093, 16'hFFFF);
        check(`IMM_S, 32'hFE208FA3, 16'hFFFF);
        check(`IMM_B, 32'hFE208EE3, 16'hFFFC);
        check(`IMM_U, 32'h000120B7, 16'h2000);
        check(`IMM_J, 32'h008000EF, 16'h0008);
        check(`IMM_Z, 32'h000F1073, 16'h001E);
        check(3'b110, 32'hFFFFFFFF, 16'h0000);

        // --------------------------------
        // TEST 2: Sign-bit testing
        // --------------------------------

        $display("Starting sign-bit tests...");

        for (i = 0; i < 6; i = i + 1) begin

            check(i, 32'h00000000,
                  ref_imm(32'h00000000, i));

            check(i, 32'hFFFFFFFF,
                  ref_imm(32'hFFFFFFFF, i));

            check(i, 32'h80000000,
                  ref_imm(32'h80000000, i));

            check(i, 32'h7FFFFFFF,
                  ref_imm(32'h7FFFFFFF, i));

        end

        // --------------------------------
        // TEST 3: Walking-one testing
        // --------------------------------

        $display("Starting walking-one tests...");

        for (i = 0; i < 6; i = i + 1) begin

            for (j = 0; j < 32; j = j + 1) begin

                random_word = 32'b1 << j;

                check(i, random_word,
                      ref_imm(random_word, i));

            end

        end

        // --------------------------------
        // TEST 4: 10,000 random tests
        // --------------------------------

        $display("Starting 10,000 random tests...");

        for (i = 0; i < 10000; i = i + 1) begin

            random_word = {$random(seed), $random(seed)};

            random_type = $random(seed);
            random_type = random_type % 8;

            check(random_type, random_word,
                  ref_imm(random_word, random_type));

        end

        // --------------------------------
        // FINAL RESULT
        // --------------------------------

        $display("--------------------------------");

        if (errors == 0)
            $display("PASS T05-1 ALL TESTS");
        else
            $display("FAIL T05-1 TOTAL ERRORS = %0d", errors);

        $display("--------------------------------");

        $finish;

    end

endmodule

`default_nettype wire
