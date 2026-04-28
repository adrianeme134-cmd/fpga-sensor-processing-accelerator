# FPGA Sensor Processing Accelerator - DSP Block

![SystemVerilog](https://img.shields.io/badge/SystemVerilog-RTL%20%2B%20Testbench-blue)
![FPGA](https://img.shields.io/badge/FPGA-Zynq%20Sensor%20Processing-red)
![DSP](https://img.shields.io/badge/DSP-5--Point%20Moving%20Average-orange)
![Vivado XSim](https://img.shields.io/badge/Vivado%20XSim-Simulation-green)
![Functional Coverage](https://img.shields.io/badge/Functional%20Coverage-77.78%25-yellow)
![MATLAB](https://img.shields.io/badge/MATLAB-Golden%20Model-orange)
![Status](https://img.shields.io/badge/Status-Work%20In%20Progress-lightgrey)

## Overview

This repository contains the current DSP block development for a larger FPGA sensor processing accelerator project. The current RTL implements a 5-point moving average FIR-style filter intended to process streaming 8-bit sensor/sample data.

The long-term system target is a Zynq-based PS-to-PL data path where software provides samples through memory/DMA, programmable logic processes the stream, and the processed output is returned for software-side use or visualization.

This repository is currently focused on the DSP kernel and its early verification environment, not the full AXI/DMA system yet.

## Current Status

This project is a work in progress.

Completed so far:

- 5-sample moving average RTL block
- Shift-register based streaming sample window
- Output valid generation after startup fill period
- SystemVerilog randomized stimulus testbench
- Functional coverage collection in Vivado XSim
- VCD waveform dumping for signal inspection
- MATLAB reference model for 5-point moving average behavior
- Makefile flow for compile, elaborate, simulation, GUI launch, lint, and clean

Still in progress:

- Self-checking scoreboard against a fixed MATLAB/SystemVerilog golden vector set
- Full valid-signal/output alignment verification
- AXI-Stream wrapper around the DSP kernel
- AXI DMA integration into the larger Zynq sensor processing accelerator
- PetaLinux or bare-metal C software control path
- Coverage closure beyond the current initial coverage report

## System Context

This DSP block is intended to become part of a larger FPGA sensor processing accelerator.

Planned high-level data path:

```text
Sensor/sample data
        |
        v
Processor system memory
        |
        v
AXI DMA MM2S
        |
        v
AXI-Stream DSP block
        |
        v
AXI DMA S2MM
        |
        v
Processed output in memory
```

The current repository implements and verifies the central DSP block only:

```text
data_in[7:0] -> 5-sample moving average filter -> data_out[15:0]
```

## RTL Design

The main RTL module is `DSP_block.sv`.

```systemverilog
module DSP_block (
    input  logic        clk,
    input  logic        rst_n,
    input  logic [7:0]  data_in,
    output logic [15:0] data_out,
    output logic        data_out_valid
);
```

### Datapath

The design stores the most recent five samples in a shift-register window:

```text
x0, x1, x2, x3, x4
```

On each clock cycle:

```text
x0 <= newest sample
x1 <= previous x0
x2 <= previous x1
x3 <= previous x2
x4 <= previous x3
```

The output is computed as:

```text
data_out = (x0 + x1 + x2 + x3 + x4) / 5
```

The current RTL uses a counter to detect when enough samples have entered the window. Once the counter reaches `4`, `data_out_valid` remains asserted.

```systemverilog
assign data_out_valid = (counter == 3'd4);
assign data_out       = sum;
```

## MATLAB Reference Model

The MATLAB model in `Moving_average_FIR_golden.m` implements a one-sided 5-point moving average over a randomized 8-bit data stream.

The model generates 32 random samples:

```matlab
data_stream = randi(255,1,32);
```

It then computes valid 5-sample averages:

```matlab
output(i) = int16(accumulator / 5);
```

Because a 5-point FIR window has a delay of `(N - 1) / 2`, the plot shifts the output by two samples to align the filtered result with the middle of the window.

```matlab
plot(3:(length(data_stream)-2), output);
```

The MATLAB model documents the RTL intent:

```text
5-sample shift register
sum = x0 + x1 + x2 + x3 + x4
avg = sum / 5
valid_out after 5 samples
```

## Testbench

The current SystemVerilog testbench is `DSP_tb.sv`.

It includes:

- Randomized transaction class
- 8-bit input sample constraint
- DUT instantiation
- Clock generation
- Reset sequencing
- 1000 randomized input samples
- Functional coverage collection
- VCD waveform dumping

### Random Transaction

```systemverilog
class dsp_transaction;

  rand bit [7:0] sample;

  constraint sample_range_c {
    sample inside {[0 : 255]};
  }

endclass
```

### Stimulus Flow

The testbench randomizes a new sample on the negative clock edge so the value is stable before the next positive edge coverage sample.

```systemverilog
for (int i = 0; i < 1000; i++) begin
  @(negedge clk);

  if (tr.randomize() == 1'b0) begin
    $fatal("Randomization could not be solved");
  end

  data_in = tr.sample;
end
```

## Functional Coverage

The current testbench defines one covergroup:

```systemverilog
covergroup dsp_cover_group @(posedge clk);
```

It tracks:

| Coverpoint | Purpose |
|---|---|
| `cp_input` | Covers low, mid, and high input sample ranges |
| `cp_valid` | Covers both valid and invalid output states |
| `cp_output_valid` | Covers output value ranges only when `data_out_valid` is asserted |

### Current Coverage Result

Vivado XSim coverage report:

| Metric | Result |
|---|---:|
| Total group coverage | 77.7778% |
| Number of covergroups | 1 |
| Covergroup name | `DSP_tb::dsp_cover_group` |
| `cp_input` coverage | 100% |
| `cp_valid` coverage | 100% |
| `cp_output_valid` coverage | 33.3333% |

The current output-valid coverpoint only hits the mid-range output bin. This is expected for the current randomized moving average stimulus because averaging random 8-bit samples tends to concentrate outputs near the middle of the value range. Additional directed tests are needed to intentionally hit low and high output bins.

## Waveform Output

The simulation generates a VCD file:

```text
DSP_tb.vcd
```

The waveform includes:

- `clk`
- `rst_n`
- `data_in`
- `data_out`
- `data_out_valid`
- internal DUT shift registers `x0` through `x4`
- internal `counter`
- internal `sum`

This is useful for debugging reset behavior, valid timing, shift-register movement, and output alignment.

## Build and Simulation Flow

The included `Makefile` runs Vivado/XSim from WSL by converting the current WSL path into a Windows path and calling the Vivado 2025.2 environment script.

Current Vivado setup path:

```makefile
VIVADO_SETTINGS := C:\AMDDesignTools\2025.2\Vivado\settings64.bat
```

The top-level simulation module is:

```makefile
TOP := DSP_tb
```

The simulation snapshot is:

```makefile
SNAPSHOT := sim_snapshot
```

### Useful Commands

List SystemVerilog files:

```bash
make files
```

Compile:

```bash
make compile
```

Elaborate:

```bash
make elab
```

Run simulation:

```bash
make sim
```

Open XSim GUI:

```bash
make gui
```

Run Verible lint:

```bash
make lint
```

Clean generated files:

```bash
make clean
```

Generate an HTML functional coverage report after simulation:

```bash
xcrg -dir xsim.covdb -report_dir xcrg_report -report_format html
```

## Current File Inventory

| File | Purpose |
|---|---|
| `DSP_block.sv` | RTL implementation of the 5-point moving average DSP block |
| `DSP_tb.sv` | SystemVerilog testbench with randomized stimulus and functional coverage |
| `Moving_average_FIR_golden.m` | MATLAB reference model for one-sided 5-point moving average behavior |
| `Makefile` | Vivado/XSim automation from WSL into Windows Vivado tools |
| `DSP_tb.vcd` | Generated waveform dump from simulation |
| `dashboard.html` | Vivado XSim coverage dashboard |
| `groups.html` | Vivado XSim coverage group summary |
| `grp0.html` | Detailed coverpoint report for `DSP_tb::dsp_cover_group` |

## Recommended Repository Structure

The current project is still small, but the repo should be organized like this as it grows:

```text
fpga-sensor-processing-accelerator/
├── README.md
├── Makefile
├── .gitignore
│
├── rtl/
│   └── DSP_block.sv
│
├── tb/
│   └── DSP_tb.sv
│
├── models/
│   └── Moving_average_FIR_golden.m
│
├── docs/
│   ├── design_notes.md
│   ├── coverage_summary.md
│   └── images/
│       └── coverage_dashboard.png
│
└── results/
    └── sample_sim_output.txt
```

Generated simulation and coverage artifacts should usually stay out of the root directory.

Recommended files to avoid committing directly:

```text
.Xil/
xsim.covdb/
xcrg_report/
*.vcd
*.wdb
*.jou
*.log
```

A screenshot or short Markdown summary of the coverage report is usually cleaner for GitHub than committing the full generated HTML report.

## Known WIP Notes

This repository is intentionally labeled as WIP because the DSP block is still being developed as part of a larger FPGA sensor processing accelerator.

Current limitations:

- The testbench currently generates random stimulus and functional coverage, but it is not yet a self-checking scoreboard.
- The MATLAB model and RTL are not yet connected through a shared fixed-vector regression flow.
- The valid-signal timing and first-valid output alignment still need to be locked against the golden model.
- The current RTL uses a simple always-valid streaming assumption and does not yet implement AXI-Stream `tvalid`/`tready` handshaking.
- AXI DMA, AXI-Lite control, and software integration are planned for the larger accelerator project but are not implemented in this DSP block repo yet.

## Next Development Steps

Planned improvements:

1. Add deterministic test vectors shared between MATLAB and SystemVerilog.
2. Add a self-checking scoreboard that compares DUT output against expected moving average values.
3. Add directed tests for low-output and high-output coverage bins.
4. Add an AXI-Stream wrapper around the DSP block.
5. Add `tvalid`, `tready`, and output-valid pipeline behavior.
6. Integrate the DSP block into the larger Zynq AXI/DMA accelerator design.
7. Add coverage screenshots and waveform screenshots under `docs/images/`.

## Skills Demonstrated

- SystemVerilog RTL design
- Streaming DSP datapath design
- Shift-register based FIR filtering
- Randomized SystemVerilog stimulus
- Functional coverage with covergroups and coverpoints
- Vivado XSim simulation
- VCD waveform generation and debug
- MATLAB reference modeling
- Makefile-based simulation automation
- WSL-to-Windows Vivado tool flow
- Early FPGA accelerator integration planning

## Project Summary

This WIP project implements the DSP kernel for a larger FPGA sensor processing accelerator. The current design is a 5-point moving average filter written in SystemVerilog, verified with randomized simulation stimulus, functional coverage, waveform generation, and a MATLAB reference model. The next phase is to turn the current randomized testbench into a self-checking golden-model regression and then wrap the DSP block for AXI-Stream/AXI DMA integration on Zynq.
