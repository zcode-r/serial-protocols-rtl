////////////////////////////////////////////////////////////////////////////////--
// Module Name: i2c_slave
// Description: I2C Slave responder with Start/Stop framing detector
////////////////////////////////////////////////////////////////////////////////--

module i2c_slave #(
    parameter logic [6:0] SLAVE_ID = 7'b0101010,
    parameter int         WIDTH    = 8
)(
    input  logic       clk, reset,
    input  logic       scl,
    inout  wire        sda,
    output logic [7:0] received_data,
    output logic       data_valid
);

    typedef enum logic [2:0] {
        STATE_IDLE       = 3'b000,
        STATE_SLAVE_ADDR = 3'b001,
        STATE_RW_BIT     = 3'b010,
        STATE_ACK_ADDR   = 3'b011,
        STATE_DATA       = 3'b100,
        STATE_ACK_DATA   = 3'b101
    } slave_state_e;

    slave_state_e state;

    logic [2:0] bit_count;
    logic [6:0] addr_rx;
    logic       rw_rx;
    logic [7:0] data_local;
    logic [7:0] rx_shift;

    logic sda_out;
    logic sda_en;

    assign sda = (sda_en) ? sda_out : 1'bz;

    logic sda_delayed;
    logic start_detected;
    logic stop_detected;

    // Asynchronous Start/Stop Condition Detector Block
    always_ff @(posedge clk or posedge reset) begin
        if (reset) begin
            sda_delayed    <= 1'b1;
            start_detected <= 1'b0;
            stop_detected  <= 1'b0;
        end else begin
            sda_delayed <= sda;
            if (scl == 1'b1 && sda_delayed == 1'b1 && sda == 1'b0) begin
                start_detected <= 1'b1;
                stop_detected  <= 1'b0;
            end else if (scl == 1'b1 && sda_delayed == 1'b0 && sda == 1'b1) begin
                stop_detected  <= 1'b1;
                start_detected <= 1'b0;
            end
        end
    end

    // Slave Sequential Protocol Engine
    always_ff @(posedge scl or posedge reset) begin
        if (reset) begin
            state         <= STATE_IDLE;
            bit_count     <= '0;
            rw_rx         <= 1'b0;
            addr_rx       <= '0;
            received_data <= '0;
            rx_shift      <= '0;
            data_valid    <= 1'b0;
            sda_out       <= 1'b1;
            sda_en        <= 1'b0;
            data_local    <= 8'hA5;
        end else begin
            data_valid <= 1'b0;

            if (stop_detected && (state == STATE_IDLE || state == STATE_SLAVE_ADDR)) begin
                state  <= STATE_IDLE;
                sda_en <= 1'b0;
            end else begin
                case (state)

                    STATE_IDLE: begin
                        bit_count <= '0;
                        sda_en    <= 1'b0;
                        if (start_detected) begin
                            start_detected <= 1'b0;
                            addr_rx[6]     <= sda;
                            bit_count      <= 3'd1;
                            state          <= STATE_SLAVE_ADDR;
                        end
                    end

                    STATE_SLAVE_ADDR: begin
                        sda_en                <= 1'b0;
                        addr_rx[6-bit_count] <= sda;
                        if (bit_count == 6) begin
                            bit_count <= '0;
                            state     <= STATE_RW_BIT;
                        end else begin
                            bit_count <= bit_count + 1'b1;
                        end
                    end

                    STATE_RW_BIT: begin
                        rw_rx <= sda;
                        if (addr_rx == SLAVE_ID) begin
                            sda_en  <= 1'b1;
                            sda_out <= 1'b0; // Send ACK
                            state   <= STATE_ACK_ADDR;
                        end else begin
                            state   <= STATE_IDLE;
                        end
                    end

                    STATE_ACK_ADDR: begin
                        if (rw_rx == 1'b0) begin
                            sda_en <= 1'b0;
                        end else begin
                            sda_en  <= 1'b1;
                            sda_out <= data_local[7];
                        end
                        bit_count <= '0;
                        state     <= STATE_DATA;
                    end

                    STATE_DATA: begin
                        if (rw_rx == 1'b0) begin
                            rx_shift[7-bit_count] <= sda;
                            if (bit_count == 7) begin
                                bit_count <= '0;
                                state     <= STATE_ACK_DATA;
                                sda_en    <= 1'b1;
                                sda_out   <= 1'b0; // Send ACK
                            end else begin
                                sda_en    <= 1'b0;
                                bit_count <= bit_count + 1'b1;
                            end
                        end else begin
                            if (bit_count == 7) begin
                                bit_count <= '0;
                                state     <= STATE_ACK_DATA;
                                sda_en    <= 1'b0;
                            end else begin
                                sda_en    <= 1'b1;
                                sda_out   <= data_local[6-bit_count];
                                bit_count <= bit_count + 1'b1;
                            end
                        end
                    end

                    STATE_ACK_DATA: begin
                        if (rw_rx == 1'b0) begin
                            received_data <= rx_shift;
                            data_valid    <= 1'b1;
                        end
                        sda_en <= 1'b0;
                        state  <= STATE_IDLE;
                    end

                    default: state <= STATE_IDLE;
                endcase
            end
        end
    end

endmodule