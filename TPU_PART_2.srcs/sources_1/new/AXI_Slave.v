`timescale 1ns / 1ps

// ==============================================================================
// Module: AXI_Slave (Giao thuc dieu khien - Phien ban 128-bit)
// Chuc nang: Dong vai tro la le tan (Controller). Thuc hien thu tuc bat tay
// AXI Valid/Ready voi Master, tinh toan do tre, roi phat tin hieu xuong 
// de doc/ghi vao bo nho RAM (FDDR) ben duoi.
// ==============================================================================

module AXI_Slave #(
    parameter latency_R   = 20,       // Do tre doc (Dem so chu ky clock)
    parameter latency_W   = 5,        // Do tre ghi (Su dung khi them trang thai WAIT_W neu can)
    parameter data_width  = 128,      // DA SUA: Mo rong tu 8-bit len 128-bit
    parameter addr_width  = 14,       // Do rong dia chi (14-bit)
    parameter len_width   = 8         // Do rong thanh ghi chieu dai burst
)(
    input clk, 
    input rst,

    // =======================================================
    // 1. CONG GIAO TIEP VOI AXI MASTER (Ben ngoai)
    // =======================================================
    // --- Kenh Doc (Read Channel) ---
    input                         req_valid_R,       // Master yeu cau doc
    output reg                    req_ready_R,       // Slave bao da san sang nhan lenh doc
    input [addr_width-1:0]        req_add_R,         // Dia chi Master muon doc
    input [len_width-1:0]         req_numberBurst_R, // So luong phan tu Master muon doc

    input                         data_ready_R,      // Master bao san sang hung data
    output reg                    data_valid_R,      // Slave bao co data ngon tren bus
    output reg [data_width-1:0]   data_R,            // Bus truyen data sang Master
    output reg                    data_last_R,       // Bao hieu phan tu cuoi cung cua burst

    // --- Kenh Ghi (Write Channel) ---
    input                         req_valid_W,       // Master yeu cau ghi
    output reg                    req_ready_W,       // Slave bao da san sang nhan lenh ghi
    input [addr_width-1:0]        req_add_W,         // Dia chi Master muon ghi vao
    input [len_width-1:0]         req_numberBurst_W, // So luong phan tu Master se ghi

    input                         data_valid_W,      // Master bao data tren bus dang hop le
    output reg                    data_ready_W,      // Slave bao san sang mo cong de ghi data vao
    input [data_width-1:0]        data_W,            // Bus truyen data tu Master sang
    output reg                    write_done_W,      // Phat xung bao da ghi xong toan bo goi

    // =======================================================
    // 2. CONG GIAO TIEP VOI BO NHO VAT LY (FDDR ben trong)
    // =======================================================
    // Giao tiep Doc tu RAM
    output wire [addr_width-1:0]  ram_raddr, // Dia chi gui xuong RAM
    input  wire [data_width-1:0]  ram_rdata, // Du lieu RAM tra ve lap tuc

    // Giao tiep Ghi vao RAM
    output wire                   ram_wen,   // Xung cho phep RAM ghi data
    output wire [addr_width-1:0]  ram_waddr, // Dia chi ghi gui xuong RAM
    output wire [data_width-1:0]  ram_wdata  // Du lieu can ghi gui xuong RAM
);

    // =======================================================
    // MAY TRANG THAI KENH DOC (READ FSM)
    // =======================================================
    reg [addr_width-1:0] addr_R;          // Thanh ghi luu dia chi bat dau doc
    reg [len_width-1:0]  numberBurst_R;   // Thanh ghi luu tong so phan tu can doc
    reg [len_width-1:0]  burst_cnt_R;     // Bo dem so phan tu da truyen thanh cong
    reg [7:0]            latency_cnt_R;   // Bo dem mo phong do tre (latency)

    reg [1:0] state_R;
    localparam IDLE_R  = 2'b00; // Trang thai ranh, cho lenh doc
    localparam WAIT_R  = 2'b01; // Trang thai doi do tre mo phong cua RAM
    localparam TRANS_R = 2'b10; // Trang thai truyen data len bus cho Master

    always @(posedge clk or posedge rst) begin
        if(rst) begin
            state_R       <= IDLE_R;
            addr_R        <= 0;
            numberBurst_R <= 0;
            burst_cnt_R   <= 0;
            latency_cnt_R <= 0;
            req_ready_R   <= 1'b1; 
            data_valid_R  <= 1'b0;
            data_R        <= {data_width{1'b0}};
            data_last_R   <= 1'b0;
        end 
        else begin
            data_last_R <= 1'b0; // Mac dinh xoa co bao phan tu cuoi

            case(state_R)
                IDLE_R: begin
                    req_ready_R  <= 1'b1; 
                    data_valid_R <= 1'b0; 
                    
                    // Bat tay nhan lenh doc tu Master
                    if(req_ready_R && req_valid_R) begin
                        req_ready_R   <= 1'b0;              
                        addr_R        <= req_add_R;         
                        numberBurst_R <= req_numberBurst_R; 
                        burst_cnt_R   <= 0;                 
                        latency_cnt_R <= 0;                 
                        state_R       <= WAIT_R;            
                    end
                end       

                WAIT_R: begin
                    // Dem den khi du do tre latency_R thi lay data ra
                    if(latency_cnt_R == latency_R-1) begin
                        // Lay du lieu hien tai tu cong doc cua RAM dua ra bus
                        data_R        <= ram_rdata; 
                        data_valid_R  <= 1'b1;        
                        state_R       <= TRANS_R;     
                        burst_cnt_R   <= 1;           
                    end
                    else begin
                        latency_cnt_R <= latency_cnt_R + 1; 
                    end
                end

                TRANS_R: begin
                    // Bat tay truyen du lieu: Valid tu Slave va Ready tu Master
                    if(data_valid_R && data_ready_R) begin 
                        if(burst_cnt_R == numberBurst_R) begin
                            data_last_R   <= 1'b1; // Phat co last bao hieu ket thuc
                            data_valid_R  <= 1'b0; 
                            req_ready_R   <= 1'b1; 
                            state_R       <= IDLE_R; 
                        end                
                        else begin
                            // Cap nhat data moi tu cong RAM vao thanh ghi de Master lay o chu ky sau
                            data_R        <= ram_rdata;
                            burst_cnt_R   <= burst_cnt_R + 1; 
                        end
                    end
                end

                default: state_R <= IDLE_R;
            endcase
        end
    end


    // =======================================================
    // MAY TRANG THAI KENH GHI (WRITE FSM)
    // =======================================================
    reg [addr_width-1:0] addr_W;          // Thanh ghi luu dia chi bat dau ghi
    reg [len_width-1:0]  numberBurst_W;   // Thanh ghi luu so luong phan tu se ghi
    reg [len_width-1:0]  burst_cnt_W;     // Bo dem so phan tu da ghi thanh cong

    // KHAI BAO state_W O DAY (De ti nua duoi lenh assign co the xai ma khong bi loi)
    reg [1:0] state_W;
    localparam IDLE_W  = 2'b00; // Trang thai ranh, cho lenh ghi
    localparam TRANS_W = 2'b01; // Trang thai mo cong de nhan data tu Master va ghi vao RAM
    localparam RESP_W  = 2'b10; // Trang thai phan hoi xac nhan da ghi xong

    always @(posedge clk or posedge rst) begin
        if(rst) begin
            state_W       <= IDLE_W;
            addr_W        <= 0;
            numberBurst_W <= 0;
            burst_cnt_W   <= 0;
            req_ready_W   <= 1'b1;
            data_ready_W  <= 1'b0;
            write_done_W  <= 1'b0;
        end
        else begin
            write_done_W <= 1'b0;

            case(state_W)
                IDLE_W: begin
                    req_ready_W  <= 1'b1; 
                    data_ready_W <= 1'b0; 

                    // Bat tay nhan lenh ghi tu Master
                    if(req_ready_W && req_valid_W) begin
                        req_ready_W   <= 1'b0;              
                        data_ready_W  <= 1'b1;              
                        addr_W        <= req_add_W;         
                        numberBurst_W <= req_numberBurst_W; 
                        burst_cnt_W   <= 0;                 
                        state_W       <= TRANS_W;           
                    end
                end

                TRANS_W: begin
                    // Khi bat tay nhan data thanh cong, mach assign ben duoi se tu dong kich hoat ram_wen
                    // O khoi always nay chi can xu ly logic tang bo dem va kiem tra ket thuc
                    if(data_valid_W && data_ready_W) begin
                        if(burst_cnt_W == numberBurst_W - 1) begin
                            data_ready_W <= 1'b0;    
                            state_W      <= RESP_W;  
                        end
                        else begin
                            burst_cnt_W <= burst_cnt_W + 1; 
                        end
                    end
                end

                RESP_W: begin
                    write_done_W <= 1'b1; // Phat xung xac nhan hoan tat ghi
                    req_ready_W  <= 1'b1; // Mo khoa tro lai de nhan lenh moi
                    state_W      <= IDLE_W; 
                end

                default: state_W <= IDLE_W;
            endcase
        end
    end

    // =======================================================
    // LOGIC KET NOI XUONG RAM VAT LY (DA DUOC MANG XUONG DAY)
    // =======================================================
    // Dat o day de dam bao tat ca cac bien addr_R, burst_cnt_R, addr_W, state_W... 
    // deu DA DUOC KHAI BAO (reg) truoc khi su dung de gan (assign).
    // Giai quyet dut diem canh bao "used before its declaration" cua Vivado.
    
    // Tinh toan dia chi doc/ghi bang cach lay Dia chi Goc + Bo dem phan tu
    assign ram_raddr = addr_R + burst_cnt_R;
    assign ram_waddr = addr_W + burst_cnt_W;
    
    // Data can ghi duoc noi thang tu bus ngoai vao bus cua RAM
    assign ram_wdata = data_W;
    
    // Phat xung cho phep RAM ghi (Write Enable) chi khi:
    // 1. FSM dang o dung trang thai nhan data (TRANS_W)
    // 2. Master dang bom data hople (data_valid_W == 1)
    // 3. Slave dang mo cong don nhan (data_ready_W == 1)
    assign ram_wen   = (state_W == TRANS_W) && data_valid_W && data_ready_W;

endmodule