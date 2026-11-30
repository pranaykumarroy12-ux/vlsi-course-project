`default_nettype none
`include "rv16_defs.vh"

module immgen (
    input  wire [31:0] inst,
    input  wire [2:0]  imm_type,
    output reg  [15:0] imm
);

    always @(*) begin
        case (imm_type)

            // I-type immediate
            `IMM_I: begin
                imm = {{4{inst[31]}}, inst[31:20]};
            end

            // S-type immediate
            `IMM_S: begin
                imm = {{4{inst[31]}}, inst[31:25], inst[11:7]};
            end

            // B-type immediate
            `IMM_B: begin
                imm = {{4{inst[31]}}, inst[7], inst[30:25],
                       inst[11:8], 1'b0};
            end

            // U-type immediate
            `IMM_U: begin
                imm = {inst[15:12], 12'b0};
            end

            // J-type immediate
            `IMM_J: begin
                imm = {inst[15:12], inst[20], inst[30:21], 1'b0};
            end

            // Z-type immediate
            `IMM_Z: begin
                imm = {11'b0, inst[19:15]};
            end

            // Invalid immediate type
            default: begin
                imm = 16'b0;
            end

        endcase
    end

endmodule

`default_nettype wire