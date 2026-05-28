`timescale 1ns / 1ps

// ==============================================================================
// KHOI TOP MINI TPU HOAN THIEN (Da tich hop ca Kenh Doc va Kenh Ghi)
// ==============================================================================

module Top_Mini_TPU (
    input clk,
    input rst,
    input start_system // Nut nhan kich hoat he thong
);

    // --- Cac tham so he thong ---
    parameter DATA_W    = 8;
    parameter ADDR_W    = 14;
    parameter BURST_W   = 8;
    parameter TILE_SIZE = 8; // Khop voi hinh anh 8 PE cua nhom PentaCore

    // ==========================================================================
    // KHAI BAO DAY NOI (WIRES) TREN BO MACH CHU
    // ==========================================================================
    
    // Tiling <-> DMA Doc
    wire [ADDR_W-1:0]  dma_addr_wire;
    wire [BURST_W-1:0] dma_len_wire;
    wire dma_start_wire;
    wire dma_ready_wire;
    wire tiling_done_wire;

    // DMA Doc <-> AXI Slave (Kenh R)
    wire req_valid_R, req_ready_R;
    wire [ADDR_W-1:0]  req_addr_R;
    wire [BURST_W-1:0] req_len_R;
    wire data_valid_R, data_read_R, data_last_R;
    wire [DATA_W-1:0]  data_R_bus;

    // DMA Ghi <-> AXI Slave (Kenh W)
    wire req_valid_W, req_ready_W;
    wire [ADDR_W-1:0]  req_addr_W;
    wire [BURST_W-1:0] req_len_W;
    wire data_valid_W, data_ready_W, write_done_W;
    wire [DATA_W-1:0]  data_W_bus;

    // AXI Slave <-> Bo nho RAM (FDDR vat ly)
    wire [ADDR_W-1:0] w_ram_raddr, w_ram_waddr;
    wire [DATA_W-1:0] w_ram_rdata, w_ram_wdata;
    wire              w_ram_wen;

    // DMA Doc <-> PingPong Buffer
    wire m_valid_wire;
    wire [DATA_W-1:0] m_data_wire;
    wire [2:0]        m_line_cnt_wire; // 3-bit de dem tu 0-7

    // PingPong <-> Scheduler
    wire [2:0] sched_raddr_wire;
    wire       compute_done_wire;

    // PingPong <-> Skew Pipeline
    wire [DATA_W-1:0] pp_data [0:7];

    // Skew Pipeline <-> Tile.v
    wire [DATA_W-1:0] skewed_data [0:7];

    // Output Buffer <-> DMA Ghi
    wire out_valid_wire, out_ready_wire;
    wire [DATA_W-1:0] out_data_wire;

    // Tiling <-> DMA Ghi
    wire write_start_wire;
    wire [ADDR_W-1:0] write_addr_wire;
    wire [BURST_W-1:0] write_len_wire;
    wire write_ready_wire;

    // --- Logic Dieu khien Top-Level ---
    reg swap_reg;
    reg start_compute_reg;
    
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            swap_reg          <= 1'b0;
            start_compute_reg <= 1'b0;
        end else begin
            if (dma_start_wire && dma_ready_wire) begin
                start_compute_reg <= 1'b1; 
            end
            if (compute_done_wire) begin
                swap_reg <= ~swap_reg; 
            end
        end
    end

    // TAM THOI: Top se tu dong phat lenh ghi khi tinh toan xong 1 Tile.
    // Sau nay ong se mang logic BASE_C nay tich hop vao chung trong Controller_Tiling nhe.
    assign write_addr_wire  = 14'd8192; // Dia chi BASE_C
    assign write_len_wire   = TILE_SIZE; // Ghi 8 phan tu
    assign write_start_wire = compute_done_wire; // Kich hoat chiec xe Ghi ngay khi tinh xong


    // ========================================================
    // 1. KHOI DIEU KHIEN QUET MA TRAN (CONTROLLER TILING)
    // ========================================================
    Controller_Tiling #(
        .addr_width(ADDR_W), .len_width(BURST_W), .MATRIX_SIZE(64), .TILE_SIZE(TILE_SIZE)
    ) U_TILING (
        .clk(clk), .rst(rst),
        .start_proc(start_system),
        .tiling_done(tiling_done_wire),
        .dma_start(dma_start_wire),
        .dma_addr(dma_addr_wire),
        .dma_len(dma_len_wire),
        .dma_ready(dma_ready_wire)
    );

    // ========================================================
    // 2. KHOI DOC DU LIEU (AXI MASTER READ) - DA DOI TEN MODULE
    // ========================================================
    AXI_Master_Read #(
        .data_width(DATA_W), .addr_width(ADDR_W), .len_width(BURST_W)
    ) U_READ_DMA (
        .clk(clk), .rst(rst),
        .dma_start(dma_start_wire), .dma_addr(dma_addr_wire), .dma_len(dma_len_wire), .dma_ready(dma_ready_wire),
        .req_valid_R(req_valid_R), .req_ready_R(req_ready_R), .req_add_R(req_addr_R), .req_numberBurst_R(req_len_R),
        .data_valid_R(data_valid_R), .data_read_R(data_read_R), .data_R(data_R_bus), .data_last_R(data_last_R),
        .m_valid(m_valid_wire), .m_data(m_data_wire), .m_line_cnt(m_line_cnt_wire)
    );

    // ========================================================
    // 3. KHOI GHI DU LIEU (AXI MASTER WRITE) - DA DOI TEN MODULE
    // ========================================================
    AXI_Master_Write #(
        .data_width(DATA_W), .addr_width(ADDR_W), .len_width(BURST_W)
    ) U_WRITE_DMA (
        .clk(clk), .rst(rst),
        // Giao tiep Tiling
        .write_start(write_start_wire), .write_addr(write_addr_wire), .write_len(write_len_wire), .write_ready(write_ready_wire),
        // Giao tiep Output Buffer
        .out_valid(out_valid_wire), .out_ready(out_ready_wire), .out_data(out_data_wire),
        // Giao tiep Slave
        .req_valid_W(req_valid_W), .req_ready_W(req_ready_W), .req_add_W(req_addr_W), .req_numberBurst_W(req_len_W),
        .data_valid_W(data_valid_W), .data_ready_W(data_ready_W), .data_W(data_W_bus), .write_done_W(write_done_W)
    );

    // ========================================================
    // 4. KHOI TIEP TAN GIAO THUC (AXI SLAVE)
    // ========================================================
    AXI_Slave #(
        .latency_R(20), .latency_W(5), 
        .data_width(DATA_W), .addr_width(ADDR_W), .len_width(BURST_W)
    ) U_AXI_SLAVE (
        .clk(clk), .rst(rst),
        // Noi vao xe cho hang toi (READ DMA)
        .req_valid_R(req_valid_R), .req_ready_R(req_ready_R), .req_add_R(req_addr_R), .req_numberBurst_R(req_len_R),
        .data_ready_R(data_read_R), .data_valid_R(data_valid_R), .data_R(data_R_bus), .data_last_R(data_last_R),
        
        // Noi vao xe cho thanh pham di (WRITE DMA)
        .req_valid_W(req_valid_W), .req_ready_W(req_ready_W), .req_add_W(req_addr_W), .req_numberBurst_W(req_len_W),
        .data_valid_W(data_valid_W), .data_ready_W(data_ready_W), .data_W(data_W_bus), .write_done_W(write_done_W),
        
        // Noi xuong RAM vat ly
        .ram_raddr(w_ram_raddr), .ram_rdata(w_ram_rdata),
        .ram_wen(w_ram_wen), .ram_waddr(w_ram_waddr), .ram_wdata(w_ram_wdata)
    );

    // ========================================================
    // 5. KHOI MANG RAM VAT LY (FDDR MEMORY CORE)
    // ========================================================
    FDDR #(
        .data_width(DATA_W), .addr_width(ADDR_W), .memory_size(12288)
    ) U_MEMORY_CORE (
        .clk(clk),
        .ram_raddr(w_ram_raddr), .ram_rdata(w_ram_rdata),
        .ram_wen(w_ram_wen), .ram_waddr(w_ram_waddr), .ram_wdata(w_ram_wdata)
    );

    // ========================================================
    // 6. KHOI DEM PING-PONG (8 BANKS)
    // ========================================================
    PingPong_Buffer_System #(
        .data_width(DATA_W), .TILE_SIZE(TILE_SIZE)
    ) U_BUFFER (
        .clk(clk), .rst(rst),
        .pingpong_swap(swap_reg),
        .dma_valid(m_valid_wire), .dma_data(m_data_wire), .dma_line_cnt(m_line_cnt_wire),
        .sched_raddr(sched_raddr_wire),
        .read_data_0(pp_data[0]), .read_data_1(pp_data[1]), .read_data_2(pp_data[2]), .read_data_3(pp_data[3]),
        .read_data_4(pp_data[4]), .read_data_5(pp_data[5]), .read_data_6(pp_data[6]), .read_data_7(pp_data[7])
    );

    // ========================================================
    // 7. KHOI LAP LICH DOC BRAM (ADDRESS SCHEDULER)
    // ========================================================
    Address_Scheduler #(
        .TILE_SIZE(TILE_SIZE)
    ) U_SCHEDULER (
        .clk(clk), .rst(rst),
        .start_compute(start_compute_reg),
        .sched_raddr(sched_raddr_wire),
        .compute_done(compute_done_wire)
    );

    // ========================================================
    // 8. KHOI LAM LECH NHIP (SKEW PIPELINE)
    // ========================================================
    Skew_Pipeline #(
        .DATA_W(DATA_W)
    ) U_SKEW (
        .clk(clk), .rst(rst),
        .in_data_0(pp_data[0]), .in_data_1(pp_data[1]), .in_data_2(pp_data[2]), .in_data_3(pp_data[3]),
        .in_data_4(pp_data[4]), .in_data_5(pp_data[5]), .in_data_6(pp_data[6]), .in_data_7(pp_data[7]),
        .out_data_0(skewed_data[0]), .out_data_1(skewed_data[1]), .out_data_2(skewed_data[2]), .out_data_3(skewed_data[3]),
        .out_data_4(skewed_data[4]), .out_data_5(skewed_data[5]), .out_data_6(skewed_data[6]), .out_data_7(skewed_data[7])
    );

    // ========================================================
    // 9. KHOI LÕI TÍNH TOÁN (SYSTOLIC ARRAY)
    // ========================================================
    Tile U_SYSTOLIC_ARRAY (
        .clk(clk),
        .rst(rst),
        .in_act_0(skewed_data[0]), .in_act_1(skewed_data[1]), .in_act_2(skewed_data[2]), .in_act_3(skewed_data[3]),
        .in_act_4(skewed_data[4]), .in_act_5(skewed_data[5]), .in_act_6(skewed_data[6]), .in_act_7(skewed_data[7])
    );

endmodule