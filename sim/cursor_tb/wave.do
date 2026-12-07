onerror {resume}
quietly WaveActivateNextPane {} 0
add wave -noupdate -label CLOCK_50 -radix binary /testbench/CLOCK_50
add wave -noupdate -label KEY -radix binary /testbench/KEY
add wave -noupdate -label cx -radix unsigned /testbench/cx
add wave -noupdate -label cy -radix unsigned /testbench/cy
add wave -noupdate -divider vga_controller
add wave -noupdate -label x -radix unsigned /testbench/U1/x
add wave -noupdate -label y -radix unsigned /testbench/U1/y
add wave -noupdate -label VGA_R -radix hexadecimal /testbench/U1/VGA_R
TreeUpdate [SetDefaultTree]
WaveRestoreCursors {{Test 1} {390 ns} 0} {{Test 2} {1390 ns} 0} {{Test 3} {2390 ns} 0} {{Test 4} {3000 ns} 0} {{Test 5} {4390 ns} 0} {{Edge} {8030 ns} 0}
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
WaveRestoreZoom {0 ps} {1000 ns}
