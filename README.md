# Cryptographic Path Planner on a Custom RISC-V Processor

This repository combines two related stages of work: the C-based path planner and PRESENT-80 decryption implementation (Task 3A), followed by integration and simulation on a custom five-stage pipelined RISC-V processor (Task 3B).

## System overview

The application accepts a current node and either a plain next-node value or an encrypted 64-bit input. When the input is encrypted, the C program decrypts it using PRESENT-80, extracts message and delivery fields, and computes a route through a 36-node weighted graph using Dijkstra's algorithm.

Task 3B integrates this C program with the custom RISC-V processor developed in the earlier processor task. The software communicates with the processor's data memory through a memory-mapped interface.

## Logic Quest Arena

![Figure 1: Arena nodes N1 to N36, with the weight of every line](assets/path_planner_arena.webp)

## Task 3A — Software and algorithms

### PRESENT-80 decryption

The C implementation includes the PRESENT substitution and inverse-substitution operations, key handling and round-key processing, inverse bit permutation, and decryption of a 64-bit block. The decrypted data is parsed into a completion flag, message bytes, pickup node, and drop node.

### Path planning

- Arena graph contains nodes `N1` through `N36`.
- Edge weights are defined in `edge_weight()`.
- Dijkstra's algorithm calculates the shortest route.
- The path is reconstructed in travel order.
- The application supports encrypted and unencrypted input and subsequent delivery runs.

### Host and bare-metal support

The source separates Linux host execution from bare-metal RISC-V memory-mapped I/O using `#ifdef __linux__`. Supporting scripts provide encrypted input generation, host-side execution, local tests, and RISC-V program generation.

### Task 3A verification

The supplied `test.sh` contains eight fixed cases. **The project author confirms that all 8/8 cases passed.** The archive also includes the host executable and RISC-V program-generation artifacts (`program.hex` and `program.lss`).

## Task 3B — Processor integration

The Task 3A application is integrated with the custom five-stage pipelined RISC-V processor. The integration includes:

- Instruction memory loaded from `program.hex`.
- Expanded data-memory implementation for the task's memory-mapped interface and working memory.
- Byte, halfword, and word load/store support required by the C program.
- Pipeline-register reset handling for restarting the CPU between delivery runs while retaining data-memory inputs.
- A system testbench that supplies encrypted input, checks decrypted output, routes, next-run values, and CPU completion.

### Demonstrated system test

The submitted ModelSim transcript checks encrypted input `E3399C2AAF0E5CA0`, expected decrypted block `0048454C4C4F0C1A`, message `HELLO`, current node 7, pickup node 12, and drop node 26.

The transcript checks these routes:

```text
7  -> 5 -> 8 -> 20 -> 27 -> 29 -> 26
26 -> 29 -> 27 -> 20 -> 8 -> 11 -> 9 -> 12
```

It also checks the next-run inputs and repeats the second-run scenario across three reset cases. The transcript ends with `No errors encountered, congratulations!`.

## Synthesis status

The Task 3B Quartus Analysis & Synthesis report is successful and reports 11,637 logic elements, 4,718 registers, and 2,048 memory bits. The supplied project documentation notes that the full flow is expected to stop at the Fitter because the exposed debug buses require more device pins than the selected FPGA provides.

Accordingly, the project is documented as software-tested (Task 3A), system-simulation-verified (Task 3B), and successfully synthesized (Task 3B). No successful FPGA fit, bitstream generation, or physical-board test is claimed.

## Repository layout

- `Task_3A_Path_Planner/` — original C program, helper scripts, and generated program artifacts
- `Task_3B_RISCV_Integration/` — processor RTL, integrated C program, memory images, testbench, ModelSim transcript, architecture document, and selected Quartus reports

## Tools

- C and bare-metal RISC-V software toolchain
- Verilog RTL
- ModelSim Intel FPGA Edition
- Intel Quartus Prime 20.1.1 Lite

## Reproduction notes

Review the shell scripts before running them and adjust toolchain executable paths if your local environment differs. Open the Quartus project file in `Task_3B_RISCV_Integration/` to inspect the hardware project. For simulation, compile the RTL under its `code/` directory together with `Testbench/tb.v` in ModelSim/Questa.

> No physical FPGA-board testing is claimed for this project.
