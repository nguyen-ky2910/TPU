`timescale 1ns / 1ps

// ==============================================================================
// Module: Controller_Tiling (Phien ban 128-bit)
// Chuc nang: Dong vai tro la bo lap lich, quet va phan manh ma tran lon (Tiling).
// No chiu trach nhiem tinh toan dia chi vat ly bat dau cua tung hang (line) trong 
// mot khoi ma tran nho (Tile), sau do ra lenh phat xung kich hoat (dma_start) 
// cho khoi DMA di boc du lieu tu Fake DDR ve.
// ==============================================================================

module Controller_Tiling #(
    parameter addr_width  = 14, // Do rong duong dia chi (14-bit)
    parameter len_width   = 8,  // Do rong thanh ghi quan ly chieu dai burst cua DMA
    parameter MATRIX_SIZE = 64, // Kich thuoc canh cua ma tran lon trong DDR (64x64)
    parameter TILE_SIZE   = 8   // Kich thuoc canh cua ma tran khoi con (Tile 8x8)
)(
    input clk,
    input rst,
    
    // ====== GIAO TIEP DIEU KHIEN TU TOP SYSTEM CONTROLLER ======
    input start_proc,           // Tin hieu kich hoat bat dau toan bo qua trinh quet ma tran
    output reg tiling_done,     // Bo bao da quet hoan tat tat ca cac Tile cua ma tran lon

    // ====== GIAO TIEP CAP LENH CHO KHOI AXI MASTER DMA ======
    output reg                   read_start, // Xung kich hoat len cao 1 cycle de ra lenh cho DMA vao viec
    output reg [addr_width-1:0]  read_addr,  // Dia chi bat dau doc cua hang ma DMA can lay o chu ky nay
    output reg [len_width-1:0]   read_len,   // So luong phan tu trong hang ma DMA can rut
    input                        read_ready  // Tin hieu bao ban/ranh tu khoi DMA truyen ve
);

    // Dia chi bat dau cua Ma tran Kich hoat (Activation Matrix) nam trong Fake DDR
    localparam BASE_A = 14'd4096; 
    
    // Cac thanh ghi quan ly chi so bo dem vong lap (Loop Counters) de quet khoi ma tran
    reg [5:0] tile_row; // Toa do hang hien tai cua Tile trong ma tran lon (Nhay theo buoc 8)
    reg [5:0] tile_col; // Toa do cot hien tai cua Tile trong ma tran lon (Nhay theo buoc 8)
    reg [2:0] line_idx; // Bo dem quan ly chi so hang hien tai ben trong 1 Tile (Quet tu 0 den 7)

    // Thanh ghi luu tru dia chi o nho dau tien cua Tile dang duoc quet (Goc tren cung ben trai cua Tile)
    reg [addr_width-1:0] current_tile_base;

    // Khai bao cac thanh ghi trang thai cua FSM Tiling
    reg [1:0] state;
    localparam IDLE       = 2'b00; // Trang thai cho tin hieu khoi dong tu Top he thong
    localparam CALC_ADDR  = 2'b01; // Trang thai tinh toan dia chi vat ly cho tung dong du lieu
    localparam REQ_LINE   = 2'b10; // Trang thai phat xung yeu cau doc, bat tay voi DMA
    localparam WAIT_LINE  = 2'b11; // Trang thai cho doi DMA hoan thanh nhiem vu boc xep xong hang data

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            // Reset toan bo cac thanh ghi và tin hieu ngo ra ve trang thai khoi tao he thong
            state             <= IDLE;
            tiling_done       <= 1'b0;
            read_start        <= 1'b0;
            read_addr         <= 0;
            read_len          <= 0;
            tile_row          <= 0;
            tile_col          <= 0;
            line_idx          <= 0;
            current_tile_base <= BASE_A; // Mac dinh tro ve vach xuat phat cua Ma tran A
        end else begin
            // Mac dinh xoa cac tin hieu xung o dau moi chu ky clock de tranh bi giu muc cao lien tuc
            read_start  <= 1'b0;
            tiling_done <= 1'b0;

            case (state)
                IDLE: begin
                    // Cho tin hieu cho phep bat dau tu Top System Controller
                    if (start_proc) begin
                        tile_row          <= 0;
                        tile_col          <= 0;
                        line_idx          <= 0;
                        current_tile_base <= BASE_A; // Bat dau quet tu vung nho ma tran Activation
                        state             <= CALC_ADDR;
                    end
                end

                CALC_ADDR: begin
                    // DA SUA: Dich phai 4 bit (>> 4) tuong duong chia cho 16. 
                    // Do 1 word hien tai la 128-bit (chua duoc 16 phan tu).
                    read_addr <= (current_tile_base + (line_idx * MATRIX_SIZE)) >> 4; 
                    
                    // DA SUA: 1 nh?p Burst (128-bit) là húp tr?n 16 ph?n t?, d? d? cho 8 ph?n t? c?a 1 hàng.
                    read_len  <= 1; 
                    
                    state    <= REQ_LINE;  // Chuyen sang phat xung bat tay
                end

                REQ_LINE: begin
                    // Kiem tra xem khoi DMA co dang ranh roi de nhan viec hay khong
                    if (read_ready) begin
                        read_start <= 1'b1;        // Phat xung cao 1 chu ky de bat bat dong bo khoi dong DMA
                        state      <= WAIT_LINE;   // Chuyen sang trang thai nam cho DMA lam viec
                    end
                end

                WAIT_LINE: begin
                    // Doi cho den khi DMA bao da lam xong va ranh roi tro lai (dma_ready len 1 va dma_start da ha ve 0)
                    if (read_ready && !read_start) begin
                        // Kiem tra xem da hoan tat viec nap du 8 hang cua Tile hien tai hay chua
                        if (line_idx == TILE_SIZE - 1) begin
                            line_idx <= 0; // Neu da du 8 hang -> Reset bo dem hang ve 0 de chuan bi cho Tile moi
                            
                            // Tien hanh dich chuyen toa do quet sang khoi Tile tiep theo (Theo kieu Row-Major tung khoi)
                            if (tile_col == MATRIX_SIZE - TILE_SIZE) begin
                                // Neu cot hien tai da dat den ria ben phai cua ma tran lon -> Can xuong dong Tile moi
                                tile_col <= 0; // Reset toa do cot ve lai vi tri ben trai cung
                                
                                if (tile_row == MATRIX_SIZE - TILE_SIZE) begin
                                    // Neu hang hien tai cung da cham day ma tran lon -> Da hoan thanh quet toan bo ma tran
                                    tiling_done <= 1'b1;  // Phat xung báo tin hoan tat len cho Top he thong
                                    state       <= IDLE;  // Quay tro ve trang thai cho lenh moi
                                end else begin
                                    // Dich chuyen xuong khoi Tile o dong tiep theo
                                    tile_row          <= tile_row + TILE_SIZE;
                                    // Tinh toan lai dia chi goc vat ly moi cho Tile dau tien cua dong moi nay
                                    current_tile_base <= BASE_A + ((tile_row + TILE_SIZE) * MATRIX_SIZE);
                                    state             <= CALC_ADDR; // Quay lai pha tinh dia chi hang 0 cua Tile moi
                                end
                            end else begin
                                // Neu chua den bien phai, dich toa do cot sang phai de den Tile tiep theo tren cung mot hang
                                tile_col          <= tile_col + TILE_SIZE;
                                // Dia chi goc moi don gian chi can cong don them do rong cua Tile (Bang 8)
                                current_tile_base <= current_tile_base + TILE_SIZE;
                                state             <= CALC_ADDR; // Quay lai pha tinh dia chi hang 0 cua Tile phai
                            end
                        end else begin
                            // Neu chua du 8 hang cua Tile, tang chi so hang tiep theo len 1
                            line_idx <= line_idx + 1;
                            state    <= CALC_ADDR; // Quay lai lap tuc de tinh dia chi cho hang tiep theo trong Tile
                        end
                    end
                end
                
                // Bao ve may trang thai khoi hien tuong ket logic do nhieu ngoai canh (Lat bit).
                // Default tu dong ep FSM ve IDLE de khoi phuc he thong chu khong lam treo toan mach (Deadlock).
                default: state <= IDLE;
            endcase
        end
    end
endmodule