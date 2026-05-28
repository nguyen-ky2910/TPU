`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 05/10/2026 04:41:09 PM
// Design Name: 
// Module Name: Tile
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: Module Tile dong vai tro la mot mang tam thu (Systolic Array) 2D.
//              No ket noi nhieu phan tu xu ly (PE) lai voi nhau de thuc hien 
//              nhan ma tran. Du lieu se chay qua mang theo dang song (wavefront).
// 
// Dependencies: PE.v, initControl.v
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments: Da cap nhat chu thich tieng Viet khong dau
// 
//////////////////////////////////////////////////////////////////////////////////

module Tile #(
    
    // --- KICH THUOC MANG TAM THU ---
    parameter ROW = 8,                  // So hang cua mang (mac dinh la 8)
    parameter COL = 8                   // So cot cua mang (mac dinh la 8)

    )(

    // --- TIN HIEU DIEU KHIEN CHUNG ---
    input clk,                          // Xung nhip he thong
    input rst,                          // Reset dong bo, tich cuc muc cao
    
    input init,                         // init = 1: Yeu cau cac PE bat dau chu ky tich luy (acc) moi. 
                                        // Chi bat len 1 o chu ky dau tien cua phep tinh.
    input en,                           // en = 1: Kich hoat toan bo mang PE hoat dong. 
                                        // en = 0: Tat hoac dong bang (stall) toan bo mang PE.

    // --- TIN HIEU VALID DAU VAO CHAY THEO HANG ---
    // valid = 1 khi du lieu (a) di vao la hop le. Mang 1 chieu, moi phan tu tuong ung voi 1 hang.
    input valid_in [ROW-1:0],


    // --- DU LIEU DAU VAO TAI CAC CANH CUA MANG (EDGE INPUTS) ---
    // Du lieu ma tran A (ia) bom vao canh TRAI cua mang, di vao cac PE o cot dau tien (j=0)
    input   signed  [7:0]   ia  [ROW-1:0], 
    
    // Du lieu ma tran B (ib) bom vao canh TREN cua mang, di vao cac PE o hang dau tien (i=0)
    input   signed  [7:0]   ib  [COL-1:0],
    

    // --- DU LIEU DAU RA TAI CAC CANH CUA MANG (EDGE OUTPUTS) ---
    // Du lieu ma tran A (oa) tran ra ngoai tu canh PHAI cua mang (tu cac PE o cot cuoi cung)
    output  signed  [7:0]   oa  [ROW-1:0],  
    
    // Du lieu ma tran B (ob) tran ra ngoai tu canh DUOI cua mang (tu cac PE o hang cuoi cung)
    output  signed  [7:0]   ob   [COL-1:0],


    // --- KET QUA DAU RA CUA MANG ---
    // Mang 2 chieu luu giu ket qua MAC (Accumulator) cua tung PE trong mang 8x8.
    // Gia tri nay duoc cap nhat va theo doi o moi chu ky clock.
    output  signed  [31:0]  c    [ROW-1:0][COL-1:0]

);


// ===========================================================================
// KHAI BAO CAC DUONG DAY KET NOI NOI BO (INTERCONNECTIONS)
// ===========================================================================

// Duong day noi tin hieu valid tu PE nay sang PE tiep theo (chay tu Trai sang Phai, cung luc voi du lieu a)
wire inter_valid         [ROW-1:0][COL-1:0];

// Duong day noi du lieu 'a' tu PE nay sang PE tiep theo (chay tu Trai sang Phai)
wire signed  [7:0] in_a  [ROW-1:0][COL-1:0];

// Duong day noi du lieu 'b' tu PE nay sang PE tiep theo (chay tu Tren xuong Duoi)
wire signed  [7:0] in_b  [ROW-1:0][COL-1:0];


// ===========================================================================
// KHOI TAO TIN HIEU INIT TRE (DELAYED INIT) CHO TUNG DUONG CHEO
// ===========================================================================
// Mang luu tin hieu init da qua tre. Trong mang tam thu, tin hieu phai di theo
// dang song (wavefront). PE o vi tri [i][j] se can tin hieu init tre di (i+j) chu ky.
wire [ROW+COL-2:0] init_delay;

initControl #(
            // Do sau cua thanh ghi dich = So hang + So cot - 1 (So luong duong cheo trong mang)
            .DEPTH(ROW+COL-1) 
            )
init_block(
            .clk    (clk),
            .rst    (rst),
            .en     (en),
            .init   (init),
            .initFF (init_delay)        // Xuat ra mang cac tin hieu init da duoc tao tre
            );


// ===========================================================================
// TAO MANG 8x8 CAC PHAN TU XU LY (PE) B?NG VÒNG L?P GENERATE
// ===========================================================================
genvar i, j;

generate

    for ( i=0; i< ROW; i= i+1 ) begin : ROW_
        for ( j=0; j< COL; j= j+1 ) begin : COL_

            PE pe_block(
                    .clk    (clk),
                    .rst    (rst),
                    
                    // Tin hieu init duoc lay tu init_delay dua tren vi tri (i+j) cua PE.
                    // Day la cach tao ra kien truc wavefront (lan truyen theo duong cheo).
                    .init   (init_delay[i+j]),
                    .en     (en),
                    
                    // TIN HIEU VAO VALID: 
                    // Neu la cot dau tien (j=0) -> Lay tu input 'valid_in' ngoai cung.
                    // Nguoc lai -> Lay tu output 'valid_out' cua PE lien truoc o ben trai (j-1).
                    .valid_in(  ( j==0 )        ?   valid_in[i]     :   inter_valid[i][j-1]    ),
                    
                    // DU LIEU VAO A:
                    // Neu la cot dau tien (j=0) -> Lay tu input ma tran 'ia'.
                    // Nguoc lai -> Lay tu output 'a_out' cua PE ben trai (j-1).
                    .a      (   ( j==0 )        ?   ia[i]           :   in_a[i][j-1]    ),
                    
                    // DU LIEU VAO B:
                    // Neu la hang dau tien (i=0) -> Lay tu input ma tran 'ib'.
                    // Nguoc lai -> Lay tu output 'b_out' cua PE ben tren (i-1).
                    .b      (   ( i==0 )        ?   ib[j]           :   in_b[i-1][j]    ),
                    
                    // TIN HIEU RA: Noi vao cac mang wire noi bo de truyen cho cac PE tiep theo
                    .a_out  (   in_a[i][j]    ),
                    .b_out  (   in_b[i][j]    ),
                    .c_out  (   c[i][j]),                  // Trich xuat ket qua accumulator
                    .valid_out( inter_valid[i][j]    )
                );
        
        end
    end    

endgenerate

// (Luu y them: Output canh 'oa' va 'ob' chua duoc assign truc tiep tu mang in_a va in_b trong file nay.
// Thong thuong se can them cau lenh assign oa[i] = in_a[i][COL-1]; va ob[j] = in_b[ROW-1][j]; o day)

endmodule