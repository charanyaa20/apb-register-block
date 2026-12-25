

module apb_reg_block (
    input  wire        PCLK,
    input  wire        PRESETn,     // Active-low async reset
    input  wire        PSEL,
    input  wire        PENABLE,
    input  wire        PWRITE,
    input  wire [31:0] PADDR,
    input  wire [31:0] PWDATA,

    output reg  [31:0] PRDATA,
    output wire        PREADY,
    output reg         PSLVERR,

    input  wire [31:0] status_in,   // Read-only status from hardware
    input  wire [31:0] irq_set,     // Bits to raise interrupt flags
    output wire        ctrl_enable, // Bit 0 of CTRL
    output wire [31:0] irq_status   // Current interrupt flags
);

    reg [31:0] reg_ctrl;    // 0x00: Read/Write
    reg [31:0] reg_scratch; // 0x04: Read/Write
    reg [31:0] reg_irq;     // 0x08: Write-1-to-Clear (reads flags)
    // 0x0C is STATUS (Read-Only, driven by status_in)

    wire aligned = (PADDR[1:0] == 2'b00);
    wire valid   = aligned && (PADDR[31:4] == 28'h0) && (PADDR[3:0] <= 4'hC);
    wire active  = PSEL && PENABLE;

    assign PREADY      = 1'b1;
    assign ctrl_enable = reg_ctrl[0];
    assign irq_status  = reg_irq;

    // Write + IRQ set/clear
    always @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            reg_ctrl    <= 32'h0;
            reg_scratch <= 32'h0;
            reg_irq     <= 32'h0;
        end else begin
            // Raise new IRQ bits, then clear any bit written with '1' at 0x08
            if (active && PWRITE && valid && (PADDR[3:0] == 4'h8))
                reg_irq <= (reg_irq | irq_set) & ~PWDATA;
            else
                reg_irq <= (reg_irq | irq_set);

            if (active && PWRITE && valid) begin
                case (PADDR[3:0])
                    4'h0: reg_ctrl    <= PWDATA;
                    4'h4: reg_scratch <= PWDATA;
                    default: ; // 0x08 handled above, 0x0C is read-only
                endcase
            end
        end
    end

    // Read + error flag during ACCESS phase
    always @(*) begin
        PRDATA  = 32'h0;
        PSLVERR = 1'b0;

        if (active) begin
            if (!valid) begin
                PSLVERR = 1'b1;
            end else if (!PWRITE) begin
                case (PADDR[3:0])
                    4'h0: PRDATA = reg_ctrl;
                    4'h4: PRDATA = reg_scratch;
                    4'h8: PRDATA = reg_irq;
                    4'hC: PRDATA = status_in;
                    default: PRDATA = 32'h0;
                endcase
            end
        end
    end

endmodule