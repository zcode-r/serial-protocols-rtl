////////////////////////////////////////////////////////////////////////////////--
// Module Name: i2c_master
// Description: FSM-driven I2C Master with 4-quarter bit timing and ACK sampling
////////////////////////////////////////////////////////////////////////////////--

module i2c_master #(
    parameter int WIDTH = 8
)(
    input  logic       clk, reset,
    input  logic       start,
    input  logic [6:0] slave_adr,
    input  logic       rw,
    output logic       ack,
    input  logic [7:0] tx_data,
    output logic       ready,
    output logic       error,
    output logic       scl,
    inout  wire        sda
);

    typedef enum logic [2:0] {
        STATE_IDLE       = 3'b000,
        STATE_START      = 3'b001,
        STATE_SLAVE_ADDR = 3'b010,
        STATE_RW_BIT     = 3'b011,
        STATE_ACK_ADDR   = 3'b100,
        STATE_DATA       = 3'b101,
        STATE_ACK_DATA   = 3'b110,
        STATE_STOP       = 3'b111
    } master_state_e;

    master_state_e state;

    logic [3:0] clk_count;
    logic [2:0] bit_count;

    logic [6:0] addr_shift;
    logic       rw_shift;
    logic [7:0] tx_shift;
    logic [7:0] rx_data;

    logic sda_out;
    logic sda_en;

    // Open-Drain Driver Assignment
    assign sda = (sda_en) ? sda_out : 1'bz;

    // Master FSM Engine
    always_ff @(posedge clk or posedge reset) begin
        if (reset) begin
            state      <= STATE_IDLE;
            clk_count  <= '0;
            bit_count  <= '0;
            scl        <= 1'b1;
            sda_en     <= 1'b1;
            sda_out    <= 1'b1;
            error      <= 1'b0;
            ack        <= 1'b0;
            addr_shift <= '0;
            tx_shift   <= '0;
            rw_shift   <= 1'b0;
            rx_data    <= '0;
        end else begin
            case (state)

                STATE_IDLE: begin
                    clk_count <= '0;
                    bit_count <= '0;
                    scl       <= 1'b1;
                    sda_en    <= 1'b1;
                    sda_out   <= 1'b1;
                    if (start) begin
                        addr_shift <= slave_adr;
                        tx_shift   <= tx_data;
                        rw_shift   <= rw;
                        state      <= STATE_START;
                    end
                end

                STATE_START: begin
                    if (clk_count == 3) begin
                        clk_count <= '0;
                        state     <= STATE_SLAVE_ADDR;
                    end else begin
                        clk_count <= clk_count + 1'b1;
                    end

                    if (clk_count == 0 || clk_count == 1) begin
                        scl     <= 1'b1;
                        sda_out <= 1'b0;
                        sda_en  <= 1'b1;
                    end else begin
                        scl     <= 1'b0;
                        sda_out <= 1'b0;
                    end
                end

                STATE_SLAVE_ADDR: begin
                    if (clk_count == 3) begin
                        clk_count <= '0;
                        if (bit_count == 6) begin
                            bit_count <= '0;
                            state     <= STATE_RW_BIT;
                        end else begin
                            bit_count <= bit_count + 1'b1;
                        end
                    end else begin
                        clk_count <= clk_count + 1'b1;
                    end

                    if (clk_count == 0 || clk_count == 1) begin
                        scl     <= 1'b0;
                        sda_en  <= 1'b1;
                        sda_out <= addr_shift[6 - bit_count];
                    end else begin
                        scl <= 1'b1;
                    end
                end

                STATE_RW_BIT: begin
                    if (clk_count == 3) begin
                        clk_count <= '0;
                        state     <= STATE_ACK_ADDR;
                    end else begin
                        clk_count <= clk_count + 1'b1;
                    end

                    if (clk_count == 0 || clk_count == 1) begin
                        scl     <= 1'b0;
                        sda_out <= rw_shift;
                        sda_en  <= (rw_shift == 1'b1) ? 1'b0 : 1'b1;
                    end else begin
                        scl <= 1'b1;
                        if (rw_shift == 1'b1) sda_en <= 1'b0;
                    end
                end

                STATE_ACK_ADDR: begin
                    if (clk_count == 3) begin
                        clk_count <= '0;
                        if (error) state <= STATE_STOP;
                        else       state <= STATE_DATA;
                    end else begin
                        clk_count <= clk_count + 1'b1;
                    end

                    if (clk_count == 0 || clk_count == 1) begin
                        scl    <= 1'b0;
                        sda_en <= 1'b0;
                    end else begin
                        scl <= 1'b1;
                        if (clk_count == 2) begin
                            if (sda == 1'b1) begin
                                error <= 1'b1;
                                ack   <= 1'b0;
                            end else begin
                                error <= 1'b0;
                                ack   <= 1'b1;
                            end
                        end
                    end
                end

                STATE_DATA: begin
                    if (clk_count == 3) begin
                        clk_count <= '0;
                        if (bit_count == 7) begin
                            bit_count <= '0;
                            state     <= STATE_ACK_DATA;
                        end else begin
                            bit_count <= bit_count + 1'b1;
                        end
                    end else begin
                        clk_count <= clk_count + 1'b1;
                    end

                    if (clk_count == 0 || clk_count == 1) begin
                        scl <= 1'b0;
                        if (rw_shift == 1'b0) begin
                            sda_en  <= 1'b1;
                            sda_out <= tx_shift[7 - bit_count];
                        end else begin
                            sda_en <= 1'b0;
                        end
                    end else begin
                        scl <= 1'b1;
                        if (rw_shift == 1'b1 && clk_count == 2) begin
                            rx_data[7 - bit_count] <= sda;
                        end
                    end
                end

                STATE_ACK_DATA: begin
                    if (clk_count == 3) begin
                        clk_count <= '0;
                        state     <= STATE_STOP;
                    end else begin
                        clk_count <= clk_count + 1'b1;
                    end

                    if (clk_count == 0 || clk_count == 1) begin
                        scl <= 1'b0;
                        if (rw_shift == 1'b0) begin
                            sda_en <= 1'b0;
                        end else begin
                            sda_en  <= 1'b1;
                            sda_out <= 1'b1;
                        end
                    end else begin
                        scl <= 1'b1;
                        if (rw_shift == 1'b0 && clk_count == 2) begin
                            if (sda == 1'b1) begin
                                error <= 1'b1;
                                ack   <= 1'b0;
                            end else begin
                                error <= 1'b0;
                                ack   <= 1'b1;
                            end
                        end
                    end
                end

                STATE_STOP: begin
                    if (clk_count == 3) begin
                        clk_count <= '0;
                        state     <= STATE_IDLE;
                    end else begin
                        clk_count <= clk_count + 1'b1;
                    end

                    if (clk_count == 0 || clk_count == 1) begin
                        scl     <= 1'b0;
                        sda_en  <= 1'b1;
                        sda_out <= 1'b0;
                    end else if (clk_count == 2) begin
                        scl     <= 1'b1;
                        sda_out <= 1'b0;
                    end else begin
                        scl     <= 1'b1;
                        sda_out <= 1'b1;
                    end
                end

                default: state <= STATE_IDLE;
            endcase
        end
    end

    always_comb begin
        ready = (state == STATE_IDLE);
    end

endmodule