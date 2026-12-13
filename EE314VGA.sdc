# 50 MHz board oscillator and 25 MHz divider driving the VGA/game logic.
create_clock -name board_clock -period 20.000 [get_ports CLOCK_50]
create_generated_clock -name pixel_clock -source [get_ports CLOCK_50] -divide_by 2 [get_registers {*pixel_clock*clk_25MHz*}]
derive_clock_uncertainty
