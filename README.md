# CRC-8 Parallel (8-bit Input)

## Overview
This project implements a parallel CRC-8 update block. One 8-bit byte is processed per enabled rising clock edge by unrolling eight serial shift/XOR steps in a combinational function.

## RTL architecture
- `crc8_parallel.v` — parameterized 8-bit CRC register and update function.
- `tb_crc8_parallel.v` — self-checking testbench with reset, single-byte, idle, loopback, and stream scenarios.

### Interface
| Signal | Direction | Width | Description |
|---|---|---:|---|
| `clk` | Input | 1 | Clock |
| `rst_n` | Input | 1 | Asynchronous active-low reset |
| `init` | Input | 1 | Synchronous reload of initial CRC |
| `data_valid` | Input | 1 | Enables processing of `data_in` |
| `data_in` | Input | 8 | Input byte, processed MSB first |
| `crc_out` | Output | 8 | Current CRC state |

## Working principle
The default parameters are `POLYNOMIAL = 8'h07` and `INIT_VALUE = 8'h00`. For each input byte, the function processes bits 7 down to 0. Each step computes feedback from the current top CRC bit and input bit, shifts left, and conditionally XORs the polynomial. The state updates only when `data_valid` is high. `init` has priority over `data_valid`.

## Supplied test scenarios
The testbench uses a 10 ns clock period and checks:
1. Reset output equals `8'h00`.
2. CRC for byte `8'h01` equals `8'h07`.
3. CRC for byte `8'h02` equals `8'h0E`.
4. CRC for byte `8'hA5` equals `8'h72`.
5. State remains unchanged during idle cycles.
6. Feeding payload `8'hA5` followed by `8'h72` produces a zero remainder under this RTL's convention.
7. A three-byte stream (`11`, `22`, `33`) is processed and its final value is printed.

## Run the simulation
Compile `crc8_parallel.v` and `tb_crc8_parallel.v`, set `tb_crc8_parallel` as the simulation top, and run to completion.

## Scope and limitations
The testbench checks several fixed vectors, but it does not include an independent reference model or randomized testing. CRC results are convention-dependent: confirm polynomial representation, reflection, initialization, final XOR, and byte order for the target protocol.

## Future improvements
- Add a reference-model comparison for random byte streams.
- Add reset-during-traffic and back-to-back `init`/`data_valid` tests.
- Add packet-level receiver checks and error-injection tests.
