; pause.g
; called when a print from SD card is paused

M400
M204 T5000

; --- Backup heater targets for resume ---
var heaterStateFile = "0:/sys/user/state/PauseState.csv"

if fileexists(var.heaterStateFile)
  M30 {var.heaterStateFile}

echo >>>{var.heaterStateFile} state.currentTool ^ "," ^ tools[0].active[0] ^ "," ^ tools[0].standby[0]
echo >>>{var.heaterStateFile} "," ^ tools[1].active[0] ^ "," ^ tools[1].standby[0]
echo >>>{var.heaterStateFile} "," ^ tools[2].active[0] ^ "," ^ tools[2].active[1] ^ "," ^ tools[2].standby[0] ^ "," ^ tools[2].standby[1]
echo >>>{var.heaterStateFile} "," ^ tools[3].active[0] ^ "," ^ tools[3].active[1] ^ "," ^ tools[3].standby[0] ^ "," ^ tools[3].standby[1]
echo >>{var.heaterStateFile} "," ^ heat.heaters[2].active ^ "," ^ heat.heaters[2].standby ^ "," ^ heat.heaters[3].active

M83                                                                                         ; relative extruder moves
G1 E-20 F{60}*{50}                                                                          ; retract filament
G91                                                                                         ; relative positioning
G1 Z50 F18000                                                                               ; lift Z
G90                                                                                         ; absolute positioning
G1 Y150 F6000


M106 S0

if global.hepaFan > 60
  M106 P7 S60

M568 P0 A0
M568 P1 A0
M568 P2 A0
M568 P3 A0

M208 Z-1 S1                                                                                 ; set axis minima to default

if global.filamentError == true ; If a filament error was detected

  if global.filamentBackup != true ; If the filament backup is not enabled
    ; Ask user about the option to run the filament change script
    M291 R"Filament Runout" P"<p style=""color: red;"">Bed will drop to Z420 in Guided Mode - verify chamber is clear!</p><br>Choose filament change mode:" S4 K{"Guided", "Manual"} F1
    if input == 0
      M98 P"0:/sys/filament_change.g" A1                                                    ; guided change -- A1 skips duplicate prompt
    else
      ; Ask user permission to lower the bed on configured or custom position when filament runs out
      M291 R"Lower Bed?" P"Choose how to position the bed before changing filament:" S4 K{"Configured position", "Custom Z position", "Skip"} F0
      if input == 0
        M98 P"0:/sys/user/actions/LowerBed.g"
      elif input == 1
        M291 R"Custom Bed Position" P"Enter target Z position (mm):" S6 L0 H420 F420 J2
        if result != -1
          G90
          G1 Z{input} F5000
      M291 R"Print Paused" P"Replace filament manually." S2 T0
  
  else ; If the filament backup is enabled
    ; Handle filament runout and switch tools
    var oldTemp = {tools[state.currentTool].active[0], tools[state.currentTool].standby[0]} ; Store the current tool's active temperature
    var oldTool = state.currentTool                                                         ; Store the current tool number
    var nextTool = (var.oldTool == 0) ? 1 : 0                                               ; Calculate the next tool number

    if !exists(global.nextTool)
      global nextTool = var.nextTool
    else
      set global.nextTool = var.nextTool

    T{global.nextTool}                                                                      ; Switch to the next tool
    M568 P{global.nextTool} S{var.oldTemp[0]} R{var.oldTemp[1]}                             ; Set the new tool's temperatures
    M568 P{var.oldTool} S0 R0 

; If one of the heaters failed light alarm LEDs or normal pause LEDs otherwise
if heat.heaters[0].state == "fault" || heat.heaters[1].state == "fault" || heat.heaters[2].state == "fault" || heat.heaters[3].state == "fault"
  M98 P"0:/sys/led/fault.g"  
else
  M98 P"0:/sys/led/pause.g"