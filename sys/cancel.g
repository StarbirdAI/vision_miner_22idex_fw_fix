M106 S0
M106 P1 S0
M106 P3 S0

var heaterStateFile = "0:/sys/user/state/PauseState.csv"

if fileexists(var.heaterStateFile)
  M30 {var.heaterStateFile}

M98 P"0:/sys/user/variables/HepaFan.g"
M106 P7 H3 T35:90 L0.2 X{global.hepaFan}
; Save current temperatures before resetting
var bedTemp = heat.heaters[2].active
var chamberTemp = heat.heaters[3].active
M568 P0 S0 R0
M568 P1 S0 R0
M568 P2 S0 R0
M568 P3 S0 R0
M140 S0 R0    ; Bed heater off
M141 S0       ; Chamber heater off

; Reset tool change globals to null (clears slicer overrides)
set global.tool0RetractDistance = null
set global.tool1RetractDistance = null
set global.tool0ExtrudeDistance = null
set global.tool1ExtrudeDistance = null

; Reload tool change values for next job
M98 P"0:/sys/user/variables/Tool-0-Retract.g"
M98 P"0:/sys/user/variables/Tool-1-Retract.g"
M98 P"0:/sys/user/variables/Tool-0-Extrude.g"
M98 P"0:/sys/user/variables/Tool-1-Extrude.g"

M98 P"0:/sys/led/stop.g"

;reset Z baby stepping if it was saved during the print
M98 P"0:/sys/user/actions/ResetZBabyStep.g"
M400
echo >"0:/sys/user/actions/ResetZBabyStep.g" "; do nothing"

M204 T5000                 ; set the accelerations

; Ask user if they want to keep temperatures (auto-closes after 30s, defaults to Keep Temperature)
M291 R"Keep Temperature?" P"Do you want to keep the bed and chamber temperature?" S4 K{"Keep Temperature", "Set to Zero"} F0 T30

; Restore temperatures if user chose to keep them (or timeout occurred)
if input == 0
  M140 S{var.bedTemp} R{var.bedTemp}
  M141 S{var.chamberTemp}
else
  M84 XYU
  M564 H1 S1                          ; XYU are now unreferenced - re-arm the move guards