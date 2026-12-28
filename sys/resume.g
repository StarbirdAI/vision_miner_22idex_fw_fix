; resume.g
; called before a print from SD card is resumed

M204 T5000                 ; set the accelerations

M568 P0 A1
M568 P1 A1
M568 P2 A1
M568 P3 A1

T-1
; Check if resuming after filament runout
if global.filamentError == true && global.filamentBackup == true && state.currentTool != 2 && state.currentTool != 3
  ; Prepare new tool after filament runout  
  T{global.nextTool}                         ; Select the tool active before pause
else
  T R1

; --- Restore heater targets captured by pause.g ---
var heaterStateFile = "0:/sys/user/state/PauseState.csv"
var restoreTolerance = 1

var askAnyway = false
var t0Active = -1
var t0Standby = -1
var t1Active = -1
var t1Standby = -1
var t2Active0 = -1
var t2Active1 = -1
var t2Standby0 = -1
var t2Standby1 = -1
var t3Active0 = -1
var t3Active1 = -1
var t3Standby0 = -1
var t3Standby1 = -1
var bedActive = -1
var bedStandby = -1
var chamberActive = -1

var toolRestorePromptMinTemp = 100
var bedChamberRestorePromptMinTemp = 50

var pauseState = null

if !fileexists(var.heaterStateFile)
  echo "pauseState.csv does not exist - manual temps restore"
  set var.askAnyway = true
else
  set var.pauseState = fileread(var.heaterStateFile, 0, 16, ',')

