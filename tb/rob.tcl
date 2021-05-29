# Begin_DVE_Session_Save_Info
# DVE full session
# Saved on Sat May 29 16:37:21 2021
# Designs open: 1
#   V1: vcdplus.vpd
# Toplevel windows open: 2
# 	TopLevel.1
# 	TopLevel.2
#   Source.1: testbench.top_u.dut.frontend_u.inst_buffer_u
#   Wave.1: 64 signals
#   Group count = 7
#   Group rob signal count = 6
#   Group global signal count = 8
#   Group btb signal count = 3
#   Group bht signal count = 9
#   Group Group1 signal count = 4
#   Group Group2 signal count = 34
#   Group Group3 signal count = 0
# End_DVE_Session_Save_Info

# DVE version: Q-2020.03-SP2_Full64
# DVE build date: Sep  1 2020 20:47:52


#<Session mode="Full" path="/home/zfu/rios/apd_from_lab1/apd/tb/rob.tcl" type="Debug">

gui_set_loading_session_type Post
gui_continuetime_set

# Close design
if { [gui_sim_state -check active] } {
    gui_sim_terminate
}
gui_close_db -all
gui_expr_clear_all

# Close all windows
gui_close_window -type Console
gui_close_window -type Wave
gui_close_window -type Source
gui_close_window -type Schematic
gui_close_window -type Data
gui_close_window -type DriverLoad
gui_close_window -type List
gui_close_window -type Memory
gui_close_window -type HSPane
gui_close_window -type DLPane
gui_close_window -type Assertion
gui_close_window -type CovHier
gui_close_window -type CoverageTable
gui_close_window -type CoverageMap
gui_close_window -type CovDetail
gui_close_window -type Local
gui_close_window -type Stack
gui_close_window -type Watch
gui_close_window -type Group
gui_close_window -type Transaction



# Application preferences
gui_set_pref_value -key app_default_font -value {Helvetica,10,-1,5,50,0,0,0,0,0}
gui_src_preferences -tabstop 8 -maxbits 24 -windownumber 1
#<WindowLayout>

# DVE top-level session


# Create and position top-level window: TopLevel.1

if {![gui_exist_window -window TopLevel.1]} {
    set TopLevel.1 [ gui_create_window -type TopLevel \
       -icon $::env(DVE)/auxx/gui/images/toolbars/dvewin.xpm] 
} else { 
    set TopLevel.1 TopLevel.1
}
gui_show_window -window ${TopLevel.1} -show_state normal -rect {{2688 123} {4912 1335}}

# ToolBar settings
gui_set_toolbar_attributes -toolbar {TimeOperations} -dock_state top
gui_set_toolbar_attributes -toolbar {TimeOperations} -offset 0
gui_show_toolbar -toolbar {TimeOperations}
gui_hide_toolbar -toolbar {&File}
gui_set_toolbar_attributes -toolbar {&Edit} -dock_state top
gui_set_toolbar_attributes -toolbar {&Edit} -offset 0
gui_show_toolbar -toolbar {&Edit}
gui_hide_toolbar -toolbar {CopyPaste}
gui_set_toolbar_attributes -toolbar {&Trace} -dock_state top
gui_set_toolbar_attributes -toolbar {&Trace} -offset 0
gui_show_toolbar -toolbar {&Trace}
gui_hide_toolbar -toolbar {TraceInstance}
gui_hide_toolbar -toolbar {BackTrace}
gui_set_toolbar_attributes -toolbar {&Scope} -dock_state top
gui_set_toolbar_attributes -toolbar {&Scope} -offset 0
gui_show_toolbar -toolbar {&Scope}
gui_set_toolbar_attributes -toolbar {&Window} -dock_state top
gui_set_toolbar_attributes -toolbar {&Window} -offset 0
gui_show_toolbar -toolbar {&Window}
gui_set_toolbar_attributes -toolbar {Signal} -dock_state top
gui_set_toolbar_attributes -toolbar {Signal} -offset 0
gui_show_toolbar -toolbar {Signal}
gui_set_toolbar_attributes -toolbar {Zoom} -dock_state top
gui_set_toolbar_attributes -toolbar {Zoom} -offset 0
gui_show_toolbar -toolbar {Zoom}
gui_set_toolbar_attributes -toolbar {Zoom And Pan History} -dock_state top
gui_set_toolbar_attributes -toolbar {Zoom And Pan History} -offset 0
gui_show_toolbar -toolbar {Zoom And Pan History}
gui_set_toolbar_attributes -toolbar {Grid} -dock_state top
gui_set_toolbar_attributes -toolbar {Grid} -offset 0
gui_show_toolbar -toolbar {Grid}
gui_hide_toolbar -toolbar {Simulator}
gui_hide_toolbar -toolbar {Interactive Rewind}
gui_hide_toolbar -toolbar {Testbench}

