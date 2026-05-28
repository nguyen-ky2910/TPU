`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Testbench cho module FDDR
//////////////////////////////////////////////////////////////////////////////////

module tb_FDDR();

    // ---------------------------------------------
    // Parameters (Có th? ghi ?è ?? mô ph?ng nhanh h?n)
    // ---------------------------------------------
    parameter latency     = 5; // Gi?m latency ?? mô ph?ng nhanh h?n
    parameter data_width  = 64;
    parameter addr_width  = 12;
    parameter memory_size = 65536;
    parameter len_width   = 8;
    
    // ---------------------------------------------
    // Tín hi?u Testbench
    // ---------------------------------------------
    reg  clk;
    reg  rst;
    
    // Request interface
    reg  req_valid;
    wire req_ready;
    reg  [addr_width-1:0] req_addr;
    reg  [len_width-1:0]  req_numberBurst;
    
    // Stream data interface
    reg  data_ready;
    wire data_valid;
    wire [data_width-1:0] data;
    wire data_last;

    // ---------------------------------------------
    // Kh?i t?o Module FDDR (UUT - Unit Under Test)
    // ---------------------------------------------
    FDDR #(
        .latency(latency),
        .data_width(data_width),
        .addr_width(addr_width),
        .memory_size(memory_size),
        .len_width(len_width)
    ) uut (
        .clk(clk),
        .rst(rst),
        .req_valid(req_valid),
        .req_ready(req_ready),
        .req_addr(req_addr),
        .req_numberBurst(req_numberBurst),
        .data_ready(data_ready),
        .data_valid(data_valid),
        .data(data),
        .data_last(data_last)
    );

    // ---------------------------------------------
    // T?o xung Clock (Chu k? 10ns = 100MHz)
    // ---------------------------------------------
    always #5 clk = ~clk;

    // ---------------------------------------------
    // K?ch b?n mô ph?ng
    // ---------------------------------------------
    initial begin
        // 1. Kh?i t?o giá tr? ban ??u
        clk = 0;
        rst = 1;
        req_valid       = 0;
        req_addr        = 0;
        req_numberBurst = 0;
        data_ready      = 0;

        // Ghi s?n m?t s? d? li?u vào m?ng DDR bên trong module UUT ?? d? theo dõi
        uut.DDR[10] = 64'hAAAA_1111_BBBB_2222;
        uut.DDR[11] = 64'hCCCC_3333_DDDD_4444;
        uut.DDR[12] = 64'hEEEE_5555_FFFF_6666;
        uut.DDR[13] = 64'h1234_5678_9ABC_DEF0;

        // B? Reset sau 20ns
        #20 rst = 0;
        #15;

        // ========================================================
        // TEST CASE 1: ??c Burst liên t?c không ng?t quãng
        // ========================================================
        $display("=== TEST CASE 1: START ===");
        @(posedge clk);
        req_addr        = 10;
        req_numberBurst = 4;
        req_valid       = 1; // B?t ??u g?i yêu c?u
        
        // ??i module FDDR ch?p nh?n request (req_ready kéo xu?ng th?p)
        wait(req_ready == 0);
        @(posedge clk);
        req_valid = 0;       // Kéo request xu?ng sau khi ?ã ch?t
        
        // ??i d? li?u tr? v? t? b? nh?
        wait(data_valid == 1);
        data_ready = 1;      // Báo hi?u bên nh?n (master) luôn s?n sàng nh?n data
        
        // ??i cho ??n khi phát ra d? li?u cu?i cùng
        wait(data_last == 1);
        @(posedge clk);
        data_ready = 0;
        $display("=== TEST CASE 1: DONE ===");

        #50; // Ch? 1 chút gi?a 2 bài test

        // ========================================================
        // TEST CASE 2: ??c Burst có backpressure (data_ready nh?p nháy)
        // ========================================================
        $display("=== TEST CASE 2: START ===");
        @(posedge clk);
        req_addr        = 10;
        req_numberBurst = 2; // Ch? yêu c?u burst length = 2
        req_valid       = 1;
        
        wait(req_ready == 0);
        @(posedge clk);
        req_valid = 0;

        wait(data_valid == 1);
        
        // Nh?n d? li?u ??u tiên
        data_ready = 1; 
        @(posedge clk);
        
        // C? tình h? data_ready = 0 ?? gi? l?p master ?ang b?n (Backpressure)
        data_ready = 0; 
        $display("TB: Master tam dung nhan data...");
        #30; // Ngh? 3 chu k? clock
        
        // Ti?p t?c nh?n d? li?u th? 2 (d? li?u cu?i cùng)
        data_ready = 1; 
        wait(data_last == 1);
        @(posedge clk);
        data_ready = 0;
        $display("=== TEST CASE 2: DONE ===");

        // K?t thúc mô ph?ng
        #100;
        $display("Mô ph?ng hoàn t?t!");
        $finish;
    end

    // ---------------------------------------------
    // Monitor (Tùy ch?n: in ra màn hình console khi có data stream)
    // ---------------------------------------------
    always @(posedge clk) begin
        if (data_valid && data_ready) begin
            $display("Time=%0t | ?ã truy?n d? li?u: %h | data_last: %b", $time, data, data_last);
        end
    end

endmodule