`timescale 1ns / 1ps

// ==============================================================================
// Module: FDDR (Bo nho vat ly - Phien ban 128-bit)
// Chuc nang: Dong vai tro la kho (Storage). Chi chua mang RAM va cac lenh 
// khoi tao du lieu ban dau. Module nay nhan tin hieu truc tiep tu AXI_Slave.
// ==============================================================================

module FDDR #(
    parameter data_width  = 128,      // DA SUA: Mo rong tu 8-bit len 128-bit
    parameter addr_width  = 14,       // Giu nguyen 14-bit dia chi
    parameter memory_size = 768,      // DA SUA: 12288 / 16 = 768 o nho
    parameter w_base      = 0,        // Giu nguyen goc 0
    parameter a_base      = 256,      // DA SUA: 4096 / 16 = 256
    parameter c_base      = 512       // DA SUA: 8192 / 16 = 512
)(
    input clk, 

    // --- Cong nhan lenh Doc tu AXI Slave ---
    input  wire [addr_width-1:0]  ram_raddr, // Dia chi can doc
    output wire [data_width-1:0]  ram_rdata, // Du lieu tra ve
    
    // --- Cong nhan lenh Ghi tu AXI Slave ---
    input  wire                   ram_wen,   // Co cho phep ghi
    input  wire [addr_width-1:0]  ram_waddr, // Dia chi can ghi
    input  wire [data_width-1:0]  ram_wdata  // Du lieu can ghi
);

    // =======================================================
    // KHAI BAO BO NHO VA KHOI TAO
    // =======================================================
    localparam BASE_W = w_base;
    localparam BASE_A = a_base;
    localparam BASE_C = c_base;

    // Mang bo nho 1 chieu gia lap DDR (Moi o nho bay gio chua 128-bit)
    reg [data_width-1:0] DDR [memory_size-1:0];

    // Khoi tao nap file hex vao bo nho
    initial begin
        $readmemh("memweight.h", DDR, BASE_W);
        $readmemh("memactivation.h", DDR, BASE_A);
    end

    // =======================================================
    // LOGIC DOC/GHI BO NHO
    // =======================================================
    
    // 1. Doc khong dong bo (Asynchronous Read)
    // Vua nhan dia chi la tra ve data ngay de khop voi logic cho (Wait) cua FSM ben AXI_Slave
    assign ram_rdata = DDR[ram_raddr];

    // 2. Ghi dong bo (Synchronous Write)
    // RAM chi ghi khi co suon len xung nhip va co ram_wen bang 1
    always @(posedge clk) begin
        if (ram_wen) begin
            DDR[ram_waddr] <= ram_wdata;
        end
    end

endmodule