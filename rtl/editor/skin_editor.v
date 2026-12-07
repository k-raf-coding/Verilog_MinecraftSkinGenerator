module skin_editor #(
    parameter SX0 = 64,     // screen position of the left border
    parameter SY0 = 38,     // screen position of the top border  TODO
    parameter GX0 = 22,     // face-icon grid: top-left grid line (in the background)
    parameter GY0 = 38
)(
    input  wire       clk,
    input  wire       resetn,
    input  wire [2:0] selected_part,   // 0 = NONE, 1 = HEAD, 2 = LEFT_ARM, 3 = TORSO,
                                       // 4 = RIGHT_ARM, 5 = LEFT_LEG, 6 = RIGHT_LEG
    input  wire [2:0] face_in,         // 0 top, 1 bottom, 2 right, 3 left, 4 front, 5 back
    input  wire       face_set,        // one-cycle pulse to change the face
    input  wire [2:0] hover_face,      // face cell under the mouse, 3'd7 = none
    input  wire       ed_we,           // one-cycle pulse to write a pixel
    input  wire [3:0] ed_x,            // local pixel x inside the face
    input  wire [3:0] ed_y,            // local pixel y inside the face
    input  wire [8:0] ed_color,
    output reg  [7:0] vx,
    output reg  [6:0] vy,
    output reg  [8:0] vcolor,
    output reg        vwrite,
    output wire [7:0] pixel_count,     // w * h of the current selection side
    output wire       busy
);

    localparam [2:0] NONE = 3'd0;
    localparam [8:0] BLACK = 9'd0;
    localparam [8:0] WHITE = 9'h1FF;
    localparam [1:0] S_IDLE = 2'd0, S_DRAW = 2'd1, S_BORDER = 2'd2, S_PREVIEW = 2'd3; //HERE

    // face-icon grid borders
    localparam [2:0] NOFACE      = 3'd7;
    localparam [8:0] SEL_COLOR   = 9'b000_010_111;   // deep blue
    localparam [8:0] HOVER_COLOR = 9'b011_101_111;   // light blue
    localparam       P           = 17;               // 16 + 1 for areas of side selector

    reg [2:0] face;

    // to find where this side is stored in the "PNG"
    function [19:0] region;
        input [2:0] part;
        input [2:0] face_sel;
        reg   [5:0] idx;
        begin
            idx = ({3'd0, part} - 6'd1) * 6'd6 + {3'd0, face_sel};
            if (part == 3'd0)
                region = 20'd0;
            else begin
                case (idx)
                    // HEAD
                    6'd0:  region = {6'd8,  6'd0,  4'd8, 4'd8};   // top
                    6'd1:  region = {6'd16, 6'd0,  4'd8, 4'd8};   // bottom
                    6'd2:  region = {6'd0,  6'd8,  4'd8, 4'd8};   // right
                    6'd3:  region = {6'd16, 6'd8,  4'd8, 4'd8};   // left
                    6'd4:  region = {6'd8,  6'd8,  4'd8, 4'd8};   // front
                    6'd5:  region = {6'd24, 6'd8,  4'd8, 4'd8};   // back
                    // LEFT_ARM
                    6'd6:  region = {6'd36, 6'd48, 4'd4, 4'd4};
                    6'd7:  region = {6'd40, 6'd48, 4'd4, 4'd4};
                    6'd8:  region = {6'd40, 6'd52, 4'd4, 4'd12};  // right
                    6'd9:  region = {6'd32, 6'd52, 4'd4, 4'd12};  // left
                    6'd10: region = {6'd36, 6'd52, 4'd4, 4'd12};
                    6'd11: region = {6'd44, 6'd52, 4'd4, 4'd12};
                    // TORSO
                    6'd12: region = {6'd20, 6'd16, 4'd8, 4'd4};
                    6'd13: region = {6'd28, 6'd16, 4'd8, 4'd4};
                    6'd14: region = {6'd16, 6'd20, 4'd4, 4'd12};
                    6'd15: region = {6'd28, 6'd20, 4'd4, 4'd12};
                    6'd16: region = {6'd20, 6'd20, 4'd8, 4'd12};
                    6'd17: region = {6'd32, 6'd20, 4'd8, 4'd12};
                    // RIGHT_ARM
                    6'd18: region = {6'd44, 6'd16, 4'd4, 4'd4};
                    6'd19: region = {6'd48, 6'd16, 4'd4, 4'd4};
                    6'd20: region = {6'd48, 6'd20, 4'd4, 4'd12};  // right
                    6'd21: region = {6'd40, 6'd20, 4'd4, 4'd12};  // left
                    6'd22: region = {6'd44, 6'd20, 4'd4, 4'd12};
                    6'd23: region = {6'd52, 6'd20, 4'd4, 4'd12};
                    // LEFT_LEG
                    6'd24: region = {6'd20, 6'd48, 4'd4, 4'd4};
                    6'd25: region = {6'd24, 6'd48, 4'd4, 4'd4};
                    6'd26: region = {6'd16, 6'd52, 4'd4, 4'd12};
                    6'd27: region = {6'd24, 6'd52, 4'd4, 4'd12};
                    6'd28: region = {6'd20, 6'd52, 4'd4, 4'd12};
                    6'd29: region = {6'd28, 6'd52, 4'd4, 4'd12};
                    // RIGHT_LEG
                    6'd30: region = {6'd4,  6'd16, 4'd4, 4'd4};
                    6'd31: region = {6'd8,  6'd16, 4'd4, 4'd4};
                    6'd32: region = {6'd0,  6'd20, 4'd4, 4'd12};
                    6'd33: region = {6'd8,  6'd20, 4'd4, 4'd12};
                    6'd34: region = {6'd4,  6'd20, 4'd4, 4'd12};
                    6'd35: region = {6'd12, 6'd20, 4'd4, 4'd12};
                    default: region = 20'd0;
                endcase
            end
        end
    endfunction

    // Selected region (for pixel count and editing)
    wire [19:0] rsel = region(selected_part, face);
    assign pixel_count = rsel[7:4] * rsel[3:0];

    // ---- Current drawing state ----
    reg [1:0] state;
    reg [2:0] drawn_part, drawn_face;
    reg [2:0] cur_part, cur_face;
    reg       erase;
    reg       need;
    reg [7:0] cx, cy;

    wire [19:0] rcur = region(cur_part, cur_face);
    wire [5:0]  cx0  = rcur[19:14];
    wire [5:0]  cy0  = rcur[13:8];
    wire [3:0]  cw   = rcur[7:4];
    wire [3:0]  ch   = rcur[3:0];
    wire [7:0]  BW   = ({4'd0, cw} * 4) + 8'd2;   // screen box width
    wire [7:0]  BH   = ({4'd0, ch} * 4) + 8'd2;   // screen box height
    localparam [7:0] MaxW = 8'd34, MaxH = 8'd50; //Torso size , so we always remove Max size from the screen
    assign busy = (state != S_IDLE);

    // the big box wants a redraw (it redraws non-stop while a part is selected)
    wire draw_want = need || (selected_part != drawn_part) || (selected_part != NONE);

    // ---- Front-view preview on the body figure ----
    // After the skin is cleared and after every edit, the front face of all
    // 6
    reg       pv_need;              // 1 = preview must be redrawn
    reg       pv_turn;              // 1 = the figure gets the next turn, 0 = the big box does
    reg [2:0] pv_part;              // part being drawn, 1..6
    reg [4:0] pdx, pdy;             // pixel inside that part's box

    // Box inside the figure for each part (screen pixels, from the background)
    reg [7:0] PX0;                  // left
    reg [6:0] PY0;                  // top
    reg [4:0] PW, PH;               // width, height (2x the skin face)
    always @* begin
        case (pv_part)
            3'd1:    begin PX0 = 8'd116; PY0 = 7'd33; PW = 5'd16; PH = 5'd16; end // HEAD      116..131, 33..48
				3'd2:    begin PX0 = 8'd135; PY0 = 7'd53; PW = 5'd8;  PH = 5'd24; end // LEFT_ARM  135..142, 53..76
				3'd3:    begin PX0 = 8'd116; PY0 = 7'd53; PW = 5'd16; PH = 5'd24; end // TORSO     116..131, 53..76
				3'd4:    begin PX0 = 8'd105; PY0 = 7'd53; PW = 5'd8;  PH = 5'd24; end // RIGHT_ARM 105..112, 53..76
				3'd5:    begin PX0 = 8'd125; PY0 = 7'd80; PW = 5'd8;  PH = 5'd24; end // LEFT_LEG  125..132, 80..103
				default: begin PX0 = 8'd114; PY0 = 7'd80; PW = 5'd8;  PH = 5'd24; end // RIGHT_LEG 114..121, 80..103
			endcase
    end

    // Each skin pixel is 2x2 on screen, so skin offset = box offset / 2
    wire [19:0] rpv   = region(pv_part, 3'd4);          // front face of pv_part
    wire [5:0]  pv_sx = rpv[19:14] + pdx[4:1];
    wire [5:0]  pv_sy = rpv[13:8]  + pdy[4:1];

    // Skin read address for the current screen pixel (4x scale) , moves numbers to digits left
    wire [5:0]  sx = cx0 + ((cx - 8'd1) / 4);
    wire [5:0]  sy = cy0 + ((cy - 8'd1) / 4);
    wire [11:0] rd_addr = (state == S_PREVIEW) ? {pv_sy, pv_sx} : {sy, sx};

    // Edit address and enable
    wire [5:0]  ex = rsel[19:14] + ed_x;
    wire [5:0]  ey = rsel[13:8]  + ed_y;
    wire [11:0] ed_addr = {ey, ex};
    // ---- Clear the skin to white on reset ----
    // After reset, all 4096 addresses are written white, one per clock
    // (about 82 us). Edits are ignored until it is done.
    reg        clr_busy;
    reg [11:0] clr_addr;

    wire        ed_ok = ed_we && !clr_busy && (selected_part != NONE) &&
                        (ed_x < rsel[7:4]) && (ed_y < rsel[3:0]);

    // RAM write port: the clear while it runs, otherwise the editor
    wire        ram_we   = clr_busy | ed_ok;
    wire [11:0] ram_addr = clr_busy ? clr_addr : ed_addr;
    wire [8:0]  ram_data = clr_busy ? WHITE    : ed_color;

    wire [8:0] rd_q;
    Skin skin_ram (
        .clock     (clk),
        .wraddress (ram_addr),
        .data      (ram_data),
        .wren      (ram_we),
        .rdaddress (rd_addr),
        .q         (rd_q)
    );

    // ---- Face-grid borders ----
    // Grid cells (col,row) -> face:   (0,0) front 4   (1,0) back 5
    //                                 (0,1) right 2   (1,1) left 3
    //                                 (0,2) top   0   (1,2) bottom 1
    // so col = face[0], row = 0 for 4/5, 1 for 2/3, 2 for 0/1.
    // A border update runs 4 jobs, one 18x18 ring of grid lines each:
    //   0: old hover -> black   1: old selected -> black
    //   2: new hover -> light blue (skipped if it is the selected cell)
    //   3: new selected -> deep blue (last, so it wins on shared edges)
    reg [2:0] old_sel, old_hov;     // what is on screen now
    reg [2:0] new_sel, new_hov;     // what this update draws
    reg [1:0] job;
    reg [1:0] side;                 // 0 top, 1 bottom, 2 left, 3 right
    reg [4:0] bi;                   // 0..17 along the side

    reg [2:0] job_cell;
    reg [8:0] job_colour;
    reg       job_en;
    always @* begin
        case (job)
            2'd0: begin job_cell = old_hov; job_colour = BLACK;       job_en = (old_hov != NOFACE); end
            2'd1: begin job_cell = old_sel; job_colour = BLACK;       job_en = (old_sel != NOFACE); end
            2'd2: begin job_cell = new_hov; job_colour = HOVER_COLOR; job_en = (new_hov != NOFACE) && (new_hov != new_sel); end
            default: begin job_cell = new_sel; job_colour = SEL_COLOR; job_en = 1'b1; end
        endcase
    end

    wire [1:0] job_row = job_cell[2] ? 2'd0 : (job_cell[1] ? 2'd1 : 2'd2);
    wire [7:0] bL = GX0 + (job_cell[0] ? P : 0);
    wire [6:0] bT = GY0 + P * job_row;
    wire [7:0] bx = (side == 2'd2) ? bL : (side == 2'd3) ? bL + P : bL + bi;
    wire [6:0] by = (side == 2'd0) ? bT : (side == 2'd1) ? bT + P : bT + bi;
    wire       b_last = (side == 2'd3) && (bi == P);

    // ---- FSM ----
    always @(posedge clk) begin
        if (!resetn) begin
            face        <= 3'd4;      // defaults to front side
            state       <= S_IDLE;
            drawn_part  <= NONE;
            drawn_face  <= 3'd0;
            cur_part    <= NONE;
            cur_face    <= 3'd0;
            erase       <= 1'b0;
            need        <= 1'b1;
            cx          <= 8'd0;
            cy          <= 8'd0;
            old_sel     <= NOFACE;    // forces the first border to be drawn
            old_hov     <= NOFACE;
            new_sel     <= 3'd0;
            new_hov     <= NOFACE;
            job         <= 2'd0;
            side        <= 2'd0;
            bi          <= 5'd0;
            pv_need     <= 1'b0;      // set when the clear is done
            pv_turn     <= 1'b0;
            pv_part     <= 3'd1;
            pdx         <= 5'd0;
            pdy         <= 5'd0;
            clr_busy    <= 1'b1;      // start clearing the skin
            clr_addr    <= 12'd0;
        end else begin
            // clear the skin, one address per clock
            if (clr_busy) begin
                clr_addr <= clr_addr + 12'd1;
                if (clr_addr == 12'd4095) begin
                    clr_busy <= 1'b0;
                    need     <= 1'b1; // redraw the big box, now white
                    pv_need  <= 1'b1; // and the figure
                end
            end

            if (face_set)
                face <= face_in; //HERE
            if (ed_ok) begin
                need    <= 1'b1;      // edit made: redraw the zoomed face
                pv_need <= 1'b1;      // and the figure
            end

            case (state)
                S_IDLE: begin
                    // borders first: the skin redraw repeats while a part is selected
                    if ((face != old_sel) || (hover_face != old_hov)) begin
                        state   <= S_BORDER;
                        new_sel <= face;
                        new_hov <= hover_face;
                        job     <= 2'd0;
                        side    <= 2'd0;
                        bi      <= 5'd0;
                    end else if (pv_need && (pv_turn || !draw_want)) begin
                        // figure preview: when it is its turn, or the big box has nothing to do
                        state   <= S_PREVIEW;
                        pv_need <= 1'b0;
                        pv_turn <= 1'b0;      // big box goes next
                        pv_part <= 3'd1;
                        pdx     <= 5'd0;
                        pdy     <= 5'd0;
                    end else if (draw_want) begin
                        state    <= S_DRAW;
                        pv_turn  <= 1'b1;     // figure goes next
                        cx       <= 8'd0;
                        cy       <= 8'd0;
                        need     <= 1'b0;
                        erase    <= (selected_part == NONE);
                        cur_part <= (selected_part == NONE) ? drawn_part : selected_part;
                        cur_face <= (selected_part == NONE) ? drawn_face : face;
                    end
                end

                S_DRAW: begin
                    if (cx == MaxW - 8'd1) begin
                        cx <= 8'd0;
                        if (cy == MaxH - 8'd1) begin
                            state      <= S_IDLE;
                            drawn_part <= erase ? NONE : cur_part;
                            drawn_face <= cur_face;
                        end else begin
                            cy <= cy + 8'd1;
                        end
                    end else begin
                        cx <= cx + 8'd1;
                    end
                end

                S_BORDER: begin
                    if (!job_en || b_last) begin
                        // skip a disabled job, or this ring is finished
                        side <= 2'd0;
                        bi   <= 5'd0;
                        if (job == 2'd3) begin
                            state   <= S_IDLE;
                            old_sel <= new_sel;
                            old_hov <= new_hov;
                        end
                        job <= job + 2'd1;
                    end else if (bi == P) begin
                        bi   <= 5'd0;
                        side <= side + 2'd1;
                    end else begin
                        bi <= bi + 5'd1;
                    end
                end

                S_PREVIEW: begin
                    // scan each part's box row by row, parts 1..6
                    if (pdx == PW - 5'd1) begin
                        pdx <= 5'd0;
                        if (pdy == PH - 5'd1) begin
                            pdy <= 5'd0;
                            if (pv_part == 3'd6)
                                state <= S_IDLE;
                            else
                                pv_part <= pv_part + 3'd1;
                        end else begin
                            pdy <= pdy + 5'd1;
                        end
                    end else begin
                        pdx <= pdx + 5'd1;
                    end
                end

                default: state <= S_IDLE;
            endcase
        end
    end


    //outputs to VGA

    // stage 0: what to write this clock
    reg  [7:0] p_x;
    reg  [6:0] p_y;
    reg        p_we;
    reg        p_ram;     // 1 = colour comes from the Skin RAM (arrives 2 clocks later)
    reg  [8:0] p_col;     // fixed colour when p_ram = 0

    always @* begin
        p_x   = 8'd0;
        p_y   = 7'd0;
        p_we  = 1'b0;
        p_ram = 1'b0;
        p_col = WHITE;
        case (state)
            S_DRAW: begin
                p_x  = SX0 + cx;
                p_y  = SY0 + cy;
                p_we = 1'b1;
                if (erase || (cx >= BW) || (cy >= BH))
                    p_col = WHITE;
                else if ((cx == 8'd0) || (cx == BW - 8'd1) ||
                         (cy == 8'd0) || (cy == BH - 8'd1))
                    p_col = BLACK;
                else
                    p_ram = 1'b1;
            end
            S_BORDER: begin
                p_x   = bx;
                p_y   = by;
                p_we  = job_en;
                p_col = job_colour;
            end
            S_PREVIEW: begin
                p_x   = PX0 + pdx;
                p_y   = PY0 + pdy;
                p_we  = 1'b1;
                p_ram = 1'b1;     // colour comes from the skin RAM
            end
            default: ;
        endcase
    end

    // two delay stages to line up with the Skin RAM read (address + output registers)
    reg [7:0] x_d,  x_d2;
    reg [6:0] y_d,  y_d2;
    reg       we_d, we_d2, ram_d, ram_d2;
    reg [8:0] col_d, col_d2;

    always @(posedge clk) begin
        x_d    <= p_x;    x_d2   <= x_d;
        y_d    <= p_y;    y_d2   <= y_d;
        we_d   <= p_we;   we_d2  <= we_d;
        ram_d  <= p_ram;  ram_d2 <= ram_d;
        col_d  <= p_col;  col_d2 <= col_d;

        vx     <= x_d2;
        vy     <= y_d2;
        vwrite <= we_d2;
        vcolor <= ram_d2 ? rd_q : col_d2;
    end


endmodule