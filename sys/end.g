M204 P5000 T5000  ; reset accelerations
M208 Z-1 S1       ; set axis minima to default

M83               ; relative extruder moves
G1 E-40 F3600     ; retract 40mm of filament

G91
G1 Z10
G90

; Always wipe nozzle(s)
M98 P"0:/sys/nozzlewipe.g"

T0 P0
M98 P"0:/sys/tpre0.g"

M98 P"0:/sys/led/end.g"
M98 P"0:/sys/user/actions/LowerBed.g"              ; lower the bed (if needed)
M98 P"0:/sys/user/actions/BedFinishBehavior.g"	   ; decide what to do with bed after printing is finished
M98 P"0:/sys/user/actions/ChamberFinishBehavior.g" ; decide what to do with chamber after printing is finished
M98 P"0:/sys/user/actions/PowerEndBehavior.g"	     ; decide what to do with power after printing is finished

G90

; Extended retraction based on user settings
M98 P"0:/sys/user/actions/RetractFinishBehavior.g"

T0 P0
M98 P"0:/sys/tpre0.g"

var bucketY = -62
if global.brushYPosition != null
  set var.bucketY = global.brushYPosition
G1 X-999 U999 Y{var.bucketY} F18000

; Disable Fans
M106 P3 S0
M106 P1 S0

;Cool Down Tools
M568 P0 S0 R0
M568 P1 S0 R0
M568 P2 S0 R0
M568 P3 S0 R0

M84 XYU
M564 H1 S1                            ; XYU are now unreferenced - re-arm the move guards

M106 P7 H3 T35:90 L0.2 X{global.hepaFan}

; If high-temp mode was active, restore full HEPA speed and notify user
if global.hepaHighTempMode
  M106 P7 H-1
  M106 P7 S{global.hepaFan}
  M291 R"HEPA Filter" P"Please wait before opening the chamber for proper air filtration." S1 T0
  set global.hepaHighTempMode = false

M98 P"0:/sys/user/actions/ResetZBabyStep.g"
G4 S1
echo >"0:/sys/user/actions/ResetZBabyStep.g" "; do nothing"

; Reset tool change globals to null (clears slicer overrides)
set global.tool0RetractDistance = null
set global.tool1RetractDistance = null
set global.tool0ExtrudeDistance = null
set global.tool1ExtrudeDistance = null

; Reload tool change values for next job (restores machine overrides if any)
M98 P"0:/sys/user/variables/Tool-0-Retract.g"
M98 P"0:/sys/user/variables/Tool-1-Retract.g"
M98 P"0:/sys/user/variables/Tool-0-Extrude.g"
M98 P"0:/sys/user/variables/Tool-1-Extrude.g"

if move.axes[2].babystep != 0
	echo "Warning: Adjustment of "^move.axes[2].babystep^" mm was detected, please save Z - Offset"
	M291 S1 R"Save Z-Offset" P{"Adjustment of "^move.axes[2].babystep^" mm was detected.<br>It is recommended to save this Z-Offset adjustment."} T0

M98 P"0:/sys/user/variables/FilamentBackup.g" ; load filament runout tool swap variable

; this is a warning message about HEPA filter failure shown by testing prints (H parameter)
if exists(param.H) && param.H == 1
	if exists(global.testPrintHepaCountCheck) && global.testPrintHepaCountCheck >= 10
		echo "Warning: HEPA filter fan RPM difference detected - fan may be worn out"
		echo >>"0:/sys/eventlog.txt" "Warning: HEPA filter fan RPM difference detected - fan may be worn out"
    set global.testPrintHepaCountCheck = 0
		M98 P"0:/sys/led/fault.g"
		M291 R"HEPA Filter Fan Warning" P"RPM difference detected on HEPA filter fan. The fan may be worn out and may require replacement." S1 T0