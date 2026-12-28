var changeMode = exists(param.C) && param.C != 0
var tempTolerance = 15

; Set temperature if provided via T parameter
if exists(param.T)
  M568 P{state.currentTool} S{param.T} R{param.T}

if !var.changeMode
  if heat.heaters[state.currentTool].current > heat.heaters[state.currentTool].active + var.tempTolerance
    M291 R"Filament will be retracted" P"Please wait while the nozzle cools down. This may take a few minutes." S1 T15
  elif heat.heaters[state.currentTool].current < heat.heaters[state.currentTool].active - var.tempTolerance
    M291 R"Filament will be retracted" P"Please wait while the nozzle heats up. This may take a few minutes." S1 T15
  else
    M291 R"Filament will be retracted" P"Nozzle is at temperature. Preparing to unload filament." S1 T15
  M98 P"0:/sys/led/resetstatus.g"
  M98 P"0:/sys/led/start_cold.g"

else
  if heat.heaters[state.currentTool].current > heat.heaters[state.currentTool].active + var.tempTolerance
    M291 S2 R"Preparing to unload filament" P"Cooling the active nozzle for filament removal. Please wait..."
  elif heat.heaters[state.currentTool].current < heat.heaters[state.currentTool].active - var.tempTolerance
    M291 S2 R"Preparing to unload filament" P"Heating the active nozzle for filament removal. Please wait..."
  else
    M291 S2 R"Preparing to unload filament" P"Nozzle is at temperature. Preparing to unload filament."
  M98 P"0:/sys/led/resetstatus.g"
  M98 P"0:/sys/led/start_cold.g"


;Unload Speed
var ss = 0
if !exists(param.S)
  set var.ss = 1200
else
  set var.ss = 200


M400
G60 S0 ; Remember last tool selected

if {state.status != "processing" && state.status != "printing" && state.status != "pausing" && state.status != "paused" && state.status != "resuming"} && {!move.axes[0].homed || !move.axes[1].homed || !move.axes[2].homed || !move.axes[3].homed}
  M98 P"homeall.g" N1


T R0 ; Select tool from memory slot
if move.axes[0].homed && move.axes[1].homed && move.axes[2].homed && move.axes[3].homed
  G90
  if move.axes[2].machinePosition < 420
    G1 F18000 Z420
  
  if state.currentTool == 0
    G1 Y0 X0 U999 F18000
  elif state.currentTool == 1
    G1 Y0 U0 X-999 F18000

M116 P{state.currentTool} S15; Wait for the temperatures to be reached
M98 P"0:/sys/led/start_hot.g"
  
; Check for heater fault after waiting for temperature
if heat.heaters[0].state == "fault" || heat.heaters[1].state == "fault" || heat.heaters[2].state == "fault" || heat.heaters[3].state == "fault"
  M568 P0 A0
  M568 P1 A0
  M140 S0
  M141 S0
  if move.axes[0].homed && move.axes[1].homed && move.axes[2].homed && move.axes[3].homed
    G1 X-999 U999 Y150 Z100 F18000
  M291 S1 R"Error" P"Heater fault detected. Operation aborted."
  abort "Error: Heater fault detected"

M291 R"Retracting Filament" P"Filament is now being retracted from the extruder. Please wait..." S1 T15 ; Display message

M83 ; Extruder to relative mode
G1 E20 F{var.ss} ; Extrude
G1 E-20 F600 ; Retract
G1 E-100 F1800 ; Retract
M400 ; Wait for the moves to finish

M98 P"0:/sys/nozzlewipe.g" ; wipe curently active nozzle

if !var.changeMode
  if state.status != "processing" && state.status != "printing" && state.status != "pausing" && state.status != "paused" && state.status != "resuming"
    M568 P{state.currentTool} A0 ; Turn off the heater

M84 E0:1