if !var.askAnyway && !(#var.pauseState == 16)
  echo "Invalid pauseState.csv - manual temps restore"
  set var.askAnyway = true

if !var.askAnyway
  set var.t0Active = var.pauseState[1]
  set var.t0Standby = var.pauseState[2]
  set var.t1Active = var.pauseState[3]
  set var.t1Standby = var.pauseState[4]
  set var.t2Active0 = var.pauseState[5]
  set var.t2Active1 = var.pauseState[6]
  set var.t2Standby0 = var.pauseState[7]
  set var.t2Standby1 = var.pauseState[8]
  set var.t3Active0 = var.pauseState[9]
  set var.t3Active1 = var.pauseState[10]
  set var.t3Standby0 = var.pauseState[11]
  set var.t3Standby1 = var.pauseState[12]
  set var.bedActive = var.pauseState[13]
  set var.bedStandby = var.pauseState[14]
  set var.chamberActive = var.pauseState[15]

if var.askAnyway || (var.t0Active > 0 && tools[0].active[0] >= var.toolRestorePromptMinTemp && abs(tools[0].active[0] - var.t0Active) > var.restoreTolerance)
  M291 S5 J1 F{max(0, min(450, floor(var.t0Active + 0.5)))} L0 H450 R"Set Left Tool Temperature" P"Stored pause temperature differs from the current target. Confirm the temperature for the Left Tool."
  set var.t0Standby = floor(min(input * (var.t0Standby / var.t0Active), input))
  set var.t0Active = input

if var.askAnyway || (var.t1Active > 0 && tools[1].active[0] >= var.toolRestorePromptMinTemp && abs(tools[1].active[0] - var.t1Active) > var.restoreTolerance)
  M291 S5 J1 F{max(0, min(450, floor(var.t1Active + 0.5)))} L0 H450 R"Set Right Tool Temperature" P"Stored pause temperature differs from the current target. Confirm the temperature for the Right Tool."
  set var.t1Standby = floor(min(input * (var.t1Standby / var.t1Active), input))
  set var.t1Active = input

if var.askAnyway || (var.t2Active0 > 0 && tools[2].active[0] >= var.toolRestorePromptMinTemp && abs(tools[2].active[0] - var.t2Active0) > var.restoreTolerance)
  M291 S5 J1 F{max(0, min(450, floor(var.t2Active0 + 0.5)))} L0 H450 R"Set Duplicate Left Temperature" P"Stored pause temperature differs from the current target. Confirm the temperature for the Left Tool in Duplicate Mode."
  set var.t2Standby0 = floor(min(input * (var.t2Standby0 / var.t2Active0), input))
  set var.t2Active0 = input

if var.askAnyway || (var.t2Active1 > 0 && tools[2].active[1] >= var.toolRestorePromptMinTemp && abs(tools[2].active[1] - var.t2Active1) > var.restoreTolerance)
  M291 S5 J1 F{max(0, min(450, floor(var.t2Active1 + 0.5)))} L0 H450 R"Set Duplicate Right Temperature" P"Stored pause temperature differs from the current target. Confirm the temperature for the Right Tool in Duplicate Mode."
  set var.t2Standby1 = floor(min(input * (var.t2Standby1 / var.t2Active1), input))
  set var.t2Active1 = input

if var.askAnyway || (var.t3Active0 > 0 && tools[3].active[0] >= var.toolRestorePromptMinTemp && abs(tools[3].active[0] - var.t3Active0) > var.restoreTolerance)
  M291 S5 J1 F{max(0, min(450, floor(var.t3Active0 + 0.5)))} L0 H450 R"Set Mirror Left Temperature" P"Stored pause temperature differs from the current target. Confirm the temperature for the Left Tool in Mirroring Mode."
  set var.t3Standby0 = floor(min(input * (var.t3Standby0 / var.t3Active0), input))
  set var.t3Active0 = input

if var.askAnyway || (var.t3Active1 > 0 && tools[3].active[1] >= var.toolRestorePromptMinTemp && abs(tools[3].active[1] - var.t3Active1) > var.restoreTolerance)
  M291 S5 J1 F{max(0, min(450, floor(var.t3Active1 + 0.5)))} L0 H450 R"Set Mirror Right Temperature" P"Stored pause temperature differs from the current target. Confirm the temperature for the Right Tool in Mirroring Mode."
  set var.t3Standby1 = floor(min(input * (var.t3Standby1 / var.t3Active1), input))
  set var.t3Active1 = input

if var.askAnyway || (var.bedActive > 0 && heat.heaters[2].active >= var.bedChamberRestorePromptMinTemp && abs(heat.heaters[2].active - var.bedActive) > var.restoreTolerance)
  M291 S5 J1 F{max(0, min(200, floor(var.bedActive + 0.5)))} L0 H200 R"Set Bed Temperature" P"Stored pause temperature differs from the current target. Confirm the temperature for the Bed."
  set var.bedStandby = floor(min(input * (var.bedStandby / var.bedActive), input))
  set var.bedActive = input

if var.askAnyway || (var.chamberActive > 0 && heat.heaters[3].active >= var.bedChamberRestorePromptMinTemp && abs(heat.heaters[3].active - var.chamberActive) > var.restoreTolerance)
  M291 S5 J1 F{max(0, min(100, floor(var.chamberActive + 0.5)))} L0 H100 R"Set Chamber Temperature" P"Stored pause temperature differs from the current target. Confirm the temperature for the Chamber."
  set var.chamberActive = input

M98 P"0:/sys/lib/SetTemperatures.g" L{var.t0Active, var.t0Standby} R{var.t1Active, var.t1Standby} 
M98 P"0:/sys/lib/SetTemperatures.g" D{var.t2Active0, var.t2Standby0, var.t2Active1, var.t2Standby1} M{var.t3Active0, var.t3Standby0, var.t3Active1, var.t3Standby1}
M98 P"0:/sys/lib/SetTemperatures.g" B{var.bedActive, var.bedStandby} C{var.chamberActive, -1}

M472 P{var.heaterStateFile}

;-------chamber wait-----
M98 P"0:/sys/user/variables/ChamberWait.g"
var waitForChamber = true
if heat.heaters[3].active > 0
  if global.chamberWait == false ; chamberWait is nullable so bool comparison is intended
    set var.waitForChamber = false

  elif global.chamberWait == null ; null means ask
    var msg1 = "Skip chamber heating wait? Otherwise the machine will wait for "
    var msg2 = "the chamber to reach set temperature before resuming a print."

    M291 R"Chamber Wait" P{var.msg1 ^ var.msg2} S4 K{"Wait", "Don't Wait"} F0

    if input == 1
      set var.waitForChamber = false
else
  set var.waitForChamber = false

; Only wait for chamber if enabled/requested and chamber target is active
if var.waitForChamber ; && heat.heaters[3].active > 0
  echo "Waiting for chamber to reach "^heat.heaters[3].active^"C..."
  M116 H3 S5
  echo "Chamber reached target temperature"
;-------chamber wait-----

M106 P7 S{global.hepaFan}
M116 P{state.currentTool} S5
M116 H2 S5                                 ; Wait for heaters to reach temperature

M98 P"0:/sys/nozzlewipe.g" E50 W1 C5  
M208 Z-1 S1                                ; Set axis minima for Z-offset


; Move to resume position
G90
G1 R1 Z5 F18000                            ; Move above last print position
G1 R1 X0 Y0 F18000                         ; Move to last print position
G1 R1 Z0                                   ; Lower to last print position

M106 R1                    ; Restore part cooling

set global.filamentBackup = false ; Reset filament runout flag
M98 P"0:/sys/led/resetstatus.g"                ; Reset status LEDs
M204 T5000                 ; set the accelerations