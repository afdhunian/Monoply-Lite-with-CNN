create_clock -name clk -period 20.000 [get_ports clk]
derive_clock_uncertainty
set_clock_uncertainty -add -setup -from [get_clocks clk] -to [get_clocks clk] 0.200
set_clock_uncertainty -add -hold -from [get_clocks clk] -to [get_clocks clk] 0.100
