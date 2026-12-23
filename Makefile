RTL = mux4to1.v decoder2to4.v vote_register.v vote_counter.v smart_voting_machine.v
TB = tb_smart_voting_machine.v
.PHONY: sim wave clean
sim:
	verilator --binary --timing --trace --top-module tb_smart_voting_machine $(RTL) $(TB)
	./obj_dir/Vtb_smart_voting_machine
wave:
	gtkwave voting.vcd
clean:
	rm -rf obj_dir voting.vcd