# End ToolBar settings

# Docked window settings
set HSPane.1 [gui_create_window -type HSPane -parent ${TopLevel.1} -dock_state left -dock_on_new_line true -dock_extent 319]
catch { set Hier.1 [gui_share_window -id ${HSPane.1} -type Hier] }
gui_set_window_pref_key -window ${HSPane.1} -key dock_width -value_type integer -value 319
gui_set_window_pref_key -window ${HSPane.1} -key dock_height -value_type integer -value -1
gui_set_window_pref_key -window ${HSPane.1} -key dock_offset -value_type integer -value 0
gui_update_layout -id ${HSPane.1} {{left 0} {top 0} {width 318} {height 952} {dock_state left} {dock_on_new_line true} {child_hier_colhier 233} {child_hier_coltype 78} {child_hier_colpd 0} {child_hier_col1 0} {child_hier_col2 1} {child_hier_col3 -1}}
set DLPane.1 [gui_create_window -type DLPane -parent ${TopLevel.1} -dock_state left -dock_on_new_line true -dock_extent 105]
catch { set Data.1 [gui_share_window -id ${DLPane.1} -type Data] }
gui_set_window_pref_key -window ${DLPane.1} -key dock_width -value_type integer -value 105
gui_set_window_pref_key -window ${DLPane.1} -key dock_height -value_type integer -value 1294
gui_set_window_pref_key -window ${DLPane.1} -key dock_offset -value_type integer -value 0
gui_update_layout -id ${DLPane.1} {{left 0} {top 0} {width 105} {height 952} {dock_state left} {dock_on_new_line true} {child_data_colvariable 72} {child_data_colvalue 12} {child_data_coltype 17} {child_data_col1 0} {child_data_col2 1} {child_data_col3 2}}
set Console.1 [gui_create_window -type Console -parent ${TopLevel.1} -dock_state bottom -dock_on_new_line true -dock_extent 172]
gui_set_window_pref_key -window ${Console.1} -key dock_width -value_type integer -value -1
gui_set_window_pref_key -window ${Console.1} -key dock_height -value_type integer -value 172
gui_set_window_pref_key -window ${Console.1} -key dock_offset -value_type integer -value 0
gui_update_layout -id ${Console.1} {{left 0} {top 0} {width 295} {height 179} {dock_state bottom} {dock_on_new_line true}}
set DriverLoad.1 [gui_create_window -type DriverLoad -parent ${TopLevel.1} -dock_state bottom -dock_on_new_line false -dock_extent 180]
gui_set_window_pref_key -window ${DriverLoad.1} -key dock_width -value_type integer -value 150
gui_set_window_pref_key -window ${DriverLoad.1} -key dock_height -value_type integer -value 180
gui_set_window_pref_key -window ${DriverLoad.1} -key dock_offset -value_type integer -value 0
gui_update_layout -id ${DriverLoad.1} {{left 0} {top 0} {width 1928} {height 179} {dock_state bottom} {dock_on_new_line false}}
#### Start - Readjusting docked view's offset / size
set dockAreaList { top left right bottom }
foreach dockArea $dockAreaList {
  set viewList [gui_ekki_get_window_ids -active_parent -dock_area $dockArea]
  foreach view $viewList {
      if {[lsearch -exact [gui_get_window_pref_keys -window $view] dock_width] != -1} {
        set dockWidth [gui_get_window_pref_value -window $view -key dock_width]
        set dockHeight [gui_get_window_pref_value -window $view -key dock_height]
        set offset [gui_get_window_pref_value -window $view -key dock_offset]
        if { [string equal "top" $dockArea] || [string equal "bottom" $dockArea]} {
          gui_set_window_attributes -window $view -dock_offset $offset -width $dockWidth
        } else {
          gui_set_window_attributes -window $view -dock_offset $offset -height $dockHeight
        }
      }
  }
}
#### End - Readjusting docked view's offset / size
gui_sync_global -id ${TopLevel.1} -option true

