module timers #(
    parameter int CLOCK_HZ = 100_000_000   // Basys 3 clock; use a small value (e.g. 10) in simulation
)(
    input  logic       clk,
    input  logic       reset,
    input  logic       timer_start,   // 1-clk pulse: load limit and start counting
    input  logic [4:0] limit,         // seconds (20/10/3/1 per state)
    output logic       tick,          // 1-clk pulse once per second
    output logic       timeout,       // 1-clk pulse when the timer reaches 0
    output logic [4:0] time_left      // seconds remaining, for the display
);

    logic [26:0] clock_count;         // 27 bits holds up to 134,217,727
    logic        timer_running;

    // 1 Hz tick. A new timer_start restarts the count so the first full
    // second is accurate instead of being cut short by a free-running tick.
    always_ff @(posedge clk) begin
        if (reset) begin
            clock_count <= '0;
            tick        <= 1'b0;
        end else if (timer_start) begin
            clock_count <= '0;
            tick        <= 1'b0;
        end else if (clock_count == CLOCK_HZ - 1) begin
            clock_count <= '0;
            tick        <= 1'b1;
        end else begin
            clock_count <= clock_count + 1'b1;
            tick        <= 1'b0;
        end
    end

    // Timer: loads limit on start, counts down each second, pulses timeout
    // when it runs out (the FSM then moves to the next state).
    always_ff @(posedge clk) begin
        if (reset) begin
            time_left     <= '0;
            timeout       <= 1'b0;
            timer_running <= 1'b0;
        end else begin
            timeout <= 1'b0;

            if (timer_start) begin
                time_left     <= limit;
                timer_running <= 1'b1;
            end else if (tick && timer_running) begin
                if (time_left <= 5'd1) begin
                    time_left     <= '0;
                    timeout       <= 1'b1;
                    timer_running <= 1'b0;
                end else begin
                    time_left <= time_left - 1'b1;
                end
            end
        end
    end

endmodule
