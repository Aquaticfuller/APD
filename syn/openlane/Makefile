APD_SRC_PATH =$(dir $(shell pwd))..
OPENLANE_SRC_PATH =/home/zfu/rios/OpenLane/designs/apd/src

.PHONY: default, clean
default:
	make clean
	sv2v -I $(APD_SRC_PATH)/include/ -D SYNTHESIS --write=adjacent $(APD_SRC_PATH)/src/*.sv $(APD_SRC_PATH)/src/*/*.sv $(APD_SRC_PATH)/include/*.sv
	rm -rf $(OPENLANE_SRC_PATH)/apd
	mkdir $(OPENLANE_SRC_PATH)/apd
	cp -R $(APD_SRC_PATH)/src/*.v 	$(OPENLANE_SRC_PATH)/apd/
	cp -R $(APD_SRC_PATH)/src/*/*.v $(OPENLANE_SRC_PATH)/apd/

	
clean:
	-rm -f $(APD_SRC_PATH)/include/*.v
	-rm -f $(APD_SRC_PATH)/src/*.v
	-rm -f $(APD_SRC_PATH)/src/*/*.v
