M106 P3 S0
M106 P1 S0

M104 T0 S0 R0 ; Extruder heater off
M104 T1 S0 R0 ; Extruder heater off
M104 T2 S0 R0 ; Extruder heater off
M104 T3 S0 R0 ; Extruder heater off

M208 Z-1 S1         ; set axis minima to default


M98 P"0:/sys/user/actions/BedFinishBehavior.g"	   ; decide what to do with bed after printing is finished
M98 P"0:/sys/user/actions/ChamberFinishBehavior.g" ; decide what to do with chamber after printing is finished

;reset Z baby stepping if it was saved during the print
M98 P"0:/sys/user/actions/ResetZBabyStep.g"
M400
echo >"0:/sys/user/actions/ResetZBabyStep.g" "; do nothing"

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