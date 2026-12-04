# 🎛️ I2C Master-Slave Controller (SystemVerilog)

A SystemVerilog implementation of an **I2C (Inter-Integrated Circuit) Master-Slave communication system**. The project demonstrates serial communication using a two-wire bus, 7-bit slave addressing, Start and Stop condition detection, open-drain SDA signaling, and ACK/NACK handshaking.

The design is simulated using Icarus Verilog and verified through waveform analysis in GTKWave.

## 📌 Project Architecture

```text
I2C/
├── rtl/
│   ├── i2c_master.sv
│   ├── i2c_slave.sv
│   └── i2c_top.sv
├── tb/
│   └── i2c_tb.sv
└── README.md
```

## ⚙️ Key Features

- **I2C Master Controller:** Generates Start and Stop conditions and controls communication with the slave.
- **I2C Slave Controller:** Detects bus conditions, recognizes its address, receives data, and responds with acknowledgments.
- **7-Bit Addressing:** Supports standard I2C slave addressing with an additional R/W bit.
- **Open-Drain Bus:** Models SDA signaling using tri-state logic (`1'bz`) and pull-up behavior.
- **Clock Timing Generator:** Divides each I2C bit period into four timing phases.
- **ACK/NACK Handshaking:** Implements acknowledgment handling during address and data transfers.
- **Self-Checking Testbench:** Verifies master-slave communication and received data.
- **Waveform Verification:** Enables inspection of SCL, SDA, address, data, and control signals using GTKWave.

## 🧠 Design Overview

### 1. I2C Master (`i2c_master.sv`)

The master controls the communication sequence and generates the clock and data transitions required for an I2C transaction.

The controller FSM includes the following operations:

1. **IDLE:** Waits for a transaction request.
2. **START:** Generates the I2C Start condition by pulling SDA LOW while SCL is HIGH.
3. **SLAVE ADDRESS:** Transmits the 7-bit slave address, MSB first.
4. **R/W BIT:** Specifies whether the transaction is a read or write operation.
5. **ADDRESS ACK:** Releases SDA and samples the slave's acknowledgment.
6. **DATA TRANSFER:** Transmits the data byte.
7. **DATA ACK:** Samples the acknowledgment after data transmission.
8. **STOP:** Generates the Stop condition by allowing SDA to transition HIGH while SCL is HIGH.

*Note: The exact state names and sequence depend on the RTL implementation.*

### 2. I2C Slave (`i2c_slave.sv`)

The slave monitors the shared bus and responds when the received address matches its configured address.

Its responsibilities include:

- Detecting Start and Stop conditions.
- Receiving the slave address and R/W bit.
- Comparing the received address with its own address.
- Receiving transmitted data.
- Generating ACK/NACK responses.
- Storing the received byte for verification.

### 3. Top Module (`i2c_top.sv`)

The top module integrates the master and slave controllers and connects them through the shared I2C bus.

The SDA line uses open-drain behavior, where devices pull the line LOW or release it to a high-impedance state. A pull-up mechanism allows the bus to return HIGH when no device pulls it LOW.

### 4. Testbench (`i2c_tb.sv`)

The testbench generates the clock and reset signals, initiates I2C transactions, and checks whether the slave receives the expected data.

## 📊 Simulation and Verification

The design is simulated using **Icarus Verilog** and analyzed using **GTKWave**.

### Test Scenarios

The following example transactions illustrate the intended verification scenarios.

| Parameter | Value |
|---|---|
| Slave Address | `7'h2A` |
| Operation | Write |
| First Data Byte | `8'hD4` |
| Second Data Byte | `8'h7E` |

### Expected Testbench Output

```text
================ STARTING I2C BUS TRANSACTIONS ================

[I2C START] Sending Address: 7'h2a | Write Data: 8'hd4
>>> [RESULT] SUCCESS! Byte Transmitted. Slave Rx: 8'hd4 <<<

---------------------------------------------------------------

[I2C START] Sending Address: 7'h2a | Write Data: 8'h7e
>>> [RESULT] SUCCESS! Byte Transmitted. Slave Rx: 8'h7e <<<

---------------------------------------------------------------

================ ALL TESTS COMPLETED ================
```

*Note: This is illustrative expected output. Actual results depend on the testbench and simulation.*

### GTKWave Waveform

The waveform can be used to inspect the I2C transaction, including Start and Stop conditions, clock transitions, address transmission, data transfer, and ACK responses.

**Insert your GTKWave screenshot below.**

<img width="812" height="125" alt="Screenshot 2026-10-16 235158" src="https://github.com/user-attachments/assets/263960cd-42bb-42cf-98c4-6df9c42cce2f" />


## 🛠️ Tools and Technologies

- **SystemVerilog** — RTL design
- **Icarus Verilog** — Compilation and simulation
- **GTKWave** — Waveform visualization
- **Linux / WSL2** — Development environment
- **Git and GitHub** — Version control and project hosting

## 🚀 How to Run the Project

### Prerequisites

Install Icarus Verilog and GTKWave on Ubuntu or WSL2:

```bash
sudo apt update
sudo apt install iverilog gtkwave
```

### 1. Navigate to the Project Directory

```bash
cd ~/Linux/practice/I2C
```

Adjust the path if your project is stored elsewhere.

### 2. Compile the RTL and Testbench

```bash
iverilog -g2012 -o i2c_sim.out \
rtl/i2c_master.sv \
rtl/i2c_slave.sv \
rtl/i2c_top.sv \
tb/i2c_tb.sv
```

### 3. Run the Simulation

```bash
vvp i2c_sim.out
```

### 4. View the Waveform

If the testbench generates `dump.vcd`, open it with GTKWave:

```bash
gtkwave dump.vcd
```

Ensure the testbench includes the appropriate `$dumpfile` and `$dumpvars` statements to generate the waveform file.

## 📚 Concepts Demonstrated

- I2C serial communication
- Master-slave architecture
- Finite state machines (FSMs)
- Serial data transmission and reception
- 7-bit slave addressing
- Start and Stop condition detection
- Open-drain signaling and tri-state logic
- ACK/NACK handshaking
- Clock timing and synchronization
- RTL simulation and waveform debugging

## 🔮 Future Improvements

- Support for I2C read transactions
- Configurable slave addresses
- Clock stretching support
- Arbitration handling for multi-master configurations
- More comprehensive ACK/NACK and error-condition testing
- FPGA synthesis and hardware validation

## 📜 License

This project is intended for educational purposes. Add an appropriate open-source license, such as the MIT License, if you intend to distribute the project under that license.

---

**Developed as a digital design and verification project using SystemVerilog.**
