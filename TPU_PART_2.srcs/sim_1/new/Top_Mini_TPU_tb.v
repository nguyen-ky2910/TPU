`timescale 1ns / 1ps

// ==============================================================================
// Module: Top_Mini_TPU_tb
// Chuc nang: Testbench mo phong toan bo he thong Mini TPU (Kich thuoc 8x8).
// Khoi tao xung nhip clk, cap xung reset he thong va ra lenh bat dau chay,
// sau do theo doi luong du lieu di tu FDDR xuyen qua cac khoi tinh toan.
// ==============================================================================

module Top_Mini_TPU_tb;

    // --- 1. Khai bao cac thong so thoi gian va phan cung ---
    parameter CLK_PERIOD = 10; // Chu ky xung nhip clk = 10ns (Tuong duong tan so 100MHz)

    // --- 2. Khai bao cac tin hieu ket noi vao khoi TOP ---
    reg clk;
    reg rst;
    reg start_system;

    // --- 3. Goi module TOP can kiem tra (Instantitate UUT) ---
    Top_Mini_TPU #(
        .DATA_W(8),
        .ADDR_W(14),
        .BURST_W(8),
        .TILE_SIZE(8)
    ) UUT (
        .clk(clk),
        .rst(rst),
        .start_system(start_system)
    );

    // --- 4. Mach sinh xung nhip clk lien tuc (Clock Generator) ---
    always begin
        #(CLK_PERIOD/2) clk = ~clk; // Cu moi 5ns thi dao chieu clk 1 lan
    end

    // --- 5. Kich ban mo phong chi tiet (Simulation Scenario) ---
    initial begin
        // --- Buoc 1: Khoi tao gia tri ban dau cho cac tin hieu input ---
        clk = 0;
        rst = 0;
        start_system = 0;

        // --- Buoc 2: Kich hoat xung reset de dua chip ve trang thai an toan ---
        #(CLK_PERIOD * 2); // Cho 2 chu ky clock
        rst = 1;           // Bat reset len muc cao
        #(CLK_PERIOD * 3); // Giu nguyen reset trong 3 chu ky clock
        rst = 0;           // Ha reset xuong de chip bat dau chay ban dau
        
        #(CLK_PERIOD * 5); // Cho them 5 chu ky de he thong on dinh hoan toan

        // --- Buoc 3: Phat lenh Start de kich hoat toan bo he thong ---
        $display("[TB_INFO] @%0t ns: Bat dau g?t tin hieu start_system len cao...", $time);
        start_system = 1;  // Nang co bat dau len
        #(CLK_PERIOD);     // Giu cao trong dung 1 chu ky clock (Dang xung Strobe)
        start_system = 0;  // Ha co bat dau xuong
        $display("[TB_INFO] @%0t ns: Da ha tin hieu start_system. He thong dang tu quet Tile...", $time);

        // --- Buoc 4: Cho doi luong du lieu di chuyen vao chip ---
        // Vi latency_R cua FDDR bang 20 chu ky, cong them cac buoc bat tay va quet 8 hang,
        // thoi gian nap xong 1 Tile 8x8 se mat khoang hon 100 chu ky clock.
        // O day ta se cho 2000ns (200 chu ky) de quan sat duoc het ca pha Nap và pha Tinh toan dau tien.
        #(CLK_PERIOD * 200);

        // --- Buoc 5: Ket thuc qua trinh mo phong ---
        $display("[TB_INFO] @%0t ns: Mo phong ket thuc an toan. Kiem tra waveform ngay!", $time);
        $finish; // Dung trinh mo phong lai
    end

    // --- 6. Ghi nhan lich su va in ra man hinh console de debug nhanh ---
    initial begin
        // Theo doi su thay doi cua may trang thai ben trong khoi DMA de biet luong chay den dau
        $monitor("[STATUS_MONITOR] Thoi gian: %0t ns | State_DMA: %b | Line_Count: %d", 
                 $time, UUT.U_DMA.state, UUT.U_DMA.m_line_cnt);
    end

endmodule