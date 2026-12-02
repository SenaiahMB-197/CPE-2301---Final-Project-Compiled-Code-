`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/23/2026 07:48:40 PM
// Design Name: 
// Module Name: tb_main_fsm
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////
//started 11/24/26 by lupe 

module tb_main_fsm;
reg clk = 1'b0; //gives starting value of 1 
reg rst = 1'b0;
reg [4:0] btns = 5'b00000; 
reg timeout = 1'b0;
reg enough = 1'b0;
reg has_change = 1'b0;
reg [1:0] sw_photo = 2'b00; //picks which photo to retake

wire [3:0] state;
wire add, refund, clear;
wire package_sel, filter_sel, timer_start, retake_used;
wire [4:0] limit;
wire [1:0] photo_num;

always #5 clk = ~clk; //repetedly waits 5 ns and flips clk between 0 and 1, which creates a rising edge evert 10 ns which lets the FSM update

main_fsm dut( // device under test, copt of mainfsm that testbench is testing, has all the connections 
               // all the connections matter becuase they tell the testbecmnh how to interact with the FSM
               //all alr established in main
    .clk(clk),
    .rst(rst),
    
    .btn_u(btns[0]),
    .btn_l(btns[1]),
    .btn_r(btns[2]),
    .btn_c(btns[3]),
    .btn_d(btns[4]),
    
    .timeout(timeout),
    .enough(enough),
    .has_change(has_change),
    .sw_photo(sw_photo),
    
    .state(state),
    .add(add),
    .refund(refund),
    .clear(clear),
    .package_sel(package_sel),
    .timer_start(timer_start),
    .limit(limit),
    .filter_sel(filter_sel),
    .retake_used(retake_used),
    .photo_num(photo_num)
);

initial begin
    btns = 5'b00000;
    timeout = 1'b0;
    enough = 1'b0;
    has_change = 1'b0;
    sw_photo = 2'b00;
  
rst = 1'b1;
repeat(2) @(negedge clk);
rst = 1'b0; //holds reset thru 2 clock cycles then releases it

//this tests 
@(posedge clk);
#1
if(state !== 4'b0000)
    $display("Fail: reset didnt enter select_pkg");
    else
    $display("pass!:reset entered select_pkg");

//this tests that the right button goes into the three photo package 
@(negedge clk);
btns[2] = 1'b1; //press right
@(negedge clk);
btns[2] = 1'b0; //release right 
#1;

if(package_sel !== 1'b1)begin
    $display("Fail: right did not select the three photo package");
    $finish;
    end
    else begin
    $display("pass! right did select the three photo package");
    end

//this will test the left button
@(negedge clk);//pressing left
btns[1] = 1'b1; 
@(negedge clk);
btns[1] = 1'b0; //releasing left
#1;

if(package_sel !== 1'b0)begin
    $display("Fail: left did not select the one photo package");
    $finish;
    end
    else begin
    $display("pass! left did select the one photo package");
    end
 
//checking the center  changing at the falling edge so its alr stable when the next rising edge arrives
@(negedge clk);//pressing center
btns[3] = 1'b1; 
@(negedge clk);
btns[3] = 1'b0; //releasing center
#1; 

@(posedge clk);
#1;
if (state !== 4'b0001) begin
    $display("Fail: Center did not move to select filter");
    $finish;
end else begin
    $display("Pass: Center moved to select filter");
end

//this tests that the right button selects color
@(negedge clk);
btns[2] = 1'b1; //press right
@(negedge clk);
btns[2] = 1'b0; //release right 
#1;

if(filter_sel !== 1'b1)begin
    $display("Fail: right did not select the color photo package");
    $finish;
    end
    else begin
    $display("pass! right did select the color photo package");
    end

//this will test the left button selects the black and white package
@(negedge clk);//pressing left
btns[1] = 1'b1; 
@(negedge clk);
btns[1] = 1'b0; //releasing left
#1;

if(filter_sel !== 1'b0)begin
    $display("Fail: left did not select the black and white photo package");
    $finish;
    end
    else begin
        $display("pass! Left selected the black-and-white filter");
    end

// Center should move the FSM from SELECT_FILTER to PAYMENT.
@(negedge clk);
btns[3] = 1'b1; // press Center
@(negedge clk);
btns[3] = 1'b0; // release Center
@(posedge clk);
#1;
if (state !== 4'b0010) begin
    $display("Fail: Center did not move to payment");
    $finish;
end else begin
    $display("pass! Center moved to payment");
end


@(negedge  clk);
btns[0] = 1'b1;
#1

if (add !== 1'b1) begin
    $display ("failed, up didnt m ake add high");
    $finish;
    end else begin
    $display("pass, up did make add go to high");
    end 

    //then test that up shouldnt change state in patment

@(posedge clk);
#1;
    if (state !== 4'b0010) begin
    $display("failed up did change the state out of payment");
    $finish;
end

@(negedge clk);
btns[0] = 1'b0;
#1;

if (add !== 1'b0) begin
    $display("fail: add didnt go low after up was released");
    $finish;
end

//now we need to test what happens in payemnt
//if you try to continue, in payment when you press cemter
// if enough == 1 >> goes to countdown
// if enough // 0 >> goes to insufficient 
//if you press down then you timeout == 1 and it sends to refund,
// Center should move the FSM from SELECT_FILTER to PAYMENT.

//enough is 0 so center in payment goes to insufficient
@(negedge clk);
btns[3] = 1'b1; // press Center
@(posedge clk);
#1

if (state !== 4'b0011) begin
    $display("fail,center did not return to insuffiecient");
    $finish;
  end else begin
  $display("pass! center did return to insuffiecient");
  end
  
//release center before tessting iup
@(negedge clk);
btns[3] = 1'b0;  

//in insufficient up should return the fsm to payment
@(negedge clk);
btns[0] = 1'b1; // press Center
@(posedge clk);
#1
if (state !== 4'b0010) begin
    $display("fail: up did not move to payment");
    $finish;
end else begin
    $display("pass! up moved to payment");
end
  

@(negedge clk);
btns[0] = 1'b0; //releasing up

//press down while in payment and checks that the fsm enters refund
@(negedge clk);
btns[4] = 1'b1;
@(posedge clk);
#1; // Wait for the state and refund output to update after the clock edge.

if (state !== 4'b0100 || refund !== 1'b1) begin
    $display("fail: down did not move to refund");
    $finish;
end else begin
    $display("pass! down moved to reund");
end

@(negedge clk);
btns[4] = 1'b0; //release down

//check that timeout sends back to select package
@(negedge clk);
timeout = 1'b1;

@(posedge clk);
#1; 
if (state !== 4'b0000) begin
    $display("fail: refund timeout did not return to select package");
    $finish;
end

@(negedge clk);
timeout = 1'b0;

//press center
@(negedge clk);
btns[3] = 1'b1; //press  center
@(negedge clk);
btns[3] = 1'b0; //release center
@(posedge clk);
#1;

//when press center again go from select filter go to payment
if (state !== 4'b0001) begin
    $display("FAIL: Center did not move to SELECT_FILTER");
    $finish;
end else begin
    $display("PASS: Center moved to SELECT_FILTER");
end


@(negedge clk);
btns[3] = 1'b1; //press  center
@(negedge clk);
btns[3] = 1'b0; //release center
@(posedge clk);
#1;

if (state !== 4'b0010)begin
    $display("fail did not return to payment");
    $finish;
end

//now test timeout while in payment
@(negedge clk);
timeout = 1'b1;

@(posedge  clk);
#1

// Check that the FSM entered REFUND and the refund output is high.
if (state !== 4'b0100 || refund !== 1'b1) begin
 ////get the numbers 
    $display("fail: timeout did not enter refund");
    $finish;
end else begin
    $display("pass! timeout did enter redund");
end

@(negedge clk); 
timeout = 1'b0;

//--------------------------------------------------------------------------------------//
//three photo tests
// The last test left us in REFUND with timeout high.
// Turn it off first.
@(negedge clk);
timeout = 1'b0;

// Pulse timeout while in REFUND to return to SELECT_PKG.
@(negedge clk);
timeout = 1'b1;
@(posedge clk);
#1;
if (state !== 4'b0000) begin
    $display("FAIL: REFUND timeout did not return to SELECT_PKG");
    $finish;
end else begin
    $display("PASS: REFUND timeout returned to SELECT_PKG");
end

// Turn timeout off.
@(negedge clk);
timeout = 1'b0;

// Choose the three-photo package with Right.
@(negedge clk);
btns[2] = 1'b1;
@(negedge clk);
btns[2] = 1'b0;
#1;
if (package_sel !== 1'b1) begin
    $display("FAIL: Right did not choose the three-photo package");
    $finish;
end

// Center: SELECT_PKG -> SELECT_FILTER.
@(negedge clk);
btns[3] = 1'b1;
@(negedge clk);
btns[3] = 1'b0;
@(posedge clk);
#1;
if (state !== 4'b0001) begin
    $display("FAIL: did not enter SELECT_FILTER");
    $finish;
end

// Center: SELECT_FILTER -> PAYMENT.
@(negedge clk);
btns[3] = 1'b1;
@(negedge clk);
btns[3] = 1'b0;
@(posedge clk);
#1;
if (state !== 4'b0010) begin
    $display("FAIL: did not enter PAYMENT");
    $finish;
end

// enough=1 means Center in PAYMENT should enter COUNTDOWN.
@(negedge clk);
enough = 1'b1;
btns[3] = 1'b1;
@(posedge clk);
#1;
if (state !== 4'b0101) begin
    $display("FAIL: enough payment did not enter COUNTDOWN");
    $finish;
end else begin
    $display("PASS: enough payment entered COUNTDOWN");
end

// Release Center.
@(negedge clk);
btns[3] = 1'b0;

// Photo 1: COUNTDOWN timeout -> CAPTURE.
@(negedge clk);
timeout = 1'b1;
@(posedge clk);
#1;
if (state !== 4'b0110) begin
    $display("FAIL: COUNTDOWN did not enter CAPTURE");
    $finish;
end
@(negedge clk);
timeout = 1'b0;

// Photo 1 capture: should advance to photo 2 and return to COUNTDOWN.
@(negedge clk);
timeout = 1'b1;
@(posedge clk);
#1;
if (state !== 4'b0101 || photo_num !== 2'd2) begin
    $display("FAIL: first capture did not advance to photo 2");
    $finish;
end
@(negedge clk);
timeout = 1'b0;

// Photo 2: COUNTDOWN timeout -> CAPTURE.
@(negedge clk);
timeout = 1'b1;
@(posedge clk);
#1;
if (state !== 4'b0110) begin
    $display("FAIL: second COUNTDOWN did not enter CAPTURE");
    $finish;
end
@(negedge clk);
timeout = 1'b0;

// Photo 2 capture: should advance to photo 3 and return to COUNTDOWN.
@(negedge clk);
timeout = 1'b1;
@(posedge clk);
#1;
if (state !== 4'b0101 || photo_num !== 2'd3) begin
    $display("FAIL: second capture did not advance to photo 3");
    $finish;
end
@(negedge clk);
timeout = 1'b0;

// Photo 3: COUNTDOWN timeout -> CAPTURE.
@(negedge clk);
timeout = 1'b1;
@(posedge clk);
#1;
if (state !== 4'b0110) begin
    $display("FAIL: third COUNTDOWN did not enter CAPTURE");
    $finish;
end
@(negedge clk);
timeout = 1'b0;

// Photo 3 is the last one, so capture should lead to REVIEW.
@(negedge clk);
timeout = 1'b1;
@(posedge clk);
#1;
if (state !== 4'b0111 || photo_num !== 2'd3) begin
    $display("FAIL: last capture did not enter REVIEW");
    $finish;
end else begin
    $display("PASS: three photos advanced to REVIEW");
end
@(negedge clk);
timeout = 1'b0;

///-------------------------------------//

// In REVIEW, Center accepts the photos and moves to PRINT.
@(negedge clk);
btns[3] = 1'b1; // press Center

@(posedge clk);
#1;
if (state !== 4'b1001) begin
    $display("FAIL: Center did not move from REVIEW to PRINT");
    $finish;
end else begin
    $display("PASS: Center moved from REVIEW to PRINT");
end

// Release Center.
@(negedge clk);
btns[3] = 1'b0;

//-----------------------------------------------------------------------------//

// has_change starts at 0, so timeout in PRINT should go to DONE.
@(negedge clk);
timeout = 1'b1;

@(posedge clk);
#1;
if (state !== 4'b1011) begin
    $display("fail: print did not move to done when there was no change");
    $finish;
end else begin
    $display("pass! print moved to done with no change");
end

// Release this timeout pulse.
@(negedge clk);
timeout = 1'b0;

// In DONE, timeout should assert clear and return to SELECT_PKG.
@(negedge clk);
timeout = 1'b1;

#1; // Check clear while the FSM is still in DONE.
if (clear !== 1'b1) begin
    $display("fail: clear did not assert in done during timeout");
    $finish;
end

@(posedge clk);
#1;
if (state !== 4'b0000 ||
    package_sel !== 1'b0 ||
    filter_sel !== 1'b0 ||
    photo_num !== 2'd1 ||
    retake_used !== 1'b0) begin
    $display("failed: DONE timeout did not return to SELECT_PKG and clear the session");
    $finish;
end else begin
    $display("pass! DONE timeout returned to SELECT_PKG and cleared the session");
end

// Release timeout.
@(negedge clk);
timeout = 1'b0;

//---------------------------------------------------------------------------------------------//
//center moving from slt pkg to slt fltr

@(negedge clk);
btns[3] = 1'b1; // press Center
@(posedge clk);
#1;

if (state !== 4'b0001) begin /// if state is not equal to select filter 
    $display("failed: did not enter select filter");
    $finish;
end

@(negedge clk);
btns[3] = 1'b0; // release Center

// select filter should then move to payment
@(negedge clk);
btns[3] = 1'b1; // press Center
@(posedge clk);
#1;
if (state !== 4'b0010) begin //if center does not enter payment
    $display("failed: did not enter payment");
    $finish;
end
@(negedge clk);
btns[3] = 1'b0; // release Center

// Set enough=0. Center in PAYMENT should move to insufficient.
@(negedge clk);
enough = 1'b0;
btns[3] = 1'b1; // press Center
@(posedge clk);
#1;
if (state !== 4'b0011) begin //state does not equal insufficient
    $display("failed: did not enter insufficient");
    $finish;
end else begin
    $display("passed! Center moved to insufficient");
end
@(negedge clk);
btns[3] = 1'b0; // release Center

// Timeout in insufficient should move to refund.
@(negedge clk);
timeout = 1'b1;
@(posedge clk);
#1;
if (state !== 4'b0100 || refund !== 1'b1) begin
    $display("failed: insufficient timeout did not enter refund");
    $finish;
end else begin
    $display("passed! insufficient timeout entered refund");
end
@(negedge clk);
timeout = 1'b0; // release timeout

//----------------------------------------------------------------------------------------//
//look over this//
//----------------------------------------------------------------------------------------//
// We are in REFUND. Timeout returns the FSM to SELECT_PKG
// and clears the previous session.
@(negedge clk);
timeout = 1'b1;
@(posedge clk);
#1;
if (state !== 4'b0000 || package_sel !== 1'b0) begin
    $display("FAIL: REFUND timeout did not return to SELECT_PKG and clear package");
    $finish;
end
@(negedge clk);
timeout = 1'b0;

// The default package is the one-photo package.
// Center moves SELECT_PKG to SELECT_FILTER.
@(negedge clk);
btns[3] = 1'b1;
@(posedge clk);
#1;
if (state !== 4'b0001) begin
    $display("FAIL: did not enter SELECT_FILTER");
    $finish;
end
@(negedge clk);
btns[3] = 1'b0;

// Center moves SELECT_FILTER to PAYMENT.
@(negedge clk);
btns[3] = 1'b1;
@(posedge clk);
#1;
if (state !== 4'b0010) begin
    $display("FAIL: did not enter PAYMENT");
    $finish;
end
@(negedge clk);
btns[3] = 1'b0;

// With enough=1, Center moves PAYMENT to COUNTDOWN.
@(negedge clk);
enough = 1'b1;
btns[3] = 1'b1;
@(posedge clk);
#1;
if (state !== 4'b0101) begin
    $display("FAIL: enough payment did not enter COUNTDOWN");
    $finish;
end
@(negedge clk);
btns[3] = 1'b0;

// Timeout moves COUNTDOWN to CAPTURE.
@(negedge clk);
timeout = 1'b1;
@(posedge clk);
#1;
if (state !== 4'b0110) begin
    $display("FAIL: COUNTDOWN did not enter CAPTURE");
    $finish;
end
@(negedge clk);
timeout = 1'b0;

// This is the only photo. Its capture should go directly to REVIEW.
@(negedge clk);
timeout = 1'b1;
@(posedge clk);
#1;
if (state !== 4'b0111 || photo_num !== 2'd1) begin
    $display("FAIL: one-photo capture did not enter REVIEW with photo_num 1");
    $finish;
end else begin
    $display("PASS: one-photo capture entered REVIEW");
end
@(negedge clk);
timeout = 1'b0;

//----------------------------------------------------------------------------------------------------------//
//timeout should  move the FSM to PRINT.
@(negedge clk);
timeout = 1'b1;

@(posedge clk);
#1;
if (state !== 4'b1001) begin
    $display("failed: review timeout did not enter prin");
    $finish;
end else begin
    $display("passed: reviwe timeout entered print");
end

// Release timeout.
@(negedge clk);
timeout = 1'b0;

//----------------------------------------------------------------------------------------------------------//
// The REVIEW-timeout test left us in PRINT.
// With has_change=0, timeout in PRINT should move to DONE.
@(negedge clk);
has_change = 1'b0;
timeout = 1'b1;
@(posedge clk);
#1;
if (state !== 4'b1011) begin
    $display("FAIL: PRINT did not move to DONE");
    $finish;
end
@(negedge clk);
timeout = 1'b0;

// Timeout in DONE returns to SELECT_PKG and clears the session.
@(negedge clk);
timeout = 1'b1;
@(posedge clk);
#1;
if (state !== 4'b0000) begin
    $display("FAIL: DONE did not return to SELECT_PKG");
    $finish;
end
@(negedge clk);
timeout = 1'b0;

// Select the three-photo package.
@(negedge clk);
btns[2] = 1'b1; // press Right
@(posedge clk);
#1;
if (package_sel !== 1'b1) begin
    $display("FAIL: did not select the three-photo package");
    $finish;
end
@(negedge clk);
btns[2] = 1'b0; // release Right

// Center: SELECT_PKG -> SELECT_FILTER.
@(negedge clk);
btns[3] = 1'b1;
@(posedge clk);
#1;
if (state !== 4'b0001) begin
    $display("FAIL: did not enter SELECT_FILTER");
    $finish;
end
@(negedge clk);
btns[3] = 1'b0;

// Center: SELECT_FILTER -> PAYMENT.
@(negedge clk);
btns[3] = 1'b1;
@(posedge clk);
#1;
if (state !== 4'b0010) begin
    $display("FAIL: did not enter PAYMENT");
    $finish;
end
@(negedge clk);
btns[3] = 1'b0;

// enough=1: Center moves PAYMENT -> COUNTDOWN.
@(negedge clk);
enough = 1'b1;
btns[3] = 1'b1;
@(posedge clk);
#1;
if (state !== 4'b0101) begin
    $display("FAIL: enough payment did not enter COUNTDOWN");
    $finish;
end
@(negedge clk);
btns[3] = 1'b0;

// Photo 1: COUNTDOWN -> CAPTURE.
@(negedge clk);
timeout = 1'b1;
@(posedge clk);
#1;
if (state !== 4'b0110) begin
    $display("FAIL: COUNTDOWN did not enter CAPTURE");
    $finish;
end
@(negedge clk);
timeout = 1'b0;

// Photo 1 capture: advance to photo 2 and COUNTDOWN.
@(negedge clk);
timeout = 1'b1;
@(posedge clk);
#1;
if (state !== 4'b0101 || photo_num !== 2'd2) begin
    $display("FAIL: photo 1 did not advance to photo 2");
    $finish;
end
@(negedge clk);
timeout = 1'b0;

// Photo 2: COUNTDOWN -> CAPTURE.
@(negedge clk);
timeout = 1'b1;
@(posedge clk);
#1;
if (state !== 4'b0110) begin
    $display("FAIL: photo 2 COUNTDOWN did not enter CAPTURE");
    $finish;
end
@(negedge clk);
timeout = 1'b0;

// Photo 2 capture: advance to photo 3 and COUNTDOWN.
@(negedge clk);
timeout = 1'b1;
@(posedge clk);
#1;
if (state !== 4'b0101 || photo_num !== 2'd3) begin
    $display("FAIL: photo 2 did not advance to photo 3");
    $finish;
end
@(negedge clk);
timeout = 1'b0;

// Photo 3: COUNTDOWN -> CAPTURE.
@(negedge clk);
timeout = 1'b1;
@(posedge clk);
#1;
if (state !== 4'b0110) begin
    $display("FAIL: photo 3 COUNTDOWN did not enter CAPTURE");
    $finish;
end
@(negedge clk);
timeout = 1'b0;

// Photo 3 is the last photo, so capture should lead to REVIEW.
@(negedge clk);
timeout = 1'b1;
@(posedge clk);
#1;
if (state !== 4'b0111 || photo_num !== 2'd3) begin
    $display("FAIL: last photo did not enter REVIEW");
    $finish;
end
@(negedge clk);
timeout = 1'b0;

// In REVIEW, choose photo 2 with sw_photo=01 and press Left to retake.
@(negedge clk);
sw_photo = 2'b01;
btns[1] = 1'b1; // press Left
@(posedge clk);
#1;
if (state !== 4'b1000 || retake_used !== 1'b1 ||
    photo_num !== 2'd2) begin
    $display("FAIL: retake did not enter RECAPTURE for photo 2");
    $finish;
end else begin
    $display("PASS: retake entered RECAPTURE for photo 2");
end
@(negedge clk);
btns[1] = 1'b0; // release Left

// Timeout: RECAPTURE -> COUNTDOWN.
@(negedge clk);
timeout = 1'b1;
@(posedge clk);
#1;
if (state !== 4'b0101) begin
    $display("FAIL: RECAPTURE did not return to COUNTDOWN");
    $finish;
end
@(negedge clk);
timeout = 1'b0;

// Timeout: COUNTDOWN -> CAPTURE for the retake.
@(negedge clk);
timeout = 1'b1;
@(posedge clk);
#1;
if (state !== 4'b0110) begin
    $display("FAIL: retake COUNTDOWN did not enter CAPTURE");
    $finish;
end
@(negedge clk);
timeout = 1'b0;

// Timeout: retake capture should go to PRINT.
@(negedge clk);
timeout = 1'b1;
@(posedge clk);
#1;
if (state !== 4'b1001) begin
    $display("FAIL: retake capture did not enter PRINT");
    $finish;
end else begin
    $display("PASS: retake capture entered PRINT");
end
@(negedge clk);
timeout = 1'b0;

//------------------------------------------------------------------------------------------------------------------------------------//

// Set has_change to 1 to test the change-due route.
@(negedge clk);
has_change = 1'b1;

// Timeout in PRINT should move to CHANGE.
timeout = 1'b1;
@(posedge clk);
#1;
if (state !== 4'b1010) begin
    $display("FAIL: PRINT did not move to CHANGE");
    $finish;
end else begin
    $display("PASS: PRINT moved to CHANGE");
end

// Release timeout before testing the next state.
@(negedge clk);
timeout = 1'b0;

// Timeout in CHANGE should move to DONE.
@(negedge clk);
timeout = 1'b1;
@(posedge clk);
#1;
if (state !== 4'b1011) begin
    $display("FAIL: CHANGE did not move to DONE");
    $finish;
end else begin
    $display("PASS: CHANGE moved to DONE");
end

// Release timeout.
@(negedge clk);
timeout = 1'b0;

//------------------------------------------------------------------------------------------//


//this is the last finish, all the code needs to go before this
$finish;
end

initial begin
    #1000;
    $finish;
end

endmodule
