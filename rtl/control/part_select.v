module part_select (
    input  wire       CLOCK_50,
    input  wire       resetn,          
    input  wire [7:0] cx,       // cursor centre values       
    input  wire [7:0] cy,              
    input  wire       left,            

    output reg  [2:0] part_id         // selected part outputted for use in VGA outputting and memory
);

wire [2:0] hover_part; // to show which part is being HOVERED over (not clicked)

    // Part codes 
    parameter P_NONE  = 3'd0, P_HEAD  = 3'd1, P_ARM_L  = 3'd2, P_BODY = 3'd3, P_ARM_R = 3'd4, P_LEG_L = 3'd5, P_LEG_R = 3'd6;

	// Part rectangles (inclusive): body moved 2 px left, 1 px up
parameter HEAD_X0 = 8'd116, HEAD_X1 = 8'd131, HEAD_Y0 = 8'd33, HEAD_Y1 = 8'd48;   // code 1
parameter ARML_X0 = 8'd135, ARML_X1 = 8'd142, ARML_Y0 = 8'd53, ARML_Y1 = 8'd76;   // code 2: character's left arm  (screen right)
parameter BODY_X0 = 8'd116, BODY_X1 = 8'd131, BODY_Y0 = 8'd53, BODY_Y1 = 8'd76;   // code 3
parameter ARMR_X0 = 8'd105, ARMR_X1 = 8'd112, ARMR_Y0 = 8'd53, ARMR_Y1 = 8'd76;   // code 4: character's right arm (screen left)
parameter LEGL_X0 = 8'd125, LEGL_X1 = 8'd132, LEGL_Y0 = 8'd80, LEGL_Y1 = 8'd103;  // code 5: character's left leg  (screen right)
parameter LEGR_X0 = 8'd114, LEGR_X1 = 8'd121, LEGR_Y0 = 8'd80, LEGR_Y1 = 8'd103;  // code 6: character's right leg (screen left)

    // Constantly checking if our cursor is in a given part at any given moment according to parameters for the boundaries of each part
    wire in_head  = (cx >= HEAD_X0) && (cx <= HEAD_X1) && (cy >= HEAD_Y0) && (cy <= HEAD_Y1);
    wire in_body  = (cx >= BODY_X0) && (cx <= BODY_X1) && (cy >= BODY_Y0) && (cy <= BODY_Y1);
    wire in_arm_l = (cx >= ARML_X0) && (cx <= ARML_X1) && (cy >= ARML_Y0) && (cy <= ARML_Y1);
    wire in_arm_r = (cx >= ARMR_X0) && (cx <= ARMR_X1) && (cy >= ARMR_Y0) && (cy <= ARMR_Y1);
    wire in_leg_l = (cx >= LEGL_X0) && (cx <= LEGL_X1) && (cy >= LEGL_Y0) && (cy <= LEGL_Y1);
    wire in_leg_r = (cx >= LEGR_X0) && (cx <= LEGR_X1) && (cy >= LEGR_Y0) && (cy <= LEGR_Y1);

	 // Uses previous wires to find which part the cursor is currently hovering over and assigns it to the associated PART code
    assign hover_part = 
	 
	 in_head  ? P_HEAD:
	 in_body  ? P_BODY:
	 in_arm_l ? P_ARM_L:
	 in_arm_r ? P_ARM_R:
	 in_leg_l ? P_LEG_L:
	 in_leg_r ? P_LEG_R : P_NONE;

    // Method to implement the click such that it doesnt constantly keep reading and requiring VGA to keep outputting the display over and over
    reg  left_prev;
    wire click = left & ~left_prev; 

    always @(posedge CLOCK_50)
        left_prev <= left; // Used for the left vs left prev to only register one "click"

    // Sequential logic to determine the part that was clicked, requiring the user to be "hovering" over a given part and press left-click 
    always @(posedge CLOCK_50) begin
        if (!resetn) begin
            part_id <= P_NONE;
        end
        else begin
            if (click && hover_part != P_NONE) begin
                 part_id <= hover_part;
            end
        end
    end
endmodule
