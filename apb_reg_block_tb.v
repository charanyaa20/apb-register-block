`timescale 1ns/1ps

module tb_apb_reg_block;

    reg        PCLK;
    reg        PRESETn;
    reg        PSEL;
    reg        PENABLE;
    reg        PWRITE;
    reg [31:0] PADDR;
    reg [31:0] PWDATA;

    wire [31:0] PRDATA;
    wire        PREADY;
    wire        PSLVERR;

    reg  [31:0] status_in;
    reg  [31:0] irq_set;
    wire        ctrl_enable;
    wire [31:0] irq_status;

    integer pass_cnt = 0;
    integer fail_cnt = 0;
    reg [31:0] rdata;
    reg        rerr;

    apb_reg_block dut (
        .PCLK(PCLK),
        .PRESETn(PRESETn),
        .PSEL(PSEL),
        .PENABLE(PENABLE),
        .PWRITE(PWRITE),
        .PADDR(PADDR),
        .PWDATA(PWDATA),
        .PRDATA(PRDATA),
        .PREADY(PREADY),
        .PSLVERR(PSLVERR),
        .status_in(status_in),
        .irq_set(irq_set),
        .ctrl_enable(ctrl_enable),
        .irq_status(irq_status)
    );

    // 10 ns clock
    initial begin
        PCLK = 1'b0;
        forever #5 PCLK = ~PCLK;
    end

    task apb_write(input [31:0] addr, input [31:0] data, output reg err);
        begin
            @(posedge PCLK);
            PSEL <= 1'b1; PENABLE <= 1'b0; PWRITE <= 1'b1;
            PADDR <= addr; PWDATA <= data;

            @(posedge PCLK);
            PENABLE <= 1'b1;

            @(posedge PCLK);
            err = PSLVERR;
            PSEL <= 1'b0; PENABLE <= 1'b0; PWRITE <= 1'b0;
        end
    endtask

    task apb_read(input [31:0] addr, output reg [31:0] data, output reg err);
        begin
            @(posedge PCLK);
            PSEL <= 1'b1; PENABLE <= 1'b0; PWRITE <= 1'b0;
            PADDR <= addr;

            @(posedge PCLK);
            PENABLE <= 1'b1;

            @(posedge PCLK);
            data = PRDATA;
            err  = PSLVERR;
            PSEL <= 1'b0; PENABLE <= 1'b0;
        end
    endtask

    task check_eq(input [31:0] got, input [31:0] exp, input [8*40-1:0] name);
        begin
            if (got === exp) begin
                pass_cnt = pass_cnt + 1;
                $display("[PASS] %0s", name);
            end else begin
                fail_cnt = fail_cnt + 1;
                $display("[FAIL] %0s: got=%h exp=%h", name, got, exp);
            end
        end
    endtask

    initial begin
        $dumpfile("apb_reg_block.vcd");
        $dumpvars(0, tb_apb_reg_block);

        PRESETn = 0; PSEL = 0; PENABLE = 0; PWRITE = 0;
        PADDR = 0; PWDATA = 0; status_in = 32'h0000_00AA; irq_set = 0;

        repeat (2) @(posedge PCLK);
        PRESETn = 1;

        // 1. Write & read CTRL (0x00)
        apb_write(32'h00, 32'h1, rerr);
        #1;
        check_eq(rerr, 1'b0, "CTRL write no err");
        check_eq(ctrl_enable, 1'b1, "ctrl_enable pin");

        // 2. Write & read SCRATCH (0x04)
        apb_write(32'h04, 32'hDEAD_BEEF, rerr);
        apb_read(32'h04, rdata, rerr);
        check_eq(rdata, 32'hDEAD_BEEF, "SCRATCH readback");

        // 3. Read-only STATUS (0x0C) ignores writes
        apb_write(32'h0C, 32'h0, rerr);
        apb_read(32'h0C, rdata, rerr);
        check_eq(rdata, 32'h0000_00AA, "STATUS RO");

        // 4. IRQ set & W1C clear (0x08)
        @(posedge PCLK); irq_set <= 32'h0000_0005;
        @(posedge PCLK); irq_set <= 32'h0000_0000;
        @(posedge PCLK);
        apb_write(32'h08, 32'h0000_0001, rerr); // clear bit 0
        #1;
        check_eq(irq_status, 32'h0000_0004, "IRQ W1C");

        // 5. Invalid / unaligned address error
        apb_read(32'h20, rdata, rerr);
        check_eq(rerr, 1'b1, "Bad addr PSLVERR");

        apb_write(32'h02, 32'h1234, rerr);
        check_eq(rerr, 1'b1, "Unaligned PSLVERR");

        $display("DONE: PASS=%0d FAIL=%0d", pass_cnt, fail_cnt);
        $finish;
    end

endmodule