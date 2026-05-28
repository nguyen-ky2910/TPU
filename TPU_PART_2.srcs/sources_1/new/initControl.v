`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 05/10/2026 04:42:16 PM
// Design Name: 
// Module Name: initControl
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: Mach thanh ghi dich (Shift Register) dung de tao do tre (delay) 
//              cho tin hieu 'init' theo tung chu ky clock.
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments: Da cap nhat chu thich tieng Viet khong dau.
// 
//////////////////////////////////////////////////////////////////////////////////

module initControl #(

    // --- CÁC THAM S? C?U HÌNH ---
    // Do sau cua thanh ghi dich. Tuong duong voi so luong Flip-Flop (FF) 
    // va cung la so chu ky clock toi da ma tin hieu co the bi tre.
    parameter DEPTH = 15

    )(

    // --- TÍN HI?U VÀO/RA ---
    input                   clk, rst, en,  // Xung nhip, Reset dong bo, va Enable cho phep hoat dong
    input                   init,          // Tin hieu khoi tao dau vao can duoc tao tre

    output reg [DEPTH-1:0]  initFF         // Mang cac Flip-Flop (FF) luu tru tin hieu qua tung tang
);

// Bien so nguyen dung cho vong lap for
integer k;

// Khoi logic tuan tu hoat dong theo suon len cua xung nh?p clock
always @(posedge clk) begin

    // XU LY KHI RESET: Xoa toan bo mang thanh ghi ve 0
    if(rst) 
        initFF <= {DEPTH{1'b0}};

    // XU LY KHI ENABLE = 1: Thuc hien dich tin hieu (Shift)
    else if(en) begin
        
        // Tang dau tien (index 0) nhan gia tri truc tiep tu tin hieu dau vao 'init'
        initFF[0] <= init;

        // Cac tang tiep theo (tu index 1 den DEPTH-1) se nhan gia tri tu tang ngay truoc no
        // Vong lap nay tao ra mot day truyen (pipeline delay line).
        // Luu y: Toan tu '<=' giup cap nhat dong thoi tat ca cac FF sau suon clock.
        for(k = 1; k < DEPTH; k = k+1) 
            initFF[k] <= initFF[k-1];
    end
end

endmodule