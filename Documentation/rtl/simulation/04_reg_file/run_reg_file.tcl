# tclsh run_reg_file.tcl          Run and print the SimVision command
# tclsh run_reg_file.tcl --gui    Also open the recorded database
cd [file dirname [file normalize [info script]]]
proc stopRun {reason} {puts stderr $reason; exit 1}
foreach src {reg_file.v tb_reg_file.v} {
    if {![file readable $src]} {stopRun "Missing [file join [pwd] $src]"}
}
if {[auto_execok xrun] eq ""} {stopRun "Load the Cadence environment first. xrun is missing from PATH."}
set tag "reg_file_[clock format [clock seconds] -format %Y%m%d_%H%M%S]_[pid]"
set db [file join [pwd] "${tag}.shm"]
set log [file join [pwd] "${tag}.log"]
set input "${tag}_probe.tcl"
set result reg_file_result.txt

# Xcelium executes these simulator commands before advancing time.
set fp [open $input w]
puts $fp [list database -open waves -shm -into $db -default]
puts $fp {probe -create -database waves tb_reg_file -all -depth all}
puts $fp run
puts $fp exit
close $fp
if {[file exists $result]} {file rename $result "previous_${tag}.txt"}
puts "Working directory: [pwd]"
puts "Simulation log: $log"
puts "Requested waveform: $db"
set failed [catch {
    exec xrun -64bit reg_file.v tb_reg_file.v -top tb_reg_file -access +rwc \
        -input $input -coverage all -covtest $tag -l $log >@stdout 2>@stderr
} message]
set passed 0
if {[file isfile $result]} {
    file copy $result "${tag}.txt"
    set fp [open $result r]
    set passed [regexp -line {^FINAL RESULT : PASS$} [read $fp]]
    close $fp
    puts "Results: $result and ${tag}.txt"
}
if {$failed} {puts stderr "Xcelium reported: $message"}
set ready 0
foreach trace [glob -nocomplain -directory $db *.trn] {
    if {[file size $trace] > 0} {set ready 1}
}
if {!$ready} {
    puts stderr "No nonempty .trn trace in $db"
    if {[file readable $log]} {
        set fp [open $log r]
        while {[gets $fp line] >= 0} {
            if {[regexp -nocase {database|probe|shm|error|\*[EF],} $line]} {puts stderr $line}
        }
        close $fp
    }
    stopRun "Check $log and $input for the failing command."
}
puts "Waveform recorded: $db"
puts "Open with: simvision \"$db\" &"
if {[lsearch -exact $argv --gui] >= 0} {
    if {[catch {exec simvision $db &} note]} {stopRun "Cannot start SimVision: $note"}
}
if {$failed || !$passed} {stopRun "Run failed or PASS summary missing. Check $log."}
puts "Register file verification passed."