# MDI window settings
set Source.1 [gui_create_window -type {Source}  -parent ${TopLevel.1}]
gui_show_window -window ${Source.1} -show_state maximized
gui_update_layout -id ${Source.1} {{show_state maximized} {dock_state undocked} {dock_on_new_line false}}

# End MDI window settings


# Create and position top-level window: TopLevel.2

if {![gui_exist_window -window TopLevel.2]} {
    set TopLevel.2 [ gui_create_window -type TopLevel \
       -icon $::env(DVE)/auxx/gui/images/toolbars/dvewin.xpm] 
} else { 
    set TopLevel.2 TopLevel.2
}
gui_show_window -window ${TopLevel.2} -show_state maximized -rect {{61 37} {2620 1439}}

# ToolBar settings
gui_set_toolbar_attributes -toolbar {TimeOperations} -dock_state top
gui_set_toolbar_attributes -toolbar {TimeOperations} -offset 0
gui_show_toolbar -toolbar {TimeOperations}
gui_hide_toolbar -toolbar {&File}
gui_set_toolbar_attributes -toolbar {&Edit} -dock_state top
gui_set_toolbar_attributes -toolbar {&Edit} -offset 0
gui_show_toolbar -toolbar {&Edit}
gui_hide_toolbar -toolbar {CopyPaste}
gui_set_toolbar_attributes -toolbar {&Trace} -dock_state top
gui_set_toolbar_attributes -toolbar {&Trace} -offset 0
gui_show_toolbar -toolbar {&Trace}
gui_hide_toolbar -toolbar {TraceInstance}
gui_hide_toolbar -toolbar {BackTrace}
gui_set_toolbar_attributes -toolbar {&Scope} -dock_state top
gui_set_toolbar_attributes -toolbar {&Scope} -offset 0
gui_show_toolbar -toolbar {&Scope}
gui_set_toolbar_attributes -toolbar {&Window} -dock_state top
gui_set_toolbar_attributes -toolbar {&Window} -offset 0
gui_show_toolbar -toolbar {&Window}
gui_set_toolbar_attributes -toolbar {Signal} -dock_state top
gui_set_toolbar_attributes -toolbar {Signal} -offset 0
gui_show_toolbar -toolbar {Signal}
gui_set_toolbar_attributes -toolbar {Zoom} -dock_state top
gui_set_toolbar_attributes -toolbar {Zoom} -offset 0
gui_show_toolbar -toolbar {Zoom}
gui_set_toolbar_attributes -toolbar {Zoom And Pan History} -dock_state top
gui_set_toolbar_attributes -toolbar {Zoom And Pan History} -offset 0
gui_show_toolbar -toolbar {Zoom And Pan History}
gui_set_toolbar_attributes -toolbar {Grid} -dock_state top
gui_set_toolbar_attributes -toolbar {Grid} -offset 0
gui_show_toolbar -toolbar {Grid}
gui_hide_toolbar -toolbar {Simulator}
gui_hide_toolbar -toolbar {Interactive Rewind}
gui_set_toolbar_attributes -toolbar {Testbench} -dock_state top
gui_set_toolbar_attributes -toolbar {Testbench} -offset 0
gui_show_toolbar -toolbar {Testbench}

# End ToolBar settings

# Docked window settings
gui_sync_global -id ${TopLevel.2} -option true

# MDI window settings
set Wave.1 [gui_create_window -type {Wave}  -parent ${TopLevel.2}]
gui_show_window -window ${Wave.1} -show_state maximized
gui_update_layout -id ${Wave.1} {{show_state maximized} {dock_state undocked} {dock_on_new_line false} {child_wave_left 743} {child_wave_right 1811} {child_wave_colname 218} {child_wave_colvalue 521} {child_wave_col1 0} {child_wave_col2 1}}

# End MDI window settings

