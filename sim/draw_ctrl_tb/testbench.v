`timescale 1ns / 1ps

module testbench ( );

	parameter CLOCK_PERIOD = 10;

    reg CLOCK_50;
    reg [0:0] KEY;
    reg [7:0] cx, cy;        // cursor position
    reg left, right;         // mouse buttons
    reg [2:0] part_id;       // 3 = torso selected
    reg [2:0] tool_id;       // 1 brush, 2 eraser, 4 bucket, 0 none
    wire we;                 // write pulse to the skin RAM
    wire [3:0] ed_x, ed_y;   // pixel inside the face = (cursor - box origin) / 4

	initial begin
        CLOCK_50 <= 1'b0;
	end // initial
	always @ (*)
	begin : Clock_Generator
		#((CLOCK_PERIOD) / 2) CLOCK_50 <= ~CLOCK_50;
	end

	initial begin
        KEY[0] <= 1'b0;
        #10 KEY[0] <= 1'b1;
	end // initial

    // Box origin is (65,39), same as Top.v. Each paint: move, press left 1 clock, release.
    // Inside the box: we = 1 for one clock, with ed_x/ed_y shown below.
	initial begin
        cx <= 8'd0; cy <= 8'd0; left <= 1'b0; right <= 1'b0; part_id <= 3'd3; tool_id <= 3'd1;

        // Test 1: (74,50) -> ed (2,2) (brush)
        #20 cx <= 8'd74; cy <= 8'd50;
        #10 left <= 1'b1;
        #10 left <= 1'b0;

        // Test 2: (80,60) -> ed (3,5) (brush)
        #10 cx <= 8'd80; cy <= 8'd60;
        #10 left <= 1'b1;
        #10 left <= 1'b0;

        // Test 3: (90,45) -> ed (6,1) (brush)
        #10 cx <= 8'd90; cy <= 8'd45;
        #10 left <= 1'b1;
        #10 left <= 1'b0;

        // Switch to the eraser (writes the same way, the colour comes from tool_select)
        #10 tool_id <= 3'd2;
        #10;

        // Test 4: (70,80) -> ed (1,10) (eraser)
        #10 cx <= 8'd70; cy <= 8'd80;
        #10 left <= 1'b1;
        #10 left <= 1'b0;

        // Test 5: (85,70) -> ed (5,7) (eraser)
        #10 cx <= 8'd85; cy <= 8'd70;
        #10 left <= 1'b1;
        #10 left <= 1'b0;

        // No tool: click (80,60) inside the box -> we stays 0
        #10 tool_id <= 3'd0; cx <= 8'd80; cy <= 8'd60;
        #10 left <= 1'b1;
        #10 left <= 1'b0;
        #10 tool_id <= 3'd1;

        // Edge 1: first pixel of the box (65,39) -> ed (0,0)
        #10 cx <= 8'd65; cy <= 8'd39;
        #10 left <= 1'b1;
        #10 left <= 1'b0;

        // Edge 2: last pixel of the box (96,86) -> ed (7,11)
        #10 cx <= 8'd96; cy <= 8'd86;
        #10 left <= 1'b1;
        #10 left <= 1'b0;

        // Edge 3: on the left border (64,39) -> outside, we stays 0
        #10 cx <= 8'd64; cy <= 8'd39;
        #10 left <= 1'b1;
        #10 left <= 1'b0;

        // Edge 4: just right of the box (97,50) -> outside, we stays 0
        #10 cx <= 8'd97; cy <= 8'd50;
        #10 left <= 1'b1;
        #10 left <= 1'b0;

        // Edge 5: hold left at (80,60) for 6 clocks (drag) -> we pulses every other clock
        #10 cx <= 8'd80; cy <= 8'd60;
        #10 left <= 1'b1;
        #60 left <= 1'b0;

        // Bucket: one click -> FILL sweeps the whole 32x48 box with we held high
        // (ed_x 0..7, ed_y 0..11), about 16 us, then back to IN_BODY
        #20 tool_id <= 3'd4; cx <= 8'd80; cy <= 8'd60;
        #10 left <= 1'b1;
        #10 left <= 1'b0;
	end // initial

	draw_ctrl #(.BX0(8'd65), .BY0(8'd39)) U1 (.CLOCK_50(CLOCK_50), .resetn(KEY[0]),
        .part_id(part_id), .tool_id(tool_id), .cx(cx), .cy(cy), .left(left), .right(right),
        .we(we), .ed_x(ed_x), .ed_y(ed_y));

endmodule
