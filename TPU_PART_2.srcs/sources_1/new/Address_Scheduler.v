`timescale 1ns / 1ps

// ==============================================================================
// Khoi Address Scheduler
// Chuc nang: Sinh dia chi doc (Read Address) de quet qua 4 hang cua Ping-Pong 
// BRAM khi he thong buoc vao trang thai Compute (Tinh toan).
// ==============================================================================

module Address_Scheduler #(
    parameter TILE_SIZE = 4
)(
    input clk,
    input rst,

    input      start_compute, // Tin hieu bat dau tinh toan tu Top System
    output reg [1:0] sched_raddr, // Dia chi doc (0 den 3) gui toi Ping-Pong BRAM
    output reg compute_done   // Bao hieu da day du 4 data vao m?ng Systolic
);

    reg [2:0] count; // Bo dem 3 bit de chua gia tri tu 0 den 4
    reg running;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            sched_raddr  <= 2'b00;
            count        <= 0;
            running      <= 1'b0;
            compute_done <= 1'b0;
        end else begin
            compute_done <= 1'b0; // Xoa xung done

            if (start_compute) begin
                running <= 1'b1;
                count   <= 0;
            end

            if (running) begin
                if (count < TILE_SIZE) begin
                    sched_raddr <= count[1:0];
                    count       <= count + 1;
                end else begin
                    // Khi count = 4, tuc la da quet xong 1 Tile 4x4
                    running      <= 1'b0;
                    compute_done <= 1'b1; // Phat xung hoan thanh
                end
            end
        end
    end
endmodule