gui_set_env TOPLEVELS::TARGET_FRAME(Source) ${TopLevel.1}
gui_set_env TOPLEVELS::TARGET_FRAME(Schematic) ${TopLevel.1}
gui_set_env TOPLEVELS::TARGET_FRAME(PathSchematic) ${TopLevel.1}
gui_set_env TOPLEVELS::TARGET_FRAME(Wave) none
gui_set_env TOPLEVELS::TARGET_FRAME(List) none
gui_set_env TOPLEVELS::TARGET_FRAME(Memory) ${TopLevel.1}
gui_set_env TOPLEVELS::TARGET_FRAME(DriverLoad) none
gui_update_statusbar_target_frame ${TopLevel.1}
gui_update_statusbar_target_frame ${TopLevel.2}

#</WindowLayout>

#<Database>

# DVE Open design session: 

if { ![gui_is_db_opened -db {vcdplus.vpd}] } {
	gui_open_db -design V1 -file vcdplus.vpd -nosource
}
gui_set_precision 1ps
gui_set_time_units 1ps
#</Database>

# DVE Global setting session: 


# Global: Bus

# Global: Expressions

# Global: Signal Time Shift

# Global: Signal Compare

# Global: Signal Groups
gui_load_child_values {testbench.top_u.dut.is_stage_u.issue_u}
gui_load_child_values {testbench.top_u.dut.is_stage_u.issue_u.regfile_u}
gui_load_child_values {testbench.top_u.dut.id_stage_u}
gui_load_child_values {testbench.top_u.dut.frontend_u}
gui_load_child_values {testbench.top_u.dut.frontend_u.btb_u}


set _session_group_249 rob
gui_sg_create "$_session_group_249"
set rob "$_session_group_249"

gui_sg_addsignal -group "$_session_group_249" { testbench.top_u.dut.is_stage_u.rob_u.dispatch_entry_i testbench.top_u.dut.is_stage_u.rob_u.ex2wb_i testbench.top_u.dut.ex_stage_u.ex_ready_o testbench.top_u.dut.is_stage_u.rob_u.rob_entry_q testbench.top_u.dut.is_stage_u.rob_u.is2ex_o testbench.top_u.dut.is_stage_u.rob_u.is2ex_valid_o }

set _session_group_250 global
gui_sg_create "$_session_group_250"
set global "$_session_group_250"

gui_sg_addsignal -group "$_session_group_250" { testbench.top_u.dut.is_stage_u.rob_u.clk_i testbench.top_u.dut.is_stage_u.rob_u.rst_ni testbench.top_u.dut.is_stage_u.rob_u.flush_i testbench.top_u.dut.csr_regfile_u.priv_lvl_o testbench.top_u.dut.csr_regfile_u.en_translation_o testbench.top_u.dut.csr_regfile_u.en_ld_st_translation_o testbench.top_u.dut.csr_regfile_u.cycle_q testbench.top_u.dut.is_stage_u.rob_u.wb_pc }

set _session_group_251 btb
gui_sg_create "$_session_group_251"
set btb "$_session_group_251"

gui_sg_addsignal -group "$_session_group_251" { testbench.top_u.dut.frontend_u.fetch_addr_q testbench.top_u.dut.frontend_u.btb_u.NR_ENTRIES testbench.top_u.dut.frontend_u.btb_update }
gui_set_radix -radix {decimal} -signals {V1:testbench.top_u.dut.frontend_u.btb_u.NR_ENTRIES}
gui_set_radix -radix {twosComplement} -signals {V1:testbench.top_u.dut.frontend_u.btb_u.NR_ENTRIES}

set _session_group_252 bht
gui_sg_create "$_session_group_252"
set bht "$_session_group_252"

gui_sg_addsignal -group "$_session_group_252" { testbench.top_u.dut.frontend_u.fetch_addr_q testbench.top_u.dut.frontend_u.bht_update testbench.top_u.dut.frontend_u.bht_prediction testbench.top_u.dut.control_u.flush_csr_q testbench.top_u.dut.control_u.flush_misbp_q testbench.top_u.dut.control_u.resolved_branch_i.target_address testbench.top_u.dut.id_stage_u.inst_decoded testbench.top_u.dut.id_stage_u.bp_addr_o testbench.top_u.dut.control_u.flush_pc_o }

set _session_group_253 Group1
gui_sg_create "$_session_group_253"
set Group1 "$_session_group_253"

gui_sg_addsignal -group "$_session_group_253" { testbench.top_u.dut.is_stage_u.issue_u.regfile_u.mem testbench.top_u.dut.is_stage_u.issue_u.rob2rf_renaming_i testbench.top_u.dut.is_stage_u.issue_u.rob2rf_commit_i testbench.top_u.dut.is_stage_u.issue_u.flush_i }

