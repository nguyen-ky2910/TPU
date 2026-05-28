`timescale 1ns / 1ps

// ==============================================================================
// Module: AXI_Master_Read (Phien ban 128-bit)
// Chuc nang: Dong vai tro la khoi chu dong (Master) dieu khien luong nap du lieu.
// No nhan lenh tu khoi Tiling, thuc hien dung thu tuc bat tay (Handshaking) cua
// giao thuc AXI de rut tung hang du lieu tu Fake DDR ve, sau do dong goi kem theo
// tin hieu dinh huong dong (m_line_cnt) de ban giao cho Ping-Pong BRAM Buffer.
// ==============================================================================

module AXI_Master_Read #(
    parameter data_width = 128, // DA SUA: Mo rong tu 8-bit len 128-bit
    parameter addr_width = 14,  // Do rong duong dia chi (14-bit)
    parameter len_width  = 8    // Do rong thanh ghi quan ly chieu dai burst
)(
    input clk,
    input rst,

    // ====== GIAO TIEP NHAN LENH TU CONTROLLER TILING ======
    input                     read_start, // Tin hieu xung kich hoat tu khoi Tiling (Start strobe)
    input [addr_width-1:0]    read_addr,  // Dia chi vat ly bat dau doc do Tiling tinh toan va cap toi
    input [len_width-1:0]     read_len,   // Chieu dai burst 
    output reg                read_ready, // DMA bao nguoc lai cho Tiling biet no dang ranh/ban

    // ====== GIAO TIEP VOI KENH DOC (READ CHANNEL) CUA FAKE DDR ======
    output reg                  req_valid_R,       // Master phat tin hieu doi doc (Address Valid)
    input                       req_ready_R,       // Slave (DDR) bao da nhan duoc dia chi thanh cong (Address Ready)
    output reg [addr_width-1:0] req_add_R,         // Dia chi doc day len bus gui sang DDR
    output reg [len_width-1:0]  req_numberBurst_R, // Chieu dai burst day len bus gui sang DDR

    input                       data_valid_R,      // DDR bao du lieu truyen len bus dang hop le (Data Valid)
    output reg                  data_ready_R,      // Master bao da san sang mo cong de nhan data (Data Ready)
    input [data_width-1:0]      data_R,            // Bus du lieu nhan ve tu mang RAM cua DDR
    input                       data_last_R,       // DDR bao day la phan tu cuoi cung cua dot truyen (Burst Last)

    // ====== GIAO TIEP DAY LUONG DATA SANG PING-PONG BUFFER (DISPATCHER) ======
    output reg                    m_valid,    // Bao cho khoi Buffer biet du lieu xuat ra hien tai la hop le
    output reg [data_width-1:0]   m_data,     // Du lieu ma tran thuc te chuyen tiep sang cho Buffer
    output reg [2:0]              m_line_cnt  // Bo dem 3-bit (0->7) de Dispatcher biet data thuoc hang nao ma chon Bank BRAM
);

    // Khai bao cac thanh ghi trang thai cho FSM dieu khien Master AXI
    reg [1:0] state;
    localparam IDLE  = 2'b00; // Trang thai cho: Ranh roi, doi Tiling ra lenh
    localparam REQ   = 2'b01; // Trang thai Request: Gui va bat tay dia chi voi DDR
    localparam STRM  = 2'b10; // Trang thai Stream: Nhan va chuyen tiep luong data ve BRAM

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            // Reset toan bo cac thanh ghi và tin hieu ngo ra ve mat dinh ban dau
            state             <= IDLE;
            read_ready        <= 1'b1; // Khoi dong len thit thiet lap ranh roi luon
            req_valid_R       <= 1'b0;
            req_add_R         <= 0;
            req_numberBurst_R <= 0;
            data_ready_R      <= 1'b0;
            m_valid           <= 1'b0;
            m_data            <= 0;
            m_line_cnt        <= 0; // Bat dau don data tu hang so 0
        end else begin
            // Mac dinh xoa co m_valid o moi dau chu ky clock.
            // Chiec co nay chi duoc phep len 1 khi dang o trang thai STRM va thuc hien bat tay thanh cong.
            // Lam vay de dam bao BRAM ngoai chi ghi nhan data dung 1 lan, khong bi ghi trung rác.
            m_valid <= 1'b0;

            case (state)
                IDLE: begin
                    read_ready   <= 1'b1; // Luon thiet lap san sang o trang thai IDLE
                    data_ready_R <= 1'b0; // Chua cho phep nhan data stream
                    
                    // Kiem tra tin hieu ra lenh tu khoi Tiling
                    if (read_start) begin
                        read_ready        <= 1'b0;       // Keo Ready xuong 0 de bao ban voi Tiling
                        req_valid_R       <= 1'b1;       // Nang Valid cua pha lenh len de bat tay voi DDR
                        req_add_R         <= read_addr;  // Day dia chi doc tu Tiling ra bus lenh
                        req_numberBurst_R <= read_len;   // Day do dai burst ra bus lenh
                        state             <= REQ;        // Nhay sang trang thai bat tay thong so
                    end
                end

                REQ: begin
                    // Cho cho den khi pha lenh bat tay thanh cong (Master phat Valid va DDR tra ve Ready)
                    if (req_valid_R && req_ready_R) begin
                        req_valid_R  <= 1'b0; // Bat tay xong thi ha Valid lenh xuong ngay
                        data_ready_R <= 1'b1; // Nang Ready cua pha data len de san sang mo tui hung luong data tu DDR
                        state        <= STRM; // Chuyen sang trang thai don luong du lieu (Stream Stage)
                    end
                end

                STRM: begin
                    // Bat tay tung phan tu (Beat): Khi DDR co data hople (Valid) va Master dang mo cua cho nhan (Ready)
                    if (data_valid_R && data_ready_R) begin
                        m_valid <= 1'b1;   // Nang co bao cho khoi Buffer phia sau biet chu ky nay co data ngon
                        m_data  <= data_R; // Chuyen tiep data nhan tu DDR sang thong qua m_data
                        
                        // Kiem tra xem DDR co phat tin hieu bao day la phan tu cuoi cung cua hang chua
                        if (data_last_R) begin
                            data_ready_R <= 1'b0; // Da lay du phan tu cuoi thi dong cua nhan luon
                            read_ready   <= 1'b1; // Giai phong DMA tro lai ranh roi de báo ve cho khoi Tiling
                            state        <= IDLE; // Quay tro ve IDLE doi chu ky/lenh quet tiep theo
                            
                            // Logic dieu huong chon Bank cho khoi Ping-Pong dua tren m_line_cnt:
                            if (m_line_cnt == 3'b111)
                                m_line_cnt <= 0;
                            else
                                m_line_cnt <= m_line_cnt + 1;
                        end
                    end
                end
                
                // Phong thu truong hop chip bi nhieu dien tu gay lat bit trang thai ngoai y muon,
                // default se tu dong da FSM ve IDLE an toan de he thong tu khoi phuc ma khong bi treo (Deadlock).
                default: state <= IDLE;
            endcase
        end
    end
endmodule