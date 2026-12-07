module draw_ctrl #( // These were placeholders values that got overwritten from the Top.v parameter instantiation for this module (and also Skin_Editor)
	 parameter BX0 = 8'd5,  // Values used as the top-left part of our drawing areas, we just add x-pixels to the right and y-pixels downwards as the top-left remains the same, we will probably change this as parts now overlap which is unintended 
    parameter BY0 = 8'd9    
) (
    input  wire CLOCK_50,
    input  wire resetn,          
    input  wire [2:0] part_id,  // Not really needed here since Skin_editor has another check to make sure we selected a part but still put it here as a safety check       
    input  wire [7:0] cx,              
    input  wire [7:0] cy,              
    input  wire left,            // This is always on while held unlike part_select which had a check to make sure click only occured for one cycle
    input  wire right,     
	 input wire [2:0] tool_id,
	 // These outputs are given to Skin_Editor to give to our RAM memory to write to 
    output reg  we,              	// Enabling "Write" mode for one of the ports
    output reg  [3:0] ed_x,          // ed_x and ed_y are given as 4bit instead of full 8bits because we use a position relative to the RAM for the skin used for its drawing region rather than actual x,y coords for the screen RAM
    output reg  [3:0] ed_y          
    // output reg  [8:0] draw_colour     // colour to write RRR_GGG_BBB we use 9 bit color
	 
);



    // Part codes like in part_select, used just for part_id for the check to ensure we have a part selected before writing
    parameter P_NONE  = 3'd0, P_HEAD  = 3'd1, P_BODY  = 3'd3, P_ARM_L = 3'd2, P_ARM_R = 3'd4, P_LEG_L = 3'd5, P_LEG_R = 3'd6;
	 parameter BRUSH = 3'd1, ERASER = 3'd2, BUCKET = 3'd4, PALETTE = 3'd3, NONE = 3'd0;

    // parameter RED  = 9'b111_000_000;
    // parameter BLUE = 9'b000_000_111;

    // FSM states: used to determine if we're in the body phase just drawing
    parameter IN_BODY = 2'd0, SEND = 2'd1, FILL = 2'd2;          

    // reg colour_sel;       // current colour: 0 = red, 1 = blue

    // Checking for cursor to be in the drawing area
		wire in_area = (cx >= BX0) && (cx < BX0 + 8'd32) &&
                   (cy >= BY0) && (cy < BY0 + 8'd48);
						 
		reg [7:0] start_x_bucket, start_y_bucket;
    // Right-click to swap between red and blue colors
    // reg right_prev;

    /* always @(posedge CLOCK_50) begin
        right_prev <= right; // Implements the right-click only once
        if (!resetn)
            colour_sel <= 1'b0; // start on red
        else if (right & ~right_prev) // Right-once check cont'd
            colour_sel <= ~colour_sel;
    end */

    // Drawing FSM
    reg [1:0] state;

    always @(posedge CLOCK_50) begin
        if (!resetn) begin   
            state <= IN_BODY;
            we <= 1'b0;
				start_x_bucket <= BX0;
				start_y_bucket <= BY0;
        end
        else begin
            case (state)
                IN_BODY:
                    if (left && in_area && part_id != P_NONE) begin  // If we are in a valid part, left-click was pressed, and we are in the drawing area
								if (tool_id == BUCKET) begin
									start_x_bucket <= BX0; 
									start_y_bucket <= BY0;
									we <= 1'b1;     
									state <= FILL;

								end
								
								else if (tool_id != NONE) begin
								ed_x <= (cx - BX0)/4;   // 4 screen px = 1 skin px, find distance relative to drawing box leftmost region and since each skin RAM pixel is 4x a normal pixel, 4px traversed are stuck to 1 "RAM" pixel
								ed_y <= (cy - BY0)/4;   // Same for y
                        // draw_colour <= colour_sel ? BLUE : RED;
                        we <= 1'b1;             // write signal for RAM up for the next clock
                        state <= SEND;
								end
                    end
                SEND: begin
                    we <= 1'b0; // writing lasts exactly one clock then go back to first state
                    state <= IN_BODY;
                end
					 FILL: begin
						if(start_y_bucket >= BY0 + 8'd48)
								state <= SEND;
								
						else if (start_x_bucket < BX0 + 8'd32) begin
								ed_x <= (start_x_bucket - BX0)/4;
								ed_y <= (start_y_bucket - BY0)/4;
								start_x_bucket <= start_x_bucket + 8'b00000001;
						end
									
						else if (start_x_bucket >= BX0 + 8'd32 & start_y_bucket < BY0 + 8'd48) begin
								start_x_bucket <= BX0;
								start_y_bucket <= start_y_bucket + 8'b00000001;
							end
								
						end
            endcase
        end
    end

endmodule