set _session_group_254 Group2
gui_sg_create "$_session_group_254"
set Group2 "$_session_group_254"

gui_sg_addsignal -group "$_session_group_254" { testbench.top_u.dut.flush_fr testbench.top_u.dut.flush_id testbench.top_u.dut.flush_idfifo testbench.top_u.dut.flush_is testbench.top_u.dut.flush_ex testbench.top_u.dut.flush_cache testbench.top_u.dut.flush_rom testbench.top_u.dut.flush_mmu testbench.top_u.dut.flush_prof testbench.top_u.dut.flush_pc testbench.top_u.dut.frontend_u.btb_prediction testbench.top_u.dut.id_stage_u.inst_decoded testbench.top_u.dut.csr_regfile_u.cycle_q testbench.top_u.dut.is_stage_u.rob_u.wb_pc testbench.top_u.dut.frontend_u.fetch_addr_q testbench.top_u.dut.id_stage_u.issue_entry_d testbench.top_u.dut.id_stage_u.inst_entry_f2d_i testbench.top_u.dut.frontend_u.inst_buffer_u.rff_rd_ptr testbench.top_u.dut.frontend_u.inst_buffer_u.rff_wr_ptr testbench.top_u.dut.frontend_u.inst_buffer_u.rff_free_cnt testbench.top_u.dut.id_stage_u.bp_addr_o testbench.top_u.dut.frontend_u.inst_buffer_u.flush_order_nextcnt testbench.top_u.dut.frontend_u.inst_buffer_u.dff_flush_order testbench.top_u.dut.frontend_u.inst_buffer_u.rd_ptr_state_q testbench.top_u.dut.frontend_u.inst_buffer_u.rd_ptr_state_d testbench.top_u.dut.id_stage_u.issue_entry_id2issue_o testbench.top_u.dut.id_stage_u.bp_id_solve {testbench.top_u.dut.id_stage_u.genblk3[0].bp_unit_u.bp_fetch_i.predict_taken} {testbench.top_u.dut.id_stage_u.genblk3[0].bp_unit_u.bp_fetch_i.valid} testbench.top_u.dut.id_stage_u.issue_entry_id2issue_o testbench.top_u.dut.id_stage_u.bp_flush_o testbench.top_u.dut.frontend_u.flush_i testbench.top_u.dut.frontend_u.inst_buffer_u.line_valid_i testbench.top_u.dut.frontend_u.inst_buffer_u.rff_free_cnt }

set _session_group_255 Group3
gui_sg_create "$_session_group_255"
set Group3 "$_session_group_255"


# Global: Highlighting

# Global: Stack
gui_change_stack_mode -mode list

# Post database loading setting...

# Restore C1 time
gui_set_time -C1_only 366225000



# Save global setting...

# Wave/List view global setting
gui_cov_show_value -switch false

# Close all empty TopLevel windows
foreach __top [gui_ekki_get_window_ids -type TopLevel] {
    if { [llength [gui_ekki_get_window_ids -parent $__top]] == 0} {
        gui_close_window -window $__top
    }
}
gui_set_loading_session_type noSession
# DVE View/pane content session: 


# Hier 'Hier.1'
gui_show_window -window ${Hier.1}
gui_list_set_filter -id ${Hier.1} -list { {Package 1} {All 0} {Process 1} {VirtPowSwitch 0} {UnnamedProcess 1} {UDP 0} {Function 1} {Block 1} {SrsnAndSpaCell 0} {OVA Unit 1} {LeafScCell 1} {LeafVlgCell 1} {Interface 1} {LeafVhdCell 1} {$unit 1} {NamedBlock 1} {Task 1} {VlgPackage 1} {ClassDef 1} {VirtIsoCell 0} }
gui_list_set_filter -id ${Hier.1} -text {*}
gui_hier_list_init -id ${Hier.1}
gui_change_design -id ${Hier.1} -design V1
catch {gui_list_expand -id ${Hier.1} testbench}
catch {gui_list_expand -id ${Hier.1} testbench.top_u}
catch {gui_list_expand -id ${Hier.1} testbench.top_u.dut}
catch {gui_list_expand -id ${Hier.1} testbench.top_u.dut.frontend_u}
catch {gui_list_select -id ${Hier.1} {testbench.top_u.dut.frontend_u.inst_buffer_u}}
gui_view_scroll -id ${Hier.1} -vertical -set 0
gui_view_scroll -id ${Hier.1} -horizontal -set 0

