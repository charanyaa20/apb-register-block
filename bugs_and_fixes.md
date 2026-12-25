# Bugs and Fixes

This document tracks the verification issues encountered during simulation of `apb_reg_block` in EDA Playground (Icarus Verilog + EPWave) and how they were resolved.

## 1. `ctrl_enable` Pin Check Failed (`got=00000000 exp=00000001`)
* **Symptom:** The self-checking testbench reported `[FAIL] ctrl_enable pin: got=00000000 exp=00000001` immediately after writing `32'h1` to `CTRL` (`0x00`), even though the waveform showed `ctrl_enable` going high right after the write completed.
* **Root Cause:** Testbench sampling race condition. The `apb_write` task returned on the same `posedge PCLK` where `reg_ctrl` was updated via a non-blocking assignment (`<=`). Checking `ctrl_enable` on the immediate next line sampled the old value (`0`) before the NBA update settled.
* **Fix:** Added a `#1;` delay after `apb_write(32'h00, 32'h1, rerr);` in `tb/tb_apb_reg_block.v` before calling `check_eq`.
* **Result:** `[PASS] ctrl_enable pin`.

## 2. `IRQ W1C` Clear Check Failed (`got=00000005 exp=00000004`)
* **Symptom:** After raising bits 0 and 2 (`irq_set = 32'h5`) and writing `32'h1` to `IRQ_CLEAR` (`0x08`), the testbench reported `[FAIL] IRQ W1C: got=00000005 exp=00000004`, while the waveform showed `irq_status` correctly clearing to `100` (`0x4`).
* **Root Cause:** Same post-write NBA sampling race condition as above. `check_eq` read `irq_status` before the non-blocking update to `reg_irq` settled at the end of the `ACCESS` phase.
* **Fix:** Added a `#1;` delay after `apb_write(32'h08, 32'h0000_0001, rerr);` before calling `check_eq(irq_status, 32'h0000_0004, "IRQ W1C")`.
* **Result:** `[PASS] IRQ W1C`.

## Verification Outcome
* Final simulation summary: `PASS=6 FAIL=0` (`fail_cnt` remained `0` across the entire waveform).