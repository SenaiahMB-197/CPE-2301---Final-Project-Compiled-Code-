module debouncer #(
    parameter int clock_cycles = 1000000   // ~10 ms at 100 MHz
)(
    input  logic       clk,
    input  logic       reset,
    input  logic [4:0] btn_in,
    output logic [4:0] btn_pressed,
    output logic [4:0] btn_pulse
);

    logic [4:0]  sync0, sync1;
    logic [19:0] stable_cnt [5];      // 20 bits holds up to 1,048,575
    logic [4:0]  btn_pressed_prev;

    // Two-flop synchronizer
    always_ff @(posedge clk) begin
        if (reset) begin
            sync0 <= '0;
            sync1 <= '0;
        end else begin
            sync0 <= btn_in;
            sync1 <= sync0;
        end
    end

    // Per-button debounce: accept a new level only after it has been
    // stable for clock_cycles clocks
    always_ff @(posedge clk) begin
        if (reset) begin
            for (int i = 0; i < 5; i++) begin
                stable_cnt[i]  <= '0;
                btn_pressed[i] <= 1'b0;
            end
        end else begin
            for (int i = 0; i < 5; i++) begin
                if (sync1[i] == btn_pressed[i]) begin
                    stable_cnt[i] <= '0;                 // no change pending
                end else if (stable_cnt[i] == clock_cycles - 1) begin
                    btn_pressed[i] <= sync1[i];          // held long enough
                    stable_cnt[i]  <= '0;
                end else begin
                    stable_cnt[i]  <= stable_cnt[i] + 1'b1;
                end
            end
        end
    end

    // One-clock pulse on each press (rising edge of the debounced level)
    always_ff @(posedge clk) begin
        if (reset) btn_pressed_prev <= '0;
        else       btn_pressed_prev <= btn_pressed;
    end

    assign btn_pulse = btn_pressed & ~btn_pressed_prev;

endmodule