# Data 'Data.1'
gui_list_set_filter -id ${Data.1} -list { {Buffer 1} {Input 1} {Others 1} {Linkage 1} {Output 1} {LowPower 1} {Parameter 1} {All 1} {Aggregate 1} {LibBaseMember 1} {Event 1} {Assertion 1} {Constant 1} {Interface 1} {BaseMembers 1} {Signal 1} {$unit 1} {Inout 1} {Variable 1} }
gui_list_set_filter -id ${Data.1} -text {*}
gui_list_show_data -id ${Data.1} {testbench.top_u.dut.frontend_u.inst_buffer_u}
gui_view_scroll -id ${Data.1} -vertical -set 0
gui_view_scroll -id ${Data.1} -horizontal -set 0
gui_view_scroll -id ${Hier.1} -vertical -set 0
gui_view_scroll -id ${Hier.1} -horizontal -set 0

# Source 'Source.1'
gui_src_value_annotate -id ${Source.1} -switch false
gui_set_env TOGGLE::VALUEANNOTATE 0
gui_open_source -id ${Source.1}  -replace -active testbench.top_u.dut.frontend_u.inst_buffer_u ../src/frontend/inst_buffer.sv
gui_view_scroll -id ${Source.1} -vertical -set 2718
gui_src_set_reusable -id ${Source.1}

