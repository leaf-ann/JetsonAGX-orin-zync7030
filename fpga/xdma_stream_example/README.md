# XDMA AXI-Stream FPGA-Side Example

This example is FPGA-side user logic for a Xilinx XDMA PCIe endpoint design where:

- Jetson AGX Orin is the PCIe root complex / Linux host.
- Zynq / FPGA is the PCIe endpoint.
- XDMA is configured for AXI4-Stream channels.
- C2H means card-to-host: FPGA sends data to Jetson.
- H2C means host-to-card: Jetson sends data to FPGA.

The XDMA IP itself is not implemented in VHDL here. Instantiate and configure the XDMA IP in Vivado, then connect its AXI4-Stream user ports to `xdma_stream_user_top`.

## Files

- `rtl/xdma_stream_user_top.vhd`
  Top-level user logic wrapper.

- `rtl/xdma_c2h_counter_source.vhd`
  Generates incrementing 32-bit counter words on the C2H stream. The Jetson can read this from `/dev/xdma0_c2h_0`.

- `rtl/xdma_h2c_sink_status.vhd`
  Accepts H2C stream data from the Jetson. It counts received bytes, counts frames, and stores the last received data word.

## Vivado XDMA Configuration

Use the XDMA IP block in endpoint mode and enable AXI4-Stream interfaces:

- Mode: PCIe endpoint
- DMA interface: AXI4-Stream
- Enable C2H channel 0
- Enable H2C channel 0
- Match `DATA_WIDTH` to the XDMA stream width, commonly 64, 128, or 256 bits
- Connect XDMA `axi_aclk` to `user_clk`
- Connect XDMA active-low user reset to `user_resetn`, or invert the active-high reset if needed

Typical stream connections:

```text
xdma_stream_user_top.m_axis_c2h_* -> XDMA s_axis_c2h_*
XDMA m_axis_h2c_* -> xdma_stream_user_top.s_axis_h2c_*
```

The exact port names vary between Vivado versions and XDMA configuration. Match by AXI-Stream direction and signal function:

```text
C2H data path:
  user logic master -> XDMA C2H stream input -> PCIe -> Jetson

H2C data path:
  Jetson -> PCIe -> XDMA H2C stream output -> user logic slave
```

## Jetson Test Commands

After programming the FPGA and loading the XDMA Linux driver on Jetson:

```bash
ls -l /dev/xdma*
sudo dmesg | grep -i xdma
```

Read FPGA-generated C2H data:

```bash
sudo dd if=/dev/xdma0_c2h_0 of=c2h.bin bs=4096 count=4
hexdump -C c2h.bin | head
```

Expected pattern from the included C2H source is incrementing little-endian 32-bit words:

```text
00 00 00 00 01 00 00 00 02 00 00 00 03 00 00 00
```

Write H2C data from Jetson to FPGA:

```bash
dd if=/dev/urandom of=h2c.bin bs=4096 count=4
sudo dd if=h2c.bin of=/dev/xdma0_h2c_0 bs=4096 count=4
```

## Notes

This example has no AXI-Lite control register block. The `c2h_enable` input must be tied high or driven by your own control logic.

For a production design, usually add:

- AXI-Lite registers for enable, reset, packet size, counters, and status
- Clock-domain crossing if your data source is not in the XDMA user clock domain
- FIFO buffering between ADC/video/custom logic and XDMA
- Interrupts or polling status for frame completion
- Backpressure handling sized for your data source
