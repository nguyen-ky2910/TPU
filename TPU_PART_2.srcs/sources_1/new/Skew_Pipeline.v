`timescale 1ns / 1ps

// ==============================================================================
// Khoi Skew Pipeline (Phien ban 8 duong data)
// Chuc nang: Tao do tre theo chu ky tu 0 den 7 de dinh hinh du lieu 
// cho mang Systolic 8x8.
// ==============================================================================

module Skew_Pipeline #(
    parameter DATA_W = 8
)(
    input clk,
    input rst,

    input [DATA_W-1:0] in_data_0, in_data_1, in_data_2, in_data_3,
    input [DATA_W-1:0] in_data_4, in_data_5, in_data_6, in_data_7,

    output [DATA_W-1:0] out_data_0, out_data_1, out_data_2, out_data_3,
    output [DATA_W-1:0] out_data_4, out_data_5, out_data_6, out_data_7
);

    // ========================================================
    // KHAI BAO CAC THANH GHI TRE
    // ========================================================
    // Hang 0: Khong tre
    // Hang 1: Tre 1 nhip
    reg [DATA_W-1:0] d1_r1;
    // Hang 2: Tre 2 nhip
    reg [DATA_W-1:0] d1_r2, d2_r2;
    // Hang 3: Tre 3 nhip
    reg [DATA_W-1:0] d1_r3, d2_r3, d3_r3;
    // Hang 4: Tre 4 nhip
    reg [DATA_W-1:0] d1_r4, d2_r4, d3_r4, d4_r4;
    // Hang 5: Tre 5 nhip
    reg [DATA_W-1:0] d1_r5, d2_r5, d3_r5, d4_r5, d5_r5;
    // Hang 6: Tre 6 nhip
    reg [DATA_W-1:0] d1_r6, d2_r6, d3_r6, d4_r6, d5_r6, d6_r6;
    // Hang 7: Tre 7 nhip
    reg [DATA_W-1:0] d1_r7, d2_r7, d3_r7, d4_r7, d5_r7, d6_r7, d7_r7;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            d1_r1 <= 0;
            d1_r2 <= 0; d2_r2 <= 0;
            d1_r3 <= 0; d2_r3 <= 0; d3_r3 <= 0;
            d1_r4 <= 0; d2_r4 <= 0; d3_r4 <= 0; d4_r4 <= 0;
            d1_r5 <= 0; d2_r5 <= 0; d3_r5 <= 0; d4_r5 <= 0; d5_r5 <= 0;
            d1_r6 <= 0; d2_r6 <= 0; d3_r6 <= 0; d4_r6 <= 0; d5_r6 <= 0; d6_r6 <= 0;
            d1_r7 <= 0; d2_r7 <= 0; d3_r7 <= 0; d4_r7 <= 0; d5_r7 <= 0; d6_r7 <= 0; d7_r7 <= 0;
        end else begin
            // Dichuyen du lieu (Shift Registers)
            d1_r1 <= in_data_1;

            d1_r2 <= in_data_2; d2_r2 <= d1_r2;

            d1_r3 <= in_data_3; d2_r3 <= d1_r3; d3_r3 <= d2_r3;

            d1_r4 <= in_data_4; d2_r4 <= d1_r4; d3_r4 <= d2_r4; d4_r4 <= d3_r4;

            d1_r5 <= in_data_5; d2_r5 <= d1_r5; d3_r5 <= d2_r5; d4_r5 <= d3_r5; d5_r5 <= d4_r5;

            d1_r6 <= in_data_6; d2_r6 <= d1_r6; d3_r6 <= d2_r6; d4_r6 <= d3_r6; d5_r6 <= d4_r6; d6_r6 <= d5_r6;

            d1_r7 <= in_data_7; d2_r7 <= d1_r7; d3_r7 <= d2_r7; d4_r7 <= d3_r7; d5_r7 <= d4_r7; d6_r7 <= d5_r7; d7_r7 <= d6_r7;
        end
    end

    // ========================================================
    // XUAT DU LIEU (Output)
    // ========================================================
    assign out_data_0 = in_data_0;
    assign out_data_1 = d1_r1;
    assign out_data_2 = d2_r2;
    assign out_data_3 = d3_r3;
    assign out_data_4 = d4_r4;
    assign out_data_5 = d5_r5;
    assign out_data_6 = d6_r6;
    assign out_data_7 = d7_r7;

endmodule