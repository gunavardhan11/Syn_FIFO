# Verilog FIFO Design

This directory now contains a complete example of a synthesizable synchronous FIFO written in Verilog, along with a self-checking testbench and a simple file list for simulation.

## Directory structure

```text
FIFO/
|-- README.md
|-- filelist.f
|-- src/
|   `-- fifo_sync.v
`-- tb/
    `-- fifo_sync_tb.v
```

## What this design implements

The main module is a synchronous FIFO, which means:

- Reads and writes happen on the same clock.
- Data is stored in an internal memory array.
- Write and read pointers move in a circular manner.
- A counter tracks how many entries are currently stored.
- Status flags indicate whether the FIFO is full or empty.
- Error flags report attempts to write when full or read when empty.

This is a common building block in digital systems for buffering data between two blocks that run on the same clock domain.

## Main design file

File: `src/fifo_sync.v`

### Parameters

- `DATA_WIDTH`: width of each data word in bits.
- `DEPTH`: number of words the FIFO can store.

Default configuration:

- `DATA_WIDTH = 8`
- `DEPTH = 16`

### Ports

#### Inputs

- `clk`: system clock
- `rst_n`: active-low reset
- `wr_en`: write enable
- `rd_en`: read enable
- `wr_data`: input data to be written into the FIFO

#### Outputs

- `rd_data`: data read from the FIFO
- `full`: asserted when no more writes can be accepted
- `empty`: asserted when no data is available to read
- `overflow`: pulses high when a write is attempted while the FIFO is full
- `underflow`: pulses high when a read is attempted while the FIFO is empty
- `count`: number of valid words currently stored in the FIFO

## Internal architecture

The FIFO uses three core mechanisms:

### 1. Memory array

The data is stored inside:

```verilog
reg [DATA_WIDTH-1:0] mem [0:DEPTH-1];
```

Each successful write stores `wr_data` into the location selected by `wr_ptr`.
Each successful read returns the data from the location selected by `rd_ptr`.

### 2. Circular pointers

Two pointers are maintained:

- `wr_ptr`: points to the next write location
- `rd_ptr`: points to the next read location

When either pointer reaches the last valid memory index, it wraps back to zero. This creates the circular buffer behavior expected from a FIFO.

### 3. Occupancy counter

The `count_reg` signal tracks the number of valid entries inside the FIFO.

- Incremented on a successful write without a simultaneous read
- Decremented on a successful read without a simultaneous write
- Unchanged when read and write happen together

This counter is used directly to derive:

- `full = (count == DEPTH)`
- `empty = (count == 0)`

## Read and write behavior

### Write operation

A write is accepted only when:

```verilog
wr_en && !full
```

When accepted:

- `wr_data` is written into memory at `wr_ptr`
- `wr_ptr` advances to the next location
- `count` increases by one unless a valid read happens in the same cycle

If `wr_en` is asserted while the FIFO is already full:

- No write occurs
- `overflow` is asserted for that cycle

### Read operation

A read is accepted only when:

```verilog
rd_en && !empty
```

When accepted:

- `rd_data` captures the memory word at `rd_ptr`
- `rd_ptr` advances to the next location
- `count` decreases by one unless a valid write happens in the same cycle

If `rd_en` is asserted while the FIFO is empty:

- No read occurs
- `underflow` is asserted for that cycle

## Simultaneous read and write

If both `wr_en` and `rd_en` are asserted in the same clock cycle and the FIFO is neither blocking the requested operation:

- One value is written
- One value is read
- The occupancy count remains unchanged

This is normal FIFO behavior and allows continuous data flow without changing the number of stored elements.

## Reset behavior

When `rst_n` is driven low:

- Write pointer resets to zero
- Read pointer resets to zero
- Occupancy counter resets to zero
- `rd_data` resets to zero
- Overflow and underflow flags clear

After reset:

- `empty` is asserted
- `full` is deasserted

## Testbench

File: `tb/fifo_sync_tb.v`

The testbench is self-checking and validates the most important FIFO behaviors:

- Reset behavior
- Filling the FIFO until `full` is asserted
- Overflow detection when writing to a full FIFO
- Reading all entries back in order
- Underflow detection when reading from an empty FIFO
- Simultaneous read and write operation
- Pointer wrap-around behavior

The testbench stops with `$fatal` if any check fails.
If all checks pass, it prints:

```text
PASS: fifo_sync testbench completed successfully
```

## How to simulate

The project includes a file list:

File: `filelist.f`

You can use it with common simulators.

### Example with Icarus Verilog

```bash
iverilog -g2012 -o fifo_sim -c filelist.f
vvp fifo_sim
```

### Example with ModelSim / Questa

```bash
vlog -f filelist.f
vsim fifo_sync_tb
run -all
```

### Example with Xilinx Vivado Simulator

```bash
xvlog -f filelist.f
xelab fifo_sync_tb
xsim fifo_sync_tb -runall
```

## Synthesis notes

- The module is synthesizable.
- It is intended for a single clock domain.
- This implementation is a synchronous FIFO, not an asynchronous FIFO.
- For an FPGA flow, synthesis tools will usually map the memory array to registers or block/distributed RAM depending on size and tool settings.

## Design assumptions

- `DEPTH` should be greater than zero.
- The current implementation is best suited to practical FIFO depths used in synthesis.
- `rd_data` updates only on a successful read.
- Overflow and underflow are one-cycle status indicators for invalid operations.

## Possible extensions

If you want to extend this design later, common next steps are:

- Add programmable almost-full and almost-empty flags
- Add first-word fall-through behavior
- Add separate write and read clocks for an asynchronous FIFO
- Add SystemVerilog assertions
- Add constrained-random verification

## Summary

This project gives you:

- A reusable synchronous FIFO module
- Parameterized data width and depth
- Full/empty/error status outputs
- A verification testbench
- A detailed explanation of the architecture and behavior

If you want, I can also add:

- an asynchronous FIFO version,
- waveform dump support,
- a Makefile,
- or a SystemVerilog version with assertions.
