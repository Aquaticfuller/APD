
default:
	gcc lsu_load_store_gen.c -lm -o lsu_load_store_gen.run
	gcc rob_issue_gen.c 	 -lm -o rob_issue_gen.run

run_lsu:
	./lsu_load_store_gen.run
	cat *.txt

run_rob:
	./rob_issue_gen.run 4 2
	cat *.txt

clean:
	rm *.run
	rm *.txt