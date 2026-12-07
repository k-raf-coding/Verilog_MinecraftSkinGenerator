`timescale 1ns / 1ps

module testbench ( );

	parameter CLOCK_PERIOD = 10;

    reg CLOCK_50;
    reg [0:0] KEY;
    reg [7:0] cx, cy;       // cursor position
    reg left;               // left mouse button
    wire [2:0] part_id;     // 0 none, 1 head, 2 left arm, 3 torso, 4 right arm, 5 left leg, 6 right leg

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
        #400 KEY[0] <= 1'b0;   // reset at 410 ns -> part_id back to 0
        #10 KEY[0] <= 1'b1;
	end // initial

    // Each click: move the cursor, press left for 1 clock, release
	initial begin
        cx <= 8'd0; cy <= 8'd0; left <= 1'b0;

        // Test 1: head (123,40) -> part_id = 1
        #20 cx <= 8'd123; cy <= 8'd40;
        #10 left <= 1'b1;
        #10 left <= 1'b0;

        // Test 2: left arm, screen right (138,60) -> part_id = 2
        #10 cx <= 8'd138; cy <= 8'd60;
        #10 left <= 1'b1;
        #10 left <= 1'b0;

        // Test 3: torso (123,64) -> part_id = 3
        #10 cx <= 8'd123; cy <= 8'd64;
        #10 left <= 1'b1;
        #10 left <= 1'b0;

        // Test 4: right arm, screen left (108,60) -> part_id = 4
        #10 cx <= 8'd108; cy <= 8'd60;
        #10 left <= 1'b1;
        #10 left <= 1'b0;

        // Test 5: left leg, screen right (128,90) -> part_id = 5
        #10 cx <= 8'd128; cy <= 8'd90;
        #10 left <= 1'b1;
        #10 left <= 1'b0;

        // Test 6: right leg, screen left (117,90) -> part_id = 6
        #10 cx <= 8'd117; cy <= 8'd90;
        #10 left <= 1'b1;
        #10 left <= 1'b0;

        // Edge 1: empty screen (20,20) -> no change, stays 6
        #10 cx <= 8'd20; cy <= 8'd20;
        #10 left <= 1'b1;
        #10 left <= 1'b0;

        // Edge 2: head top-left corner (116,33) -> 1 (edges count)
        #10 cx <= 8'd116; cy <= 8'd33;
        #10 left <= 1'b1;
        #10 left <= 1'b0;

        // Edge 3: 1 px right of the head (132,40) -> no change, stays 1
        #10 cx <= 8'd132; cy <= 8'd40;
        #10 left <= 1'b1;
        #10 left <= 1'b0;

        // Edge 4: hold left on empty space, drag onto torso -> no new click, stays 1
        #10 cx <= 8'd20; cy <= 8'd20;
        #10 left <= 1'b1;
        #20 cx <= 8'd123; cy <= 8'd64;
        #30 left <= 1'b0;
	end // initial

	part_select U1 (.CLOCK_50(CLOCK_50), .resetn(KEY[0]), .cx(cx), .cy(cy),
                    .left(left), .part_id(part_id));

endmodule
