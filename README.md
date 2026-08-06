# Mini TPU Architecture — Vivado Project

[![HDL](https://img.shields.io/badge/HDL-Verilog%20%7C%20SystemVerilog-1f425f.svg)](https://en.wikipedia.org/wiki/Hardware_description_language)
[![Tool](https://img.shields.io/badge/Xilinx%20Vivado-2018.3-E01F27.svg)](https://www.amd.com/en/products/software/adaptive-socs-and-fpgas/vivado.html)
[![Target](https://img.shields.io/badge/Target-xa7z020clg400--1Q-blue.svg)](#target-platform)
[![Status](https://img.shields.io/badge/Status-Incomplete%20Source%20Upload-red.svg)](#repository-status)

A Xilinx Vivado project for an experimental Mini TPU architecture containing references to processing elements, tiled execution, ping-pong buffering, address scheduling, skew pipelines, and AXI interfaces.

> **Important:** The current repository contains only the Vivado project file. The RTL source files and testbenches referenced by the project have not been committed. As a result, the design cannot currently be opened, simulated, synthesized, or reproduced from a fresh clone.

## Intended Architecture

Based on the module references stored in `TPU_PART_2.xpr`, the intended system appears to contain:

```mermaid
flowchart LR
    AXIR["AXI Master Read"] --> BUF["Ping-Pong Buffer"]
    BUF --> SCHED["Address Scheduler"]
    SCHED --> SKEW["Skew Pipeline"]
    SKEW --> TILE["Compute Tile"]
    TILE --> AXIW["AXI Master Write"]
    CTRL["AXI Slave<br/>Control"] --> SCHED
```

This diagram is inferred from the module names referenced by the Vivado project. The actual behavior cannot be verified until the RTL files are uploaded.

## Target Platform

| Item | Project configuration |
|---|---|
| Tool | Xilinx Vivado 2018.3 |
| FPGA part | `xa7z020clg400-1Q` |
| Design source type | Verilog and SystemVerilog |
| Design mode | RTL |
| Configured synthesis top | `FDDR` |
| Configured simulation top | `Top_Mini_TPU_tb` |
| Default simulator | XSim |

## Referenced RTL Modules

The Vivado project references the following design files:

| Module | Likely responsibility |
|---|---|
| `FDDR.v` | Current synthesis top-level module |
| `PE.v` | Processing element |
| `initControl.v` | Initialization and control sequencing |
| `Tile.v` | Compute-tile integration |
| `Controller_Tiling.v` | Tiled-computation controller |
| `PingPong_Buffer_System.v` | Double-buffered data movement |
| `Address_Scheduler.v` | Memory-address scheduling |
| `Top_Mini_TPU.v` | Mini TPU integration module |
| `Skew_Pipeline.v` | Systolic input timing alignment |
| `AXI_Slave.v` | AXI control interface |
| `AXI_Master_Read.v` | AXI memory-read interface |
| `AXI_Master_Write.v` | AXI memory-write interface |

These responsibilities are inferred from filenames and should be updated after reviewing the actual RTL.

## Referenced Testbenches

The project references:

| Testbench | Intended target |
|---|---|
| `Top_Mini_TPU_tb.v` | Integrated Mini TPU |
| `tb_PE.v` | Processing element |
| `tb_FDDR.v` | `FDDR` top-level design |

The configured simulation top is:

```text
Top_Mini_TPU_tb
```

## Current Repository Structure

```text
TPU/
├── .gitignore
└── TPU_PART_2.xpr
```

## Expected Complete Structure

To make the project reproducible, upload the missing files using the paths expected by Vivado:

```text
TPU/
├── TPU_PART_2.xpr
├── TPU_PART_2.srcs/
│   ├── sources_1/new/
│   │   ├── FDDR.v
│   │   ├── PE.v
│   │   ├── initControl.v
│   │   ├── Tile.v
│   │   ├── Controller_Tiling.v
│   │   ├── PingPong_Buffer_System.v
│   │   ├── Address_Scheduler.v
│   │   ├── Top_Mini_TPU.v
│   │   ├── Skew_Pipeline.v
│   │   ├── AXI_Slave.v
│   │   ├── AXI_Master_Read.v
│   │   └── AXI_Master_Write.v
│   └── sim_1/new/
│       ├── Top_Mini_TPU_tb.v
│       ├── tb_PE.v
│       └── tb_FDDR.v
└── README.md
```

If memory initialization files, IP cores, block designs, waveform configurations, or constraints are required, they must also be committed.

## Repository Status

The current `.xpr` file stores references to files that are absent from GitHub. A fresh clone will therefore contain broken source references.

The repository currently cannot provide:

- RTL inspection
- Behavioral simulation
- Processing-element verification
- Synthesis
- Implementation
- Timing analysis
- FPGA resource-utilization reports
- Bitstream generation
- Hardware deployment

This limitation is caused by missing project sources, not necessarily by an error in the original local Vivado project.

## How to Complete the Upload

### 1. Locate the local Vivado project

On the development computer, locate:

```text
TPU_PART_2.srcs/
```

The original project path recorded in the `.xpr` file is:

```text
D:/VIVADO/USING_DATA_VIVADO/TPU_PART_2/
```

### 2. Copy the source directories

Upload at least:

```text
TPU_PART_2.srcs/sources_1/new/
TPU_PART_2.srcs/sim_1/new/
```

### 3. Check `.gitignore`

Confirm that `.gitignore` does not exclude:

```text
*.v
*.sv
*.vh
*.svh
*.mem
*.coe
*.xdc
```

Vivado-generated cache and run directories may remain ignored, but original RTL, constraints, and test data must be tracked.

### 4. Verify the repository from a fresh clone

After uploading the files:

```bash
git clone https://github.com/nguyen-ky2910/TPU.git
cd TPU
```

Open `TPU_PART_2.xpr` in Vivado 2018.3 and confirm that:

- No design sources are missing.
- No simulation sources are missing.
- The intended top-level module is selected.
- Behavioral simulation launches successfully.
- Synthesis completes without unresolved-module errors.

## Opening the Project

After all required source files have been uploaded:

1. Start Xilinx Vivado 2018.3.
2. Select **Open Project**.
3. Open:

   ```text
   TPU_PART_2.xpr
   ```

4. Check the **Sources** window for missing-file warnings.
5. Confirm the intended synthesis top.
6. Confirm `Top_Mini_TPU_tb` as the simulation top.
7. Select **Run Simulation → Run Behavioral Simulation**.

## Recommended Documentation Additions

After uploading the RTL, extend this README with:

- TPU dataflow description
- Processing-element arithmetic
- Tile dimensions
- Operand and accumulator widths
- Supported matrix dimensions
- AXI protocol and address map
- Ping-pong-buffer operation
- Memory layout
- Control-register definitions
- Clock and reset requirements
- Simulation procedure
- Expected test results
- FPGA resource utilization
- Maximum clock frequency
- Hardware photographs or block diagrams

## Recommended Verification Checklist

```text
[ ] All RTL files are committed
[ ] All testbenches are committed
[ ] Memory initialization files are committed
[ ] Required Xilinx IP configuration files are committed
[ ] Constraints are committed
[ ] Project opens from a fresh clone
[ ] PE testbench passes
[ ] FDDR testbench passes
[ ] Integrated Mini TPU testbench passes
[ ] Synthesis completes
[ ] Timing constraints are met
[ ] Resource utilization is documented
```

## Author

Developed by [nguyen-ky2910](https://github.com/nguyen-ky2910) as an experimental project in FPGA-based tensor processing, tiled matrix computation, buffering, and AXI-based data movement.

## License

No license file is currently included. Add an appropriate license before distributing or reusing the original project files.
