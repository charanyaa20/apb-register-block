# APB Register Block

32-bit APB slave register block in Verilog (`rtl/apb_reg_block.v`).

- **Clock / Reset:** `PCLK` (rising edge), `PRESETn` (active-low reset)
- **Registers:** `0x00` CTRL (R/W), `0x04` STATUS (RO), `0x08` SCRATCH (R/W), `0x0C` IRQ_CLEAR (W1C)
- **Errors:** Invalid addresses return `0` and assert `PSLVERR`
- **Verification & Synthesis:** Self-checking testbench (`tb/tb_apb_reg_block.v`), waveform captures (`waves/`), Vivado synthesis check (`synth/`), and bug log (`docs/bugs_and_fixes.md`)
