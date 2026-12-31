# Run with tclsh run.tcl from the branch condition folder.
cd [file dirname [file normalize [info script]]]
foreach src {br_cond.v tb_br_cond.v} {
    if {![file readable $src]} {puts stderr "Missing $src"; exit 1}
}
set tag "br_cond_[clock format [clock seconds] -format %Y%m%d_%H%M%S]_[pid]"
set log "${tag}.log"
set result br_cond_result.txt
if {[file exists $result]} {file rename $result "previous_${tag}.txt"}
puts "Simulation log: $log"
if {[catch {
    exec xrun -64bit br_cond.v tb_br_cond.v -top tb_br_cond -access +rwc \
        -coverage all -covtest $tag -l $log >@stdout 2>@stderr
} msg]} {
    puts stderr "Xcelium failed: $msg"
    exit 1
}
if {![file isfile $result]} {puts stderr "Missing $result"; exit 1}
file copy $result "${tag}.txt"
set fp [open $result r]
set summary [read $fp]
close $fp
puts "Results: $result and ${tag}.txt"
if {![regexp -line {^FINAL RESULT : PASS$} $summary]} {
    puts stderr "Verification failed or did not complete."
    exit 1
}
puts "Branch condition verification passed."
