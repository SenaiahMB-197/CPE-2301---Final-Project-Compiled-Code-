// -----------------------------------------------------------------------------
// seven_seg_driver.sv  --  Picture Perfect photo booth
// Digit multiplexing + per-state display values for the Basys 3 4-digit display.
//
// ASSUMPTIONS (the progress report does not include the display table or the
// interface table -- edit the localparams, the case table, and port widths to
// match your design document):
//   * Same state encoding as main_fsm.sv / led_logic.sv.
//   * Basys 3 display is ACTIVE-LOW: seg[6:0] = {g,f,e,d,c,b,a}, an[3:0] low = on.
//   * clk is the 100 MHz board clock.
//   * secs_left comes from timers (Payment: time left; Countdown: limit = 3,
//     so it shows 3-2-1; Review: 10 s auto-accept).
//   * dollars / needed / change come from credit_logic (0..99).
//
// What each state shows (left digit -> right digit):
//   SEL_PKG       P A C -        SEL_FILTER  F L t r
//   PAYMENT       secs  credit   INSUFFICIENT secs  needed
//   COUNTDOWN     _ _ _ n        (n = secs_left, 3..1)
//   CAPTURE       C A P t        REVIEW      P r secs
//   RECAPTURE        r E t A        PRINT       P r n t
//   CHANGE        C H chg        REFUND      r E credit  (stays until cleared)
//   DONE          d o n E
// -----------------------------------------------------------------------------
module seven_seg_driver #(
    parameter int REFRESH_BITS = 18   // 100 MHz / 2^18 ~ 380 Hz full-display refresh
                                      // (use a small value, e.g. 4, in simulation)
)(
    input  logic       clk,
    input  logic       rst,           // synchronous reset (SW[15])
    input  logic [3:0] state,         // current state from main_fsm
    input  logic [6:0] dollars,       // credit inserted (0..99)
    input  logic [6:0] needed,        // still owed (0..99)
    input  logic [6:0] change,        // change due (0..99)
    input  logic [5:0] secs_left,     // from timers (0..63, shown as 0..99)

    output logic [6:0] seg,           // {g,f,e,d,c,b,a}, active low
    output logic [3:0] an,            // active low, an[0] = rightmost digit
    output logic       dp             // decimal point, active low (kept off)
);

    // ---- state encoding: matches main_fsm.sv ----
    localparam logic [3:0] SEL_PKG      = 4'd0;
    localparam logic [3:0] SEL_FILTER   = 4'd1;
    localparam logic [3:0] PAYMENT      = 4'd2;
    localparam logic [3:0] INSUFFICIENT = 4'd3;
    localparam logic [3:0] REFUND       = 4'd4;
    localparam logic [3:0] COUNTDOWN    = 4'd5;
    localparam logic [3:0] CAPTURE      = 4'd6;
    localparam logic [3:0] REVIEW       = 4'd7;
    localparam logic [3:0] RECAPTURE    = 4'd8;
    localparam logic [3:0] PRINT        = 4'd9;
    localparam logic [3:0] CHANGE       = 4'd10;
    localparam logic [3:0] DONE         = 4'd11;

    // ---- character codes (0..9 are the digits themselves) ----
    localparam logic [4:0] C_BLANK = 5'd10;
    localparam logic [4:0] C_DASH  = 5'd11;
    localparam logic [4:0] C_P     = 5'd12;
    localparam logic [4:0] C_A     = 5'd13;
    localparam logic [4:0] C_C     = 5'd14;
    localparam logic [4:0] C_F     = 5'd15;
    localparam logic [4:0] C_L     = 5'd16;
    localparam logic [4:0] C_T     = 5'd17;  // lowercase t
    localparam logic [4:0] C_R     = 5'd18;  // lowercase r
    localparam logic [4:0] C_E     = 5'd19;
    localparam logic [4:0] C_H     = 5'd20;
    localparam logic [4:0] C_N     = 5'd21;  // lowercase n
    localparam logic [4:0] C_D     = 5'd22;  // lowercase d
    localparam logic [4:0] C_O     = 5'd23;  // lowercase o

    // ---- binary -> two decimal digits (blank the tens digit when zero) ----
    logic [6:0] secs_v;
    logic [4:0] sec_t, sec_o, dol_t, dol_o, need_t, need_o, chg_t, chg_o;

    assign secs_v = {1'b0, secs_left};

    function automatic logic [4:0] tens_char(input logic [6:0] v);
        tens_char = (v < 7'd10) ? C_BLANK : 5'(v / 7'd10);
    endfunction

    function automatic logic [4:0] ones_char(input logic [6:0] v);
        ones_char = 5'(v % 7'd10);
    endfunction

    assign sec_t  = tens_char(secs_v);
    assign sec_o  = ones_char(secs_v);
    assign dol_t  = tens_char(dollars);
    assign dol_o  = ones_char(dollars);
    assign need_t = tens_char(needed);
    assign need_o = ones_char(needed);
    assign chg_t  = tens_char(change);
    assign chg_o  = ones_char(change);

    // ---- per-state display content (depends only on the state + its data) ----
    logic [4:0] d3, d2, d1, d0;   // d3 = leftmost

    always_comb begin
        {d3, d2, d1, d0} = {4{C_BLANK}};
        case (state)
            SEL_PKG:      {d3, d2, d1, d0} = {C_P, C_A, C_C, C_DASH};
            SEL_FILTER:   {d3, d2, d1, d0} = {C_F, C_L, C_T, C_R};
            PAYMENT:      {d3, d2, d1, d0} = {sec_t,  sec_o,  dol_t,  dol_o};
            INSUFFICIENT: {d3, d2, d1, d0} = {sec_t,  sec_o,  need_t, need_o};
            COUNTDOWN:    {d3, d2, d1, d0} = {C_BLANK, C_BLANK, C_BLANK, sec_o};
            CAPTURE:      {d3, d2, d1, d0} = {C_C, C_A, C_P, C_T};
            REVIEW:       {d3, d2, d1, d0} = {C_P, C_R, sec_t, sec_o};
            RECAPTURE:       {d3, d2, d1, d0} = {C_R, C_E, C_T, C_A};
            PRINT:        {d3, d2, d1, d0} = {C_P, C_R, C_N, C_T};
            CHANGE:       {d3, d2, d1, d0} = {C_C, C_H, chg_t, chg_o};
            REFUND:       {d3, d2, d1, d0} = {C_R, C_E, dol_t, dol_o};
            DONE:         {d3, d2, d1, d0} = {C_D, C_O, C_N, C_E};
            default:      {d3, d2, d1, d0} = {4{C_DASH}};   // unused encodings
        endcase
    end

    // ---- digit multiplexing ----
    logic [REFRESH_BITS-1:0] refresh;
    logic [1:0]              sel;
    logic [4:0]              cur;

    always_ff @(posedge clk) begin
        if (rst) refresh <= '0;
        else     refresh <= refresh + 1'b1;
    end

    assign sel = refresh[REFRESH_BITS-1 -: 2];

    always_comb begin
        case (sel)
            2'd0:    begin an = 4'b1110; cur = d0; end
            2'd1:    begin an = 4'b1101; cur = d1; end
            2'd2:    begin an = 4'b1011; cur = d2; end
            default: begin an = 4'b0111; cur = d3; end
        endcase
    end

    // ---- character -> segments (active-high {g,f,e,d,c,b,a}, then inverted) ----
    logic [6:0] pattern;

    always_comb begin
        case (cur)
            5'd0:    pattern = 7'b0111111;
            5'd1:    pattern = 7'b0000110;
            5'd2:    pattern = 7'b1011011;
            5'd3:    pattern = 7'b1001111;
            5'd4:    pattern = 7'b1100110;
            5'd5:    pattern = 7'b1101101;
            5'd6:    pattern = 7'b1111101;
            5'd7:    pattern = 7'b0000111;
            5'd8:    pattern = 7'b1111111;
            5'd9:    pattern = 7'b1101111;
            C_DASH:  pattern = 7'b1000000;
            C_P:     pattern = 7'b1110011;
            C_A:     pattern = 7'b1110111;
            C_C:     pattern = 7'b0111001;
            C_F:     pattern = 7'b1110001;
            C_L:     pattern = 7'b0111000;
            C_T:     pattern = 7'b1111000;
            C_R:     pattern = 7'b1010000;
            C_E:     pattern = 7'b1111001;
            C_H:     pattern = 7'b1110110;
            C_N:     pattern = 7'b1010100;
            C_D:     pattern = 7'b1011110;
            C_O:     pattern = 7'b1011100;
            default: pattern = 7'b0000000;   // blank
        endcase
    end

    assign seg = ~pattern;
    assign dp  = 1'b1;                       // decimal point off

endmodule
