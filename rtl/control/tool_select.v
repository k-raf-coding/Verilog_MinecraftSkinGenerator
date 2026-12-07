module tool_select(    
	 input  wire CLOCK_50,
    input  wire resetn,          
    input  wire [7:0] cx,       // cursor centre values       
    input  wire [7:0] cy,              
    input  wire left,
	 input wire [8:0] SW,
	 output reg [8:0] color,
	 output reg [2:0] tool_id
    
);
parameter MIN_Y = 1;
parameter MAX_Y = 24;
parameter BRUSH_X0 = 43;
parameter BRUSH_X1 = 60;
parameter PALETTE_X0 = 62;
parameter PALETTE_X1 = 76;
parameter ERASER_X0 = 77;
parameter ERASER_X1 = 90;
parameter BUCKET_X0 = 92;
parameter BUCKET_X1 = 107;

parameter BRUSH = 3'd1, ERASER = 3'd2, BUCKET = 3'd4, PALETTE = 3'd3, NONE = 3'd0;
wire [2:0] in_tool;
assign in_tool = (cy < MIN_Y || cy > MAX_Y) ? NONE:
(cx >= BRUSH_X0 && cx <= BRUSH_X1) ? BRUSH:
(cx >= ERASER_X0 && cx <= ERASER_X1) ? ERASER:
(cx >= PALETTE_X0 && cx <= PALETTE_X1) ? PALETTE:
(cx >= BUCKET_X0 && cx <= BUCKET_X1) ? BUCKET:
NONE;

reg left_prev;
reg [8:0]palette_color;
always @(posedge CLOCK_50) begin // Tool selection FSM

left_prev <= left;

if (!resetn) begin
	tool_id <= BRUSH;
	color <= 9'b111000000;
	palette_color <= 9'b111000000;
	end
	
else begin case (in_tool)
	NONE: ;
	BRUSH: begin
		if (left & ~left_prev) begin
			tool_id <= BRUSH;
			color <= palette_color;
			end
		end
	ERASER: begin
		if (left & ~left_prev) begin
			tool_id <= ERASER;
			color <= 9'b111111111;
			end
		end
	PALETTE: begin
		if (left & ~left_prev) begin
			palette_color <= SW;
			color <= SW;
			tool_id <= BRUSH;
		end
	end
	BUCKET: begin
		if (left & ~left_prev) begin
			tool_id <= BUCKET;
			color <= palette_color;
			end
		end
	endcase
end
end
endmodule