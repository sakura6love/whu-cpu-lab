`include "ctrl_encode_def.v"
`timescale 1ns / 1ps

module alu(
    input      signed [31:0] A, B,
    input             [4:0]  ALUOp,
    output reg signed [31:0] C,
    output reg        [7:0]  Zero
);
    wire [31:0] uA = A;
    wire [31:0] uB = B;

    always @(*) begin
        C    = 32'd0;
        Zero = 8'd0;
        case (ALUOp)
            `ALUOp_add:  C = A + B;
            `ALUOp_sub:  begin C = A - B; Zero = (A == B) ? 8'd1 : 8'd0; end
            `ALUOp_bne:  begin C = A - B; Zero = (A != B) ? 8'd1 : 8'd0; end
            `ALUOp_blt:  begin C = ($signed(A) <  $signed(B)) ? 32'd1 : 32'd0; Zero = C[0] ? 8'd1 : 8'd0; end
            `ALUOp_bge:  begin C = ($signed(A) >= $signed(B)) ? 32'd1 : 32'd0; Zero = C[0] ? 8'd1 : 8'd0; end
            `ALUOp_bltu: begin C = (uA <  uB) ? 32'd1 : 32'd0; Zero = C[0] ? 8'd1 : 8'd0; end
            `ALUOp_bgeu: begin C = (uA >= uB) ? 32'd1 : 32'd0; Zero = C[0] ? 8'd1 : 8'd0; end
            `ALUOp_sll:  C = uA << B[4:0];
            `ALUOp_srl:  C = uA >> B[4:0];
            `ALUOp_sra:  C = A >>> B[4:0];
            default:     C = 32'd0;
        endcase
    end
endmodule