# View 'Wave.1'
gui_wv_sync -id ${Wave.1} -switch false
set groupExD [gui_get_pref_value -category Wave -key exclusiveSG]
gui_set_pref_value -category Wave -key exclusiveSG -value {false}
set origWaveHeight [gui_get_pref_value -category Wave -key waveRowHeight]
gui_list_set_height -id Wave -height 25
set origGroupCreationState [gui_list_create_group_when_add -wave]
gui_list_create_group_when_add -wave -disable
gui_marker_set_ref -id ${Wave.1}  C1
gui_wv_zoom_timerange -id ${Wave.1} 0 565249
gui_list_add_group -id ${Wave.1} -after {New Group} {global}
gui_list_add_group -id ${Wave.1} -after {New Group} {btb}
gui_list_add_group -id ${Wave.1} -after {New Group} {bht}
gui_list_add_group -id ${Wave.1} -after {New Group} {rob}
gui_list_add_group -id ${Wave.1} -after {New Group} {Group1}
gui_list_add_group -id ${Wave.1} -after {New Group} {Group2}
gui_list_add_group -id ${Wave.1} -after {New Group} {Group3}
gui_list_collapse -id ${Wave.1} Group1
gui_list_expand -id ${Wave.1} testbench.top_u.dut.frontend_u.btb_update
gui_list_expand -id ${Wave.1} testbench.top_u.dut.frontend_u.bht_update
gui_list_expand -id ${Wave.1} testbench.top_u.dut.id_stage_u.inst_decoded
gui_list_expand -id ${Wave.1} {testbench.top_u.dut.id_stage_u.inst_decoded[1]}
gui_list_expand -id ${Wave.1} {testbench.top_u.dut.id_stage_u.inst_decoded[1].bp}
gui_list_expand -id ${Wave.1} testbench.top_u.dut.is_stage_u.rob_u.rob_entry_q
gui_list_expand -id ${Wave.1} {testbench.top_u.dut.is_stage_u.rob_u.rob_entry_q[0]}
gui_list_expand -id ${Wave.1} {testbench.top_u.dut.is_stage_u.rob_u.rob_entry_q[0].opcode}
gui_list_expand -id ${Wave.1} {testbench.top_u.dut.is_stage_u.rob_u.rob_entry_q[0].opcode.bp}
gui_list_expand -id ${Wave.1} testbench.top_u.dut.id_stage_u.inst_entry_f2d_i
gui_list_expand -id ${Wave.1} testbench.top_u.dut.id_stage_u.inst_entry_f2d_i.issue_inst
gui_list_expand -id ${Wave.1} {testbench.top_u.dut.id_stage_u.inst_entry_f2d_i.issue_inst[1]}
gui_list_expand -id ${Wave.1} {testbench.top_u.dut.id_stage_u.inst_entry_f2d_i.issue_inst[0]}
gui_list_expand -id ${Wave.1} testbench.top_u.dut.id_stage_u.issue_entry_id2issue_o
gui_list_expand -id ${Wave.1} testbench.top_u.dut.id_stage_u.issue_entry_id2issue_o.issue_inst
gui_list_expand -id ${Wave.1} {testbench.top_u.dut.id_stage_u.issue_entry_id2issue_o.issue_inst[1]}
gui_list_expand -id ${Wave.1} {testbench.top_u.dut.id_stage_u.issue_entry_id2issue_o.issue_inst[1].sbe}
gui_list_expand -id ${Wave.1} {testbench.top_u.dut.id_stage_u.issue_entry_id2issue_o.issue_inst[0]}
gui_list_expand -id ${Wave.1} {testbench.top_u.dut.id_stage_u.issue_entry_id2issue_o.issue_inst[0].sbe}
gui_list_expand -id ${Wave.1} {testbench.top_u.dut.id_stage_u.issue_entry_id2issue_o.issue_inst[0].sbe.bp}
gui_list_expand -id ${Wave.1} testbench.top_u.dut.id_stage_u.bp_id_solve
gui_list_expand -id ${Wave.1} {testbench.top_u.dut.id_stage_u.bp_id_solve[1]}
gui_list_expand -id ${Wave.1} {testbench.top_u.dut.id_stage_u.bp_id_solve[0]}
gui_list_select -id ${Wave.1} {testbench.top_u.dut.is_stage_u.rob_u.wb_pc testbench.top_u.dut.frontend_u.fetch_addr_q {testbench.top_u.dut.id_stage_u.inst_entry_f2d_i.issue_inst[1].addr} {testbench.top_u.dut.id_stage_u.inst_entry_f2d_i.issue_inst[1].valid} {testbench.top_u.dut.id_stage_u.inst_entry_f2d_i.issue_inst[0].addr} {testbench.top_u.dut.id_stage_u.inst_entry_f2d_i.issue_inst[0].valid} testbench.top_u.dut.frontend_u.inst_buffer_u.rff_free_cnt }
gui_set_radix -radix enum_toggle -signal {{testbench.top_u.dut.id_stage_u.issue_entry_id2issue_o.issue_inst[0].sbe.fu}}
gui_set_radix -radix enum_toggle -signal {{testbench.top_u.dut.id_stage_u.issue_entry_id2issue_o.issue_inst[0].sbe.op}}
gui_set_radix -radix enum_toggle -signal {{testbench.top_u.dut.id_stage_u.issue_entry_id2issue_o.issue_inst[0].sbe.bp.cf}}
gui_set_radix -radix enum_toggle -signal {{testbench.top_u.dut.id_stage_u.bp_id_solve[1].cf}}
gui_set_radix -radix enum_toggle -signal {{testbench.top_u.dut.id_stage_u.bp_id_solve[0].cf}}
gui_seek_criteria -id ${Wave.1} {Any Edge}



gui_set_env TOGGLE::DEFAULT_WAVE_WINDOW ${Wave.1}
gui_set_pref_value -category Wave -key exclusiveSG -value $groupExD
gui_list_set_height -id Wave -height $origWaveHeight
if {$origGroupCreationState} {
	gui_list_create_group_when_add -wave -enable
}
if { $groupExD } {
 gui_msg_report -code DVWW028
}
gui_list_set_filter -id ${Wave.1} -list { {Buffer 1} {Input 1} {Others 1} {Linkage 1} {Output 1} {Parameter 1} {All 1} {Aggregate 1} {LibBaseMember 1} {Event 1} {Assertion 1} {Constant 1} {Interface 1} {BaseMembers 1} {Signal 1} {$unit 1} {Inout 1} {Variable 1} }
gui_list_set_filter -id ${Wave.1} -text {*}
gui_list_set_insertion_bar  -id ${Wave.1} -group Group2  -item {testbench.top_u.dut.frontend_u.inst_buffer_u.rd_ptr_state_d[31:0]} -position below

gui_marker_move -id ${Wave.1} {C1} 366225000
gui_view_scroll -id ${Wave.1} -vertical -set 0
gui_show_grid -id ${Wave.1} -enable false

