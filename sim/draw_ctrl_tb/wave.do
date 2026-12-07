onerror {resume}
quietly WaveActivateNextPane {} 0
add wave -noupdate -label CLOCK_50 -radix binary /testbench/CLOCK_50
add wave -noupdate -label KEY -radix binary /testbench/KEY
add wave -noupdate -label cx -radix unsigned /testbench/cx
add wave -noupdate -label cy -radix unsigned /testbench/cy
add wave -noupdate -label left -radix binary /testbench/left
add wave -noupdate -label right -radix binary /testbench/right
add wave -noupdate -label part_id -radix unsigned /testbench/part_id
add wave -noupdate -label tool_id -radix unsigned /testbench/tool_id
add wave -noupdate -divider draw_ctrl
add wave -noupdate -label in_area -radix binary /testbench/U1/in_area
add wave -noupdate -label state -radix binary /testbench/U1/state
add wave -noupdate -label we -radix binary /testbench/U1/we
add wave -noupdate -label ed_x -radix unsigned /testbench/U1/ed_x
add wave -noupdate -label ed_y -radix unsigned /testbench/U1/ed_y
TreeUpdate [SetDefaultTree]
WaveRestoreCursors {{Cursor 1} {10000 ps} 0}
quietly wave cursor active 1
configure wave -namecolwidth 80
configure wave -valuecolwidth 40
configure wave -justifyvalue left
configure wave -signalnamewidth 0
configure wave -snapdistance 10
configure wave -datasetprefix 0
configure wave -rowmargin 4
configure wave -childrowmargin 2
configure wave -gridoffset 0
configure wave -gridperiod 1
configure wave -griddelta 40
configure wave -timeline 0
configure wave -timelineunits ns
update
WaveRestoreZoom {0 ps} {600 ns}
