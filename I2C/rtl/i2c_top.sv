////////////////////////////////////////////////////////////////////////////////--
// Module Name: i2c_top
// Description: Top-level wrapper instantiating Master and Slave with Pull-Up SDA
////////////////////////////////////////////////////////////////////////////////--

module i2c_top (
    input  logic       clk, reset,
    input  logic       start,
    input  logic [6:0] slave_adr,
    input  logic       rw,
    input  logic [7:0] tx_data,
    output logic       ready,
    output logic       ack,
    output logic       error,
    output logic [7:0] slave_rx_data,
    output logic       slave_data_valid
);

    logic scl;
    wire  sda;

    // Pull-up resistor emulation on SDA line (weak1 drives 1 when idle/tri-stated)
    pullup(sda);

    i2c_master #(.WIDTH(8)) master_inst (
        .clk       (clk),
        .reset     (reset),
        .start     (start),
        .slave_adr (slave_adr),
        .rw        (rw),
        .ack       (ack),
        .tx_data   (tx_data),
        .ready     (ready),
        .error     (error),
        .scl       (scl),
        .sda       (sda)
    );

    i2c_slave #(
        .SLAVE_ID (7'b0101010),
        .WIDTH    (8)
    ) slave_inst (
        .clk           (clk),
        .reset         (reset),
        .scl           (scl),
        .sda           (sda),
        .received_data (slave_rx_data),
        .data_valid    (slave_data_valid)
    );

endmodule