# DriverLoad 'DriverLoad.1'
gui_get_drivers -session -id ${DriverLoad.1} -signal {testbench.top_u.dut.is_stage_u.rob_u.issue_index[1:0]} -time 0 -starttime 95000
gui_get_drivers -session -id ${DriverLoad.1} -signal testbench.top_u.dut.csr_regfile_u.en_ld_st_translation_o -time 0 -starttime 995000
gui_get_drivers -session -id ${DriverLoad.1} -signal testbench.top_u.dut.csr_regfile_u.en_ld_st_translation_q -time 0 -starttime 995000
gui_get_drivers -session -id ${DriverLoad.1} -signal testbench.top_u.dut.control_u.csr_flush_i -time 11075000 -starttime 11075000
gui_get_drivers -session -id ${DriverLoad.1} -signal testbench.top_u.dut.is2ex_entry_valid -time 11055000 -starttime 11075000
gui_get_drivers -session -id ${DriverLoad.1} -signal testbench.top_u.dut.is_stage_u.rob_u.issue_valid_comb -time 11065000 -starttime 11075000
gui_get_drivers -session -id ${DriverLoad.1} -signal testbench.top_u.dut.ex_stage_u.fence_en -time 785000 -starttime 1185000
gui_get_drivers -session -id ${DriverLoad.1} -signal testbench.top_u.dut.ex_stage_u.ex_ready_o -time 175655000 -starttime 175755000
gui_get_drivers -session -id ${DriverLoad.1} -signal testbench.top_u.dut.ex_stage_u.lsu_ready -time 175635000 -starttime 175755000
gui_get_drivers -session -id ${DriverLoad.1} -signal testbench.top_u.dut.ex_stage_u.load_store_unit_u.dc2lsu_i -time 175625000 -starttime 175755000
gui_get_drivers -session -id ${DriverLoad.1} -signal testbench.top_u.dut.dcache_ready -time 175625000 -starttime 175755000
gui_get_drivers -session -id ${DriverLoad.1} -signal testbench.top_u.dut.cache_subsystem_u.dc_ready -time 175625000 -starttime 175755000
gui_get_drivers -session -id ${DriverLoad.1} -signal testbench.top_u.dut.cache_subsystem_u.l1_st_wt_en -time 175625000 -starttime 175635000
gui_get_drivers -session -id ${DriverLoad.1} -signal {testbench.top_u.dut.cache_subsystem_u.dcache_req_ports_i[1].req_valid} -time 175625000 -starttime 175635000
gui_get_drivers -session -id ${DriverLoad.1} -signal testbench.top_u.dut.lsu2dc.valid -time 175625000 -starttime 175635000
gui_get_drivers -session -id ${DriverLoad.1} -signal testbench.top_u.dut.ex_stage_u.load_store_unit_u.lsu_data_in_fun.req_valid -time 175625000 -starttime 175635000
gui_get_drivers -session -id ${DriverLoad.1} -signal testbench.top_u.dut.cache_subsystem_u.dc_ready -time 175625000 -starttime 175635000
gui_get_drivers -session -id ${DriverLoad.1} -signal testbench.top_u.dut.csr_regfile_u.mstatus_d -time 0 -starttime 425000
gui_get_drivers -session -id ${DriverLoad.1} -signal testbench.top_u.dut.id_stage_u.issue_entry_d -time 23505000 -starttime 23505000
gui_get_drivers -session -id ${DriverLoad.1} -signal {testbench.top_u.dut.frontend_u.inst_buffer_u.flush_order_nextcnt[4:0]} -time 366165000 -starttime 366225000
gui_get_drivers -session -id ${DriverLoad.1} -signal {testbench.top_u.dut.frontend_u.inst_buffer_u.rd_ptr_state_d[31:0]} -time 366195000 -starttime 366225000
# Restore toplevel window zorder
# The toplevel window could be closed if it has no view/pane
if {[gui_exist_window -window ${TopLevel.1}]} {
	gui_set_active_window -window ${TopLevel.1}
	gui_set_active_window -window ${Source.1}
	gui_set_active_window -window ${DriverLoad.1}
}
if {[gui_exist_window -window ${TopLevel.2}]} {
	gui_set_active_window -window ${TopLevel.2}
	gui_set_active_window -window ${Wave.1}
}
#</Session>

