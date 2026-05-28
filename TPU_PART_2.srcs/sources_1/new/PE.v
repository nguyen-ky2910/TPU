`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 05/10/2026 04:39:56 PM
// Design Name: 
// Module Name: PE
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: Phan tu xu ly (Processing Element) dung de thuc hien phep toan MAC (Multiply-Accumulate).
//              Thuong duoc su dung trong cac kien truc mang tam bien (Systolic Array).
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module PE(
    input clk,                             // Xung nhip dong ho (Clock)
    input rst,                             // Tin hieu reset (Tich cuc muc cao), dung de xoa sach du lieu
    input init,                            // Tin hieu khoi tao (Xoa bo tich luy cu, bat dau chu ky cong don moi)
    input en,                              // Tin hieu cho phep hoat dong (Enable)
    input valid_in,                        // valid_in = 1 chi thi du lieu dau vao dang hop le (chi xu ly khi co valid)
    
    input   signed  [7:0]   a,             // Du lieu dau vao a 8-bit co dau (Dinh dang Q1.7)
    input   signed  [7:0]   b,             // Du lieu dau vao b 8-bit co dau (Dinh dang Q1.7)


    output  signed  [7:0]   a_out,         // Truyen du lieu a da qua 1 flip-flop sang PE tiep theo
    output  signed  [7:0]   b_out,         // Truyen du lieu b da qua 1 flip-flop sang PE tiep theo
    output  signed  [31:0]  c_out,         // Ket qua phep toan tich luy (Q1.31)
    output  reg             valid_out      // Tin hieu valid cho biet ket qua dau ra da hop le
);

//====== Register Pipeline 1 (Thanh ghi duong ong tang 1) =============
reg                 valid_reg_1, init_reg_1; // Luu tin hieu dieu khien sau 1 chu ky clk
reg signed [7:0]    a_reg, b_reg;            // Luu du lieu a va b
reg signed [31:0]   acc;                     // Thanh ghi tich luy (Accumulator - chua ket qua cuoi cung)

//====== Register Pipeline 2 (Thanh ghi duong ong tang 2) =============
reg                 valid_reg_2, init_reg_2; // Luu tin hieu dieu khien sau 2 chu ky clk
reg signed [15:0]   mult;                    // Luu ket qua cua phep nhan (8 bits * 8 bits = 16 bits)


always @(posedge clk) begin

    if (rst) begin
        // Khi tin hieu reset duoc keo len cao, dua tat ca cac thanh ghi ve trang thai 0
        a_reg         <= 0;              
        b_reg         <= 0;
        acc           <= 0;
        valid_reg_1   <= 0;
        init_reg_1    <= 0;
        mult          <= 0;
        valid_reg_2   <= 0;
        init_reg_2    <= 0;
        valid_out     <= 0;
    end 
    else if(en) begin
        // Khi tin hieu enable duoc bat, he thong se chay theo cac tang pipeline

        // Stage 1: Input Register (Tang 1: Ghi Nhan Du Lieu)
        // Gan gia tri tu port dau vao vao cac thanh ghi de bat dau xu ly
        a_reg        <= a;                     // Luu gia tri a
        b_reg        <= b;                     // Luu gia tri b
        valid_reg_1  <= valid_in;              // Luu tin hieu valid vao tang 1
        init_reg_1   <= init;                  // Luu tin hieu init vao tang 1
        valid_out    <= valid_reg_2;           // Day valid tu tang 2 ra ngoai (do tre 2 chu ky so voi valid_in)

        // Stage 2: Compute a*b (Tang 2: Thuc Hien Phep Nhan)
        // Thuc hien nhan 2 so co dau (signed) 8-bit, ket qua la 16-bit duoc luu vao "mult"
        mult         <= $signed(a_reg) * $signed(b_reg);
        
        // Chuyen tiep cac tin hieu dieu khien sang tang thu 2 de dong bo voi du lieu "mult"
        valid_reg_2  <= valid_reg_1;
        init_reg_2   <= init_reg_1;

        // Stage 3: MAC (Tang 3: Tich luy - Multiply and Accumulate)
        // Thuc hien cong don ket qua cua phep nhan vao thanh ghi tich luy
        if(valid_reg_2) begin
            // Chi thuc hien cap nhat accumulator neu du lieu phep nhan la hop le (valid_reg_2 = 1)
            if(init_reg_2) 
                // Neu tin hieu init dang o muc 1, tuc la bat dau mot phep tinh moi hoan toan
                // Ta bo di ket qua cu, gan truc tiep acc = mult
                acc <= mult;         
            else 
                // Neu init = 0, tiep tuc cong don: acc moi = acc cu + mult
                acc <= acc + mult; 
        end
    end
end 

// Gan du lieu tu thanh ghi ra cac cong ket noi (Output ports)
assign a_out = a_reg;       // Truyen gia tri a cua chu ky truoc (da reg) di tiep de day vao PE ben canh
assign b_out = b_reg;       // Truyen gia tri b tuong tu nhu a
assign c_out = acc;         // Xuat gia tri trong thanh ghi tich luy ra ngoai

endmodule