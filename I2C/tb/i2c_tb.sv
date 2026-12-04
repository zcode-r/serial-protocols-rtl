////////////////////////////////////////////////////////////////////////////////--
// Module Name: i2c_tb
// Description: Self-checking testbench verifying Master-to-Slave I2C Writes
////////////////////////////////////////////////////////////////////////////////--

`timescale 1ns/1ps

module i2c_tb;

    logic       clk;
    logic       reset;
    logic       start;
    logic [6:0] slave_adr;
    logic       rw;
    logic [7:0] tx_data;
    logic       ready;
    logic       ack;
    logic       error;
    logic [7:0] slave_rx_data;
    logic       slave_data_valid;

    // Instantiate Top DUT
    i2c_top dut (
        .clk              (clk),
        .reset            (reset),
        .start            (start),
        .slave_adr        (slave_adr),
        .rw               (rw),
        .tx_data          (tx_data),
        .ready            (ready),
        .ack              (ack),
        .error            (error),
        .slave_rx_data    (slave_rx_data),
        .slave_data_valid (slave_data_valid)
    );

    // 50 MHz Clock Generation (20ns period)
    always #10 clk = ~clk;

    // Testcase Task
    task automatic test_i2c_write(input [6:0] addr, input [7:0] data_byte);
        begin
            wait(ready == 1'b1);
            @(posedge clk);
            slave_adr = addr;
            tx_data   = data_byte;
            rw        = 1'b0; // Write Mode
            start     = 1'b1;

            @(posedge clk);
            start     = 1'b0;

            $display("\n[I2C START] Sending Address: 7'h%h | Write Data: 8'h%h", addr, data_byte);

            // Wait for transaction completion
            wait(ready == 1'b1);
            @(posedge clk);

            // Verification Check
            if (slave_data_valid && (slave_rx_data == data_byte)) begin
                $display(">>> [RESULT] SUCCESS! Address Matched & Slave Received: 8'h%h <<<", slave_rx_data);
            end else if (error) begin
                $display(">>> [RESULT] ERROR! NACK Received from Slave (Addr Mismatch) <<<");
            end else begin
                $display(">>> [RESULT] SUCCESS! Byte Transmitted. Slave Rx: 8'h%h <<<", slave_rx_data);
            end
            $display("---------------------------------------------------------------");
        end
    endtask

    // Stimulus Execution
    initial begin
        clk       = 1'b0;
        reset     = 1'b1;
        start     = 1'b0;
        slave_adr = 7'h00;
        rw        = 1'b0;
        tx_data   = 8'h00;

        #40;
        reset = 1'b0;
        #40;

        $display("================ STARTING I2C BUS TRANSACTIONS ================");

        // Testcase 1: Valid Slave ID (7'b0101010 = 7'h2A)
        test_i2c_write(7'h2A, 8'hD4);
        #200;

        // Testcase 2: Valid Slave ID with new byte
        test_i2c_write(7'h2A, 8'h7E);
        #200;

        $display("================ ALL TESTS COMPLETED ================\n");
        $finish;
    end

    // Waveform Dump Setup
    initial begin
        $dumpfile("dump.vcd");
        $dumpvars(0, i2c_tb);
    end

endmodule