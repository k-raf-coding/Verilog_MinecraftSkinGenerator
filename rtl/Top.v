module Top(
	 input  wire       CLOCK_50,
	 input wire [8:0] SW,
    input  wire [3:0] KEY,
    output wire [7:0] VGA_R,
    output wire [7:0] VGA_G,
    output wire [7:0] VGA_B,
    output wire       VGA_HS,
    output wire       VGA_VS,
    output wire       VGA_BLANK_N,
    output wire       VGA_SYNC_N,
    output wire       VGA_CLK,
	 output wire [6:0] HEX0, 
	 output wire [6:0] HEX1, 
	 output wire [6:0] HEX2, 
	 output wire [6:0] HEX3, 
	 output wire [6:0] HEX4, 
	 output wire [6:0] HEX5,
	 output wire [9:0] LEDR,
	 inout wire PS2_DAT, 
	 inout wire PS2_CLK
);

parameter BOX_X = 8'd64; // The pixel regions of our drawing regions (these are adjusted/scaled for the Skin RAM with a x4 and /4 explained in their respective parts
parameter BOX_Y = 8'd38;

wire [7:0] finalx, finaly;
wire lc, mid, rc;
wire [2:0] part;

wire draw_write;
wire [8:0] colour;
wire [3:0] ed_x, ed_y;
wire [2:0] tool_id;
wire [2:0] face_in;
wire face_set;
wire [2:0] hover_face;
// This module was removed since we needed to sync up all the modules that wrote to the screen into one module
/* vga_top head_vga(
    .CLOCK_50(CLOCK_50),
    .KEY(KEY),
    .VGA_R(VGA_R),
    .VGA_G(VGA_G),
    .VGA_B(VGA_B),
    .VGA_HS(VGA_HS),
    .VGA_VS(VGA_VS),
    .VGA_BLANK_N(VGA_BLANK_N),
    .VGA_SYNC_N(VGA_SYNC_N),
    .VGA_CLK(VGA_CLK)
); */


ps2_top head_ps2(
.HEX0(HEX0), 
.HEX1(HEX1),
.HEX2(HEX2), 
.HEX3(HEX3), 
.HEX4(HEX4), 
.HEX5(HEX5),
.LEDR(LEDR),
.PS2_DAT(PS2_DAT), 
.PS2_CLK(PS2_CLK),
.KEY(KEY), 
.CLOCK_50(CLOCK_50),
.finX(finalx),
.finY(finaly),
.leftClick(lc),
.middleClick(mid),
.rightClick(rc)
);

part_select partSelectUI(
.cx(finalx),
.cy(finaly),
.left(lc),
.resetn(KEY[0]),
.part_id(part),
.CLOCK_50(CLOCK_50)
);

tool_select toolSelectUI(
.resetn(KEY[0]),
.CLOCK_50(CLOCK_50),
.cx(finalx),
.cy(finaly),
.left(lc),
.SW(SW),
.color(colour),
.tool_id(tool_id)
);

face_select faceSelectUI(
.CLOCK_50(CLOCK_50),
.resetn(KEY[0]),          // active-low reset (KEY[0])
.cx(finalx),              // cursor centre values
.cy(finaly),
.left(lc),            // left button, high while held
.face_in(face_in),         // selected face, sent to skin_editor
.face_set(face_set),        // one-clock pulse: "load face_in now"
.hover_face(hover_face)     // face under the cursor (7 = none), for the highlight
);

draw_ctrl #( // Setting the parameters to whatever the drawing region box is + 1 to account for 1px borders of the drawing area (we dont draw on borders)
.BX0(BOX_X + 8'd1), 
.BY0(BOX_Y + 8'd1)) 
drawingCtrl(
.left(lc),
.right(rc),
.ed_x(ed_x),
.ed_y(ed_y),
.we(draw_write),
.CLOCK_50(CLOCK_50),
// .draw_colour(colour),
.resetn(KEY[0]),
.cx(finalx),
.cy(finaly),
.part_id(part),
.tool_id(tool_id)
);

wire [7:0] vx;
wire [6:0] vy;
wire [8:0] vcolor;
wire       vwrite;

skin_editor #(.SX0(BOX_X), .SY0(BOX_Y)) skinEditor(
.clk(CLOCK_50),
.resetn(KEY[0]),
.selected_part(part),      // from part_select
.face_in(face_in),            // front
.face_set(face_set),
.ed_we(draw_write),              // no pixel editing yet
.ed_x(ed_x),
.ed_y(ed_y),
.ed_color(colour),
.hover_face(hover_face),
.vx(vx),
.vy(vy),
.vcolor(vcolor),
.vwrite(vwrite),
.pixel_count(),
.busy()
);

vga_adapter #(    
	 .RESOLUTION("160x120"),
    .COLOR_DEPTH(9),
    .BACKGROUND_IMAGE("./EmptyPNG_160x120_tes.mif")
) VGA(

.resetn(KEY[0]), 
.clock(CLOCK_50), 
.color(vcolor), 
.x(vx), 
.y(vy), 
.write(vwrite),
.VGA_R(VGA_R), 
.VGA_G(VGA_G), 
.VGA_B(VGA_B), 
.VGA_HS(VGA_HS),
.VGA_VS(VGA_VS), 
.VGA_BLANK_N(VGA_BLANK_N), 
.VGA_SYNC_N(VGA_SYNC_N), 
.VGA_CLK(VGA_CLK), 
.cx(finalx), 
.cy(finaly)
);

endmodule