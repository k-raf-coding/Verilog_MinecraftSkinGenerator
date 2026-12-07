module face_select (
    input  wire       CLOCK_50,
    input  wire       resetn,          // active-low reset (KEY[0])
    input  wire [7:0] cx,              
    input  wire [7:0] cy,
    input  wire       left,            // left button, high while held

    output reg  [2:0] face_in,         // selected face, sent to skin_editor
    output reg        face_set,        // one-clock pulse: "load face_in now"
    output wire [2:0] hover_face       // face under the cursor (7 = none), for the highlight
);

    // Face codes
    parameter TOP = 3'd0, BOTTOM = 3'd1, RIGHT = 3'd2, LEFT = 3'd3, FRONT = 3'd4, BACK = 3'd5, NOFACE = 3'd7;

    parameter COL0_X0 = 8'd23, COL0_X1 = 8'd38;    // left column
    parameter COL1_X0 = 8'd40, COL1_X1 = 8'd55;    // right column
    parameter ROW0_Y0 = 8'd39, ROW0_Y1 = 8'd54;    // top row
    parameter ROW1_Y0 = 8'd56, ROW1_Y1 = 8'd71;    // middle row
    parameter ROW2_Y0 = 8'd73, ROW2_Y1 = 8'd88;    // bottom row

    // cursor column and row shortcuts for finding if its in bounds
    wire in_col0 = (cx >= COL0_X0) && (cx <= COL0_X1);
    wire in_col1 = (cx >= COL1_X0) && (cx <= COL1_X1);
    wire in_row0 = (cy >= ROW0_Y0) && (cy <= ROW0_Y1);
    wire in_row1 = (cy >= ROW1_Y0) && (cy <= ROW1_Y1);
    wire in_row2 = (cy >= ROW2_Y0) && (cy <= ROW2_Y1);

    assign hover_face =
        (in_row0 && in_col0) ? FRONT  :
        (in_row0 && in_col1) ? BACK   :
        (in_row1 && in_col0) ? RIGHT  :
        (in_row1 && in_col1) ? LEFT   :
        (in_row2 && in_col0) ? TOP    :
        (in_row2 && in_col1) ? BOTTOM : NOFACE;

    reg  left_prev;
    wire click = left & ~left_prev;

    always @(posedge CLOCK_50) begin
        left_prev <= left;
        if (!resetn) begin
            face_in  <= FRONT;           // start on the front face
            face_set <= 1'b0;
        end
        else if (click && hover_face != NOFACE) begin
            face_in  <= hover_face;      // remember which cube was clicked
            face_set <= 1'b1;            // tell skin_editor to switch
        end
        else
            face_set <= 1'b0;            // telling skin editor that a new face is set
    end

endmodule
