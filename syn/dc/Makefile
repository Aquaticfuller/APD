# Copyright 2021 RISC-V International Open Source Laboratory (RIOS Lab). All rights reserved.
# Use of this source code is governed by a BSD-style
# license that can be found in the LICENSE file.

export DC_HOME = $(dir $(shell which dc_shell))..
export APD_SRC_PATH = $(dir $(shell pwd))

.PHONY: default, clean
default:
	-mkdir build 
	cd build && dc_shell-t -64bit  -f ../dc.tcl
	
clean:
	rm -rf build
