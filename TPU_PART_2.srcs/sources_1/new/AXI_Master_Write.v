`timescale 1ns / 1ps

// ==============================================================================
// Module: AXI_Master_Write (Phien ban 128-bit)
// Chuc nang: Dong vai tro la chiec "xe cho hang" (Write Master).
// No nhan lenh tu bo chi huy (Tiling/Scheduler), sau do den gap Output Buffer 
// de lay ket qua tinh toan, va lam thu tuc bat tay AXI de day vao AXI Slave.
// ==============================================================================

module AXI_Master_Write #(
    parameter data_width = 128, // DA SUA: Mo rong tu 8-bit len 128-bit
    parameter addr_width = 14,  // Do rong dia chi (14-bit)
    parameter len_width  = 8    // Do rong thanh ghi quan ly chieu dai burst
)(
    input clk,
    input rst,

    // ====== 1. GIAO TIEP VOI B? CH? HUY (CONTROLLER TILING) ======
    input                       write_start,  // Xung kich hoat bat dau ghi
    input [addr_width-1:0]      write_addr,   // Dia chi Ma tran Ket qua (BASE_C)
    input [len_width-1:0]       write_len,    // So luong phan tu can ghi (Hien tai la 4 nhip voi bus 128-bit)
    output reg                  write_ready,  // Bao cho Tiling biet DMA dang ranh/ban

    // ====== 2. GIAO TIEP VOI OUTPUT BUFFER (Noi hung data tu m?ng PE) ======
    input                       out_valid,    // Buffer bao: Co data ket qua san sang roi
    output wire                 out_ready,    // DMA bao: Mo cong roi, bom data sang di
    input [data_width-1:0]      out_data,     // Du lieu ket qua tu Buffer sang (128-bit)

    // ====== 3. GIAO TIEP KENH GHI (WRITE CHANNEL) VOI AXI SLAVE ======
    // --- Pha Request (Xin dia chi) ---
    output reg                  req_valid_W,  // DMA phat co xin ghi
    input                       req_ready_W,  // Slave cho phep ghi
    output reg [addr_width-1:0] req_add_W,    // Day dia chi can ghi sang Slave
    output reg [len_width-1:0]  req_numberBurst_W, // Day so luong can ghi sang Slave

    // --- Pha Stream Data (Truyen du lieu) ---
    output wire                 data_valid_W, // DMA day co valid cua data sang Slave
    input                       data_ready_W, // Slave bao san sang nhung data
    output wire [data_width-1:0] data_W,      // Du lieu can ghi (128-bit)
    
    // --- Pha Response (Xac nhan) ---
    input                       write_done_W  // Slave xac nhan da luu vao RAM an toan
);

    // =======================================================
    // MAY TRANG THAI KENH GHI (WRITE MASTER FSM)
    // =======================================================
    reg [1:0] state;
    localparam IDLE       = 2'b00; // Trang thai cho lenh tu Tiling
    localparam REQ_ADDR   = 2'b01; // Xin phep Slave cho ghi dia chi
    localparam WRITE_DATA = 2'b10; // Bom luong du lieu tu Buffer vao Slave
    localparam WAIT_RESP  = 2'b11; // Cho Slave xac nhan hoan tat

    // =======================================================
    // LOGIC STREAM XUYÊN TH?U (COMBINATIONAL PASSTHROUGH)
    // =======================================================
    // De dat toc do cao nhat va khong bi tre nhip clock nao, o trang thai WRITE_DATA,
    // DMA se noi thang day tin hieu giua Output Buffer va AXI Slave.
    // DMA luc nay chi dung ngoai lam "trong tai" quan ly luong chuyen data.
    
    assign data_valid_W = (state == WRITE_DATA) ? out_valid : 1'b0;
    assign out_ready    = (state == WRITE_DATA) ? data_ready_W : 1'b0;
    assign data_W       = out_data; // Data noi truc tiep xuyen qua DMA

    // =======================================================
    // KHOI CHUYEN TRANG THAI (SEQUENTIAL LOGIC)
    // =======================================================
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state             <= IDLE;
            write_ready       <= 1'b1;
            req_valid_W       <= 1'b0;
            req_add_W         <= 0;
            req_numberBurst_W <= 0;
        end else begin
            case (state)
                // ----------------------------------------------------
                IDLE: begin
                    write_ready <= 1'b1; // Luon san sang nhan viec
                    
                    if (write_start) begin
                        write_ready       <= 1'b0; // Khoa lai bao ban
                        req_valid_W       <= 1'b1; // Phat lenh xin ghi
                        req_add_W         <= write_addr;
                        req_numberBurst_W <= write_len;
                        state             <= REQ_ADDR;
                    end
                end

                // ----------------------------------------------------
                REQ_ADDR: begin
                    // Cho tiep tan cua AXI Slave (req_ready_W) gat dau xac nhan dia chi
                    if (req_valid_W && req_ready_W) begin
                        req_valid_W <= 1'b0; // Xin xong thi ha co xuong
                        state       <= WRITE_DATA;
                    end
                end

                // ----------------------------------------------------
                WRITE_DATA: begin
                    // O trang thai nay, mach assign ben tren se tu dong hoat dong.
                    // out_valid, out_ready, data_valid_W, data_ready_W se tu bat tay nhau.
                    // FSM cua chung ta chi can nam ngoi cho tin hieu hoan tat tu Slave.
                    
                    if (write_done_W) begin
                        // Khi Slave bao da ghi du burst va luu RAM an toan
                        state <= IDLE; // Tro ve ranh roi de don lenh moi
                    end
                end

                // ----------------------------------------------------
                // Default ep FSM ve trang thai an toan (IDLE) neu bi loi nhi?u l?t bit
                default: state <= IDLE;
            endcase
        end
    end

endmodule