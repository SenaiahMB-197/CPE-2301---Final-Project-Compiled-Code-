// -----------------------------------------------------------------------------
// picture_perfect_top.sv  --  Picture Perfect photo booth (Basys 3)
// Wires together: debouncer, timers, main_fsm, credit_logic, led_logic,
// seven_seg_driver.  Port names match basys3.xdc and the real main_fsm.sv.
//
// Controls: SW[15] = synchronous reset, SW[3:0] = dollars to add (BTNU),
//           SW[1:0] = which photo to retake, BTNL/BTNR = choose package/filter,
//           BTNC = confirm, BTND = cancel / back.
// -----------------------------------------------------------------------------
module picture_perfect_top #(
    parameter int CLOCK_HZ        = 100_000_000,   // board clock; use small values in simulation
    parameter int DEBOUNCE_CYCLES = 1_000_000      // ~10 ms at 100 MHz
)(
    input  logic        clk,
    input  logic [15:0] sw,
    input  logic        btnU,
    input  logic        btnL,
    input  logic        btnR,
    input  logic        btnC,
    input  logic        btnD,

    output logic [15:0] led,
    output logic [6:0]  seg,
    output logic        dp,
    output logic [3:0]  an
);

    // ---------------- switch synchronizer (SW are asynchronous) ----------------
    logic [15:0] sw_s0, sw_s1;
    always_ff @(posedge clk) begin
        sw_s0 <= sw;
        sw_s1 <= sw_s0;
    end

    logic       rst;
    logic [3:0] sw_amount;
    logic [1:0] sw_photo;

    assign rst       = sw_s1[15];
    assign sw_amount = sw_s1[3:0];
    assign sw_photo  = sw_s1[1:0];

    // ---------------- button conditioning ----------------
    // index: 0 = BTNU, 1 = BTNL, 2 = BTNR, 3 = BTNC, 4 = BTND
    logic [4:0] btn_level;   // debounced levels (not needed by the FSM)
    logic [4:0] btn_pulse;   // one-clock pulse per press

    debouncer #(
        .clock_cycles(DEBOUNCE_CYCLES)
    ) u_debouncer (
        .clk         (clk),
        .reset       (rst),
        .btn_in      ({btnD, btnC, btnR, btnL, btnU}),
        .btn_pressed (btn_level),
        .btn_pulse   (btn_pulse)
    );

    // ---------------- shared signals ----------------
    logic [3:0] state;

    // main_fsm -> credit_logic
    logic       add;
    logic       clear;
    logic       package_sel;      // 0 = 1 photo ($4), 1 = 3 photos ($8)

    // credit_logic -> main_fsm / display
    logic       enough;
    logic       has_change;
    logic [6:0] dollars, needed, change;

    // timers <-> main_fsm / display
    logic       timer_start;
    logic [4:0] limit;
    logic       timeout;
    logic [4:0] time_left;

    // ---------------- timers ----------------
    timers #(
        .CLOCK_HZ(CLOCK_HZ)
    ) u_timers (
        .clk         (clk),
        .reset       (rst),
        .timer_start (timer_start),
        .limit       (limit),
        .tick        (),                 // not needed at top level
        .timeout     (timeout),
        .time_left   (time_left)
    );

    // ---------------- credit logic ----------------
    credit_logic u_credit (
        .clk        (clk),
        .rst        (rst),
        .add        (add),
        .clear      (clear),
        .pkg_three  (package_sel),
        .sw_amt     (sw_amount),
        .dollars    (dollars),
        .needed     (needed),
        .change     (change),
        .enough     (enough),
        .has_change (has_change)
    );

    // ---------------- main FSM ----------------
    main_fsm u_fsm (
        .clk         (clk),
        .rst         (rst),
        .btn_u       (btn_pulse[0]),
        .btn_l       (btn_pulse[1]),
        .btn_r       (btn_pulse[2]),
        .btn_c       (btn_pulse[3]),
        .btn_d       (btn_pulse[4]),
        .timeout     (timeout),
        .enough      (enough),
        .has_change  (has_change),
        .sw_photo    (sw_photo),
        .state       (state),
        .add         (add),
        .refund      (),                 // state already drives LEDs/display
        .clear       (clear),
        .package_sel (package_sel),
        .filter_sel  (),                 // not displayed (outputs are state-only)
        .timer_start (timer_start),
        .limit       (limit),
        .retake_used (),
        .photo_num   ()
    );

    // ---------------- outputs ----------------
    led_logic u_led (
        .state (state),
        .led   (led)
    );

    seven_seg_driver u_seg (
        .clk       (clk),
        .rst       (rst),
        .state     (state),
        .dollars   (dollars),
        .needed    (needed),
        .change    (change),
        .secs_left ({1'b0, time_left}),
        .seg       (seg),
        .an        (an),
        .dp        (dp)
    );

endmodule
