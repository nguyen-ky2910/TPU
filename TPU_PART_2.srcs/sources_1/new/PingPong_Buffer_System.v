`timescale 1ns / 1ps

// ==============================================================================
// Khoi Ping-Pong Buffer (Phien ban 8 Banks)
// Chuc nang: Demux du lieu vao 8 Bank RAM doc lap. Moi Bank dai 8 phan tu.
// ==============================================================================

module PingPong_Buffer_System #(
    parameter data_width = 8,
    parameter TILE_SIZE  = 8
)(
    input clk,
    input rst,
    input pingpong_swap,

    // Cong Nap Du Lieu
    input                    dma_valid,
    input [data_width-1:0]   dma_data,
    input [2:0]              dma_line_cnt, // Chi so hang 3-bit

    // Cong Doc Du Lieu xuat 8 duong song song
    input [2:0]                 sched_raddr,
    output reg [data_width-1:0] read_data_0,
    output reg [data_width-1:0] read_data_1,
    output reg [data_width-1:0] read_data_2,
    output reg [data_width-1:0] read_data_3,
    output reg [data_width-1:0] read_data_4,
    output reg [data_width-1:0] read_data_5,
    output reg [data_width-1:0] read_data_6,
    output reg [data_width-1:0] read_data_7
);

    // Khai bao Set A (8 Banks, moi Bank chua 8 phan tu)
    reg [data_width-1:0] setA_bank0 [7:0]; reg [data_width-1:0] setA_bank1 [7:0];
    reg [data_width-1:0] setA_bank2 [7:0]; reg [data_width-1:0] setA_bank3 [7:0];
    reg [data_width-1:0] setA_bank4 [7:0]; reg [data_width-1:0] setA_bank5 [7:0];
    reg [data_width-1:0] setA_bank6 [7:0]; reg [data_width-1:0] setA_bank7 [7:0];

    // Khai bao Set B (8 Banks, moi Bank chua 8 phan tu)
    reg [data_width-1:0] setB_bank0 [7:0]; reg [data_width-1:0] setB_bank1 [7:0];
    reg [data_width-1:0] setB_bank2 [7:0]; reg [data_width-1:0] setB_bank3 [7:0];
    reg [data_width-1:0] setB_bank4 [7:0]; reg [data_width-1:0] setB_bank5 [7:0];
    reg [data_width-1:0] setB_bank6 [7:0]; reg [data_width-1:0] setB_bank7 [7:0];

    reg pingpong_state;
    
    // Con tro dia chi ghi cho 8 Bank
    reg [2:0] waddr_b0, waddr_b1, waddr_b2, waddr_b3, waddr_b4, waddr_b5, waddr_b6, waddr_b7;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            pingpong_state <= 1'b0;
            waddr_b0 <= 0; waddr_b1 <= 0; waddr_b2 <= 0; waddr_b3 <= 0;
            waddr_b4 <= 0; waddr_b5 <= 0; waddr_b6 <= 0; waddr_b7 <= 0;
        end else begin
            if (pingpong_swap) begin
                pingpong_state <= ~pingpong_state;
                // Xoa dia chi ghi de chuan bi nap ma tran moi
                waddr_b0 <= 0; waddr_b1 <= 0; waddr_b2 <= 0; waddr_b3 <= 0;
                waddr_b4 <= 0; waddr_b5 <= 0; waddr_b6 <= 0; waddr_b7 <= 0;
            end

            // KHOI DISPATCHER GHI DU LIEU
            if (dma_valid) begin
                if (!pingpong_state) begin 
                    case (dma_line_cnt)
                        3'b000: begin setA_bank0[waddr_b0] <= dma_data; waddr_b0 <= waddr_b0 + 1; end
                        3'b001: begin setA_bank1[waddr_b1] <= dma_data; waddr_b1 <= waddr_b1 + 1; end
                        3'b010: begin setA_bank2[waddr_b2] <= dma_data; waddr_b2 <= waddr_b2 + 1; end
                        3'b011: begin setA_bank3[waddr_b3] <= dma_data; waddr_b3 <= waddr_b3 + 1; end
                        3'b100: begin setA_bank4[waddr_b4] <= dma_data; waddr_b4 <= waddr_b4 + 1; end
                        3'b101: begin setA_bank5[waddr_b5] <= dma_data; waddr_b5 <= waddr_b5 + 1; end
                        3'b110: begin setA_bank6[waddr_b6] <= dma_data; waddr_b6 <= waddr_b6 + 1; end
                        3'b111: begin setA_bank7[waddr_b7] <= dma_data; waddr_b7 <= waddr_b7 + 1; end
                    endcase
                end else begin 
                    case (dma_line_cnt)
                        3'b000: begin setB_bank0[waddr_b0] <= dma_data; waddr_b0 <= waddr_b0 + 1; end
                        3'b001: begin setB_bank1[waddr_b1] <= dma_data; waddr_b1 <= waddr_b1 + 1; end
                        3'b010: begin setB_bank2[waddr_b2] <= dma_data; waddr_b2 <= waddr_b2 + 1; end
                        3'b011: begin setB_bank3[waddr_b3] <= dma_data; waddr_b3 <= waddr_b3 + 1; end
                        3'b100: begin setB_bank4[waddr_b4] <= dma_data; waddr_b4 <= waddr_b4 + 1; end
                        3'b101: begin setB_bank5[waddr_b5] <= dma_data; waddr_b5 <= waddr_b5 + 1; end
                        3'b110: begin setB_bank6[waddr_b6] <= dma_data; waddr_b6 <= waddr_b6 + 1; end
                        3'b111: begin setB_bank7[waddr_b7] <= dma_data; waddr_b7 <= waddr_b7 + 1; end
                    endcase
                end
            end
        end
    end

    // KHOI XUAT DU LIEU SONG SONG 8 DUONG
    always @(*) begin
        if (!pingpong_state) begin
            read_data_0 = setB_bank0[sched_raddr]; read_data_1 = setB_bank1[sched_raddr];
            read_data_2 = setB_bank2[sched_raddr]; read_data_3 = setB_bank3[sched_raddr];
            read_data_4 = setB_bank4[sched_raddr]; read_data_5 = setB_bank5[sched_raddr];
            read_data_6 = setB_bank6[sched_raddr]; read_data_7 = setB_bank7[sched_raddr];
        end else begin
            read_data_0 = setA_bank0[sched_raddr]; read_data_1 = setA_bank1[sched_raddr];
            read_data_2 = setA_bank2[sched_raddr]; read_data_3 = setA_bank3[sched_raddr];
            read_data_4 = setA_bank4[sched_raddr]; read_data_5 = setA_bank5[sched_raddr];
            read_data_6 = setA_bank6[sched_raddr]; read_data_7 = setA_bank7[sched_raddr];
        end
    end

endmodule