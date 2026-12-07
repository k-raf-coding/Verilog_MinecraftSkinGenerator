`timescale 1ns / 1ps

module testbench ( );

	parameter CLOCK_PERIOD = 10;

    reg CLOCK_50;                 // stands in for the 25 MHz VGA clock
    reg [0:0] KEY;
    reg [7:0] cx, cy;             // cursor centre
    wire [7:0] VGA_R, VGA_G, VGA_B;
    wire VGA_HS, VGA_VS, VGA_BLANK_N, VGA_SYNC_N, VGA_CLK;
    wire [14:0] memory_address;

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

    // The screen is fed solid white, so VGA_R = fc (white) or 00 (black cursor).
    // The top row (y = 0) is drawn left to right, 1 pixel every 40 ns,
    // so each 1000 ns window shows about 25 pixels. The cursor is moved
    // ahead of the beam so each test lands in its own window.
    // With cy = 1, row y = 0 is the arrow's top line: 5 black pixels at x = cx-1 .. cx+3.
	initial begin
        // Test 1 (0-1000 ns):    cursor (10,1)  -> black at x = 9..13,   white elsewhere
        cx <= 8'd10;  cy <= 8'd1;
        // Test 2 (1000-2000 ns): cursor (35,1)  -> black at x = 34..38
        #1000 cx <= 8'd35;
        // Test 3 (2000-3000 ns): cursor (60,1)  -> black at x = 59..63
        #1000 cx <= 8'd60;
        // Test 4 (3000-4000 ns): cursor (85,50) -> cursor is on rows 49..53, so row 0 stays all white
        #1000 cx <= 8'd85;  cy <= 8'd50;
        // Test 5 (4000-5000 ns): cursor (110,1) -> black at x = 109..113
        #1000 cx <= 8'd110; cy <= 8'd1;
        // Edge (8000-9000 ns):   cursor (0,1)   -> arrow wraps past the left edge:
        //                        black at x = 0..3 at the start of the next line
        #1000 cx <= 8'd0;
	end // initial

    // COLOR_DEPTH must be 9 to match our design (the file's default is 3)
	vga_controller #(.RESOLUTION("160x120"), .COLOR_DEPTH(9), .nX(8), .nY(7), .Mn(15),
                     .COLS(160), .ROWS(120)) U1 (
        .vga_clock(CLOCK_50), .resetn(KEY[0]), .pixel_color(9'b111111111),
        .memory_address(memory_address),
        .VGA_R(VGA_R), .VGA_G(VGA_G), .VGA_B(VGA_B),
        .VGA_HS(VGA_HS), .VGA_VS(VGA_VS), .VGA_BLANK_N(VGA_BLANK_N),
        .VGA_SYNC_N(VGA_SYNC_N), .VGA_CLK(VGA_CLK), .cx(cx), .cy(cy));

endmodule
