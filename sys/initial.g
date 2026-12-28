M98 P"0:/sys/led/start_cold.g"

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

; Set global printer status
set global.printerStatus = "prt_starting"

var S0 = tools[0].active[0]
var S1 = tools[1].active[0]
var R0 = tools[0].standby[0]
var R1 = tools[1].standby[0]

; S0/S1 are nozzle target temperatures. Keep them as temperatures because
; they are used later in M568 commands and as the legacy mode signal.

; Resolve print mode once.
; New slicers pass E as the selected startup tool/mode.
; Without E, keep the legacy temperature-based fallback.
; printTool is the resolved startup tool/mode selected before wipe/print.
; wipeTool is passed to nozzlewipe.g and may differ from printTool.
; Example: alternating two-filament prints start as T0/T1 but wipe both heads via T2.
var printTool = 0
var wipeTool = 0

; No selected nozzle temperature means the slicer did not request a printable tool.
if var.S0 <= 0 && var.S1 <= 0
  M98 P"0:/sys/led/fault.g"
  echo >>"0:/sys/eventlog.txt" "Error: Print cancelled due to Selected Temperature"
  abort "Error: Print cancelled due to Selected Temperature"

if exists(param.E)
  ; E is expected to be an exact tool/mode id: 0=left, 1=right, 2=duplicate, 3=mirror.
  ; Reject fractional or unknown values early instead of reaching T{var.printTool}.
  if param.E == 0 || param.E == 1 || param.E == 2 || param.E == 3
    set var.printTool = param.E
  else
    M98 P"0:/sys/led/fault.g"
    echo >>"0:/sys/eventlog.txt" "Error: Print cancelled due to invalid E parameter"
    abort "Error: Print cancelled due to invalid E parameter"
else
  ; Legacy files have no E parameter, so preserve the old temperature-based behavior.
  if var.S0 > 0 && var.S1 > 0
    set var.printTool = 3
  elif var.S0 > 0
    set var.printTool = 0
  elif var.S1 > 0
    set var.printTool = 1

set var.wipeTool = var.printTool
; If both nozzles are heated and print starts as a single tool,
; this is alternating dual. Wipe both heads via nozzlewipe's T2 path.
if var.S0 > 0 && var.S1 > 0 && (var.printTool == 0 || var.printTool == 1)
  set var.wipeTool = 2

var div_Homing = 100
var div_Cleaning = 20
var nozzlesStarted = false

; --- Pre-calculate heating targets BEFORE preheat M568 commands ---
var bedTarget = heat.heaters[2].active
var bedStartTemp = heat.heaters[2].current
var chamberStartTemp = sensors.analog[3].lastReading
; Nozzles OFF during preheat — started when bed within 10C or chamber within 5C of target

; --- Heating diagnostic logging ---
; Files are deleted at end of initial.g on success; kept on fault for diagnostics
var logFile = "0:/sys/logs/print_start_" ^ state.upTime ^ ".csv"
var paramFile = "0:/sys/logs/print_start_" ^ state.upTime ^ ".txt"
var lastLogTime = -1


; --- configure chamber wait value ---
M98 P"0:/sys/user/variables/ChamberWait.g"
var waitForChamber = true
if heat.heaters[3].active > 0
  if global.chamberWait == false ; chamberWait is nullable so bool comparison is intended
    set var.waitForChamber = false 

  elif global.chamberWait == null ; null means ask
    var msg1 = "Skip chamber heating wait? Otherwise the machine will wait for "
    var msg2 = "the chamber to reach set temperature before starting a print."

    M291 R"Chamber Wait" P{var.msg1 ^ var.msg2} S4 K{"Wait", "Don't Wait"} F0

    if input == 1
      set var.waitForChamber = false

else
  set var.waitForChamber = false

; Preheat (Cold) ===========================================================================

; Nozzles OFF during preheat — started during bed/chamber wait
M568 P0 S{0} R{0} A0
M568 P1 S{0} R{0} A0
M568 P2 S{0} R{0} A0
M568 P3 S{0} R{0} A0

; Reset tool context to T0 before any movement.
; Rationale: printTool may be T2/T3, while P0 skips their tool macros.
; With M563 X0:3, that can leave U bound to X in duplicate-style motion.
; Switching to T0 P0 neutralizes that binding so explicit X+U parking is predictable.
; NOTE: tpre2.g/tpost2.g do not exist in this codebase — duplicate mode has no
; init macros. Therefore any G1 inside T2-state is unsafe. T0 P0 is our shield.
T0 P0
M98 P"0:/sys/tpre0.g"

; Home axes so we can safely command Z moves (bed lowering)
; Skip if already homed (e.g., back-to-back prints)
var bucketY = -62
if global.brushYPosition != null
  set var.bucketY = global.brushYPosition

if !move.axes[0].homed || !move.axes[1].homed || !move.axes[2].homed || !move.axes[3].homed
  M98 P"homeall.g" S1 N1               ; Cold home — probe placed back after (no L1)

; Park before heating with explicit X+U coordinates.
; Safe in any tool state because we're in T0 P0 (no X→U mapping).
; X-999 clamps to X-208. U-999 parks T1 at its bucket; U999 keeps T1 at the safe endstop.
; Parking follows printTool, not wipeTool: alternating E0 keeps U parked safely at U+208.
G90

G1 X-999 U999 Y{var.bucketY} F18000

; ============= Heating Optimization & HEPA Fan Control =============
; Three-tier strategy based on bed target temperature:
;   Tier 1 (<140°C)  — Default heating, gradual HEPA ramp to full speed
;   Tier 2 (140-165°C) — Lower bed to Z350 to reduce HEPA airflow, gradual ramp
;   Tier 3 (>165°C)  — HEPA OFF for bed heating, then 50% for chamber & print

var heatStart = state.upTime
; bedTarget, chamberTarget, chamberStartTemp already set above (pre-preheat)
var bedReached = false
if var.bedTarget > 0
  var bedTol = 5
  if var.bedTarget >= 140
    set var.bedTol = 2
  if abs(heat.heaters[2].current - var.bedTarget) <= var.bedTol
    set var.bedReached = true

; Warn if bed is significantly above target (e.g., switching from PEEK to PLA)
if var.bedTarget > 0 && heat.heaters[2].current > (var.bedTarget + 20)
  echo "Warning: Bed at "^heat.heaters[2].current^"C, target is "^var.bedTarget^"C — waiting for cooldown"

if heat.heaters[3].active > 0
  echo "Chamber target: " ^ heat.heaters[3].active ^ "C (starting from " ^ var.chamberStartTemp ^ "C)"

; Nozzle deferral strategy was already calculated above (before preheat block)

; Initialize HEPA high-temp mode flag (signals end.g to restore full speed)
set global.hepaHighTempMode = false

var hepaTarget = global.hepaFan           ; Default: full user speed
var hepaRamp = 0

; --- Tier 3: Above 165°C — HEPA OFF for bed, then 50% for chamber ---
if var.bedTarget > 165
  set var.hepaTarget = global.hepaFan / 2
  M106 P7 H-1                            ; Switch HEPA to manual control
  M106 P7 S0                             ; HEPA OFF during bed heating
  ; Always lower bed — reduces HEPA airflow when fan kicks in for chamber
  if !var.bedReached
    ; TODO place there warning about lowering bed
    G1 Z350 F3000
    M400
  set global.hepaHighTempMode = true

  ; --- Tier 2: 140-165°C — Lower bed to reduce HEPA airflow ---
elif var.bedTarget >= 140
  if !var.bedReached
    ; TODO place there warning about lowering bed
    G1 Z350 F3000
    M400

; --- Tier 1: Below 140°C — No special action needed ---


M98 P"0:/sys/lib/logging/LogPreHeat.g" F{var.logFile, var.paramFile} T{var.S0, var.S1} C{heat.heaters[3].active} B{var.bedTarget}


; ============= Wait for Bed, Chamber & Heat Soak =============
; Hot beds (>=140C) must fully reach target before homing/meshing.
; For beds <140C, 10C tolerance is acceptable.
var bedWaitTolerance = var.bedTarget >= 140 ? 2 : 10

if !exists(param.W)
  if var.bedReached
    echo "Bed already at target temperature"
  else
    echo "Heating bed..."
    while abs(heat.heaters[2].current - heat.heaters[2].active) > var.bedWaitTolerance
      G4 S1
      if (state.upTime - var.heatStart - var.lastLogTime) >= 1
        set var.lastLogTime = state.upTime - var.heatStart
        M98 P"0:/sys/lib/logging/LogHeating.g" F{var.logFile, var.paramFile} T{var.lastLogTime}
      if heat.heaters[0].state == "fault" || heat.heaters[1].state == "fault" || heat.heaters[2].state == "fault" || heat.heaters[3].state == "fault"
        M98 P"0:/sys/lib/logging/LogBedHeaterFault.g" F{var.logFile, var.paramFile}
        abort "Heater fault during bed heating"
      ; Start nozzles when bed is within 10C of target (only if no chamber wait pending)
      if !var.nozzlesStarted && heat.heaters[2].current >= (heat.heaters[2].active - 10) && !(heat.heaters[3].active > 0 && var.waitForChamber)
        if var.S0 > 0
          M568 P0 S{var.S0 - var.div_Homing} R{var.S0 - var.div_Homing} A2
        if var.S1 > 0
          M568 P1 S{var.S1 - var.div_Homing} R{var.S1 - var.div_Homing} A2
        if var.S0 > 0 && var.S1 > 0
          M568 P2 S{var.S0 - var.div_Homing, var.S1 - var.div_Homing} R{var.S0 - var.div_Homing, var.S1 - var.div_Homing} A2
          M568 P3 S{var.S0 - var.div_Homing, var.S1 - var.div_Homing} R{var.S0 - var.div_Homing, var.S1 - var.div_Homing} A2
        set var.nozzlesStarted = true
        echo "Nozzle heating started (bed within 10C of target)"
    echo "Bed reached target temperature"

  ; --- Tier 3: Ramp HEPA to 50% after bed is hot so chamber can heat ---
  if var.bedTarget > 165
    echo "Bed ready - ramping HEPA to "^floor(var.hepaTarget / 2.55)^"% (50% of user preset "^floor(global.hepaFan / 2.55)^"%)"
    M106 P7 H-1
    while var.hepaRamp < var.hepaTarget
      set var.hepaRamp = min(var.hepaRamp + 10, var.hepaTarget)
      M106 P7 S{var.hepaRamp}
      G4 P500
    M106 P7 S{var.hepaTarget}

  ; --- Chamber Wait & Heat Soak ---
  var chamberWaitTimeout = 2400
  var chamberHeatingStagnationTimeout = 300
  var chamberHeatingStagnationTolerance = 5
  var chamberHeatingStagnationCheckTime = state.upTime
  var chamberHeatingStagnationCheckTemp = heat.heaters[3].current
  var chamberWaitSkipped = false

  if heat.heaters[3].active > 0 && var.waitForChamber
    echo "Waiting for chamber to reach "^heat.heaters[3].active^"C..."
    while heat.heaters[3].current < (heat.heaters[3].active - 5)
      G4 S1
      if heat.heaters[3].current >= (var.chamberHeatingStagnationCheckTemp + var.chamberHeatingStagnationTolerance)
        set var.chamberHeatingStagnationCheckTemp = heat.heaters[3].current
        set var.chamberHeatingStagnationCheckTime = state.upTime
      if (state.upTime - var.chamberHeatingStagnationCheckTime) >= var.chamberHeatingStagnationTimeout
        M98 P"0:/sys/led/fault.g"
        M291 R"Chamber Heating Rate Warning" P{"Chamber temperature has not increased by " ^ var.chamberHeatingStagnationTolerance ^ " °C within " ^ floor((var.chamberHeatingStagnationTimeout / 60)+0.5) ^ " minutes."} S4 K{"Cancel Print", "Start Now"}
        if input == 0
          G4 S1
          M98 P"0:/sys/led/resetstatus.g"
          abort "Print cancelled: chamber heating rate too low"
        M98 P"0:/sys/led/start_cold.g"
        set var.chamberWaitSkipped = true
        break
      if (state.upTime - var.heatStart) >= var.chamberWaitTimeout
        M98 P"0:/sys/led/fault.g"
        M291 R"Chamber Wait Timeout" P{"Chamber has not reached target temperature within " ^ floor((var.chamberWaitTimeout / 60)+0.5) ^ " minutes."} S4 K{"Cancel Print", "Start Now"}
        if input == 0
          G4 S1
          M98 P"0:/sys/led/resetstatus.g"
          abort "Print cancelled: chamber wait timeout"
        M98 P"0:/sys/led/start_cold.g"
        set var.chamberWaitSkipped = true
        break
      if (state.upTime - var.heatStart - var.lastLogTime) >= 1
        set var.lastLogTime = state.upTime - var.heatStart
        M98 P"0:/sys/lib/logging/LogHeating.g" F{var.logFile, var.paramFile} T{var.lastLogTime}
      if heat.heaters[0].state == "fault" || heat.heaters[1].state == "fault" || heat.heaters[2].state == "fault" || heat.heaters[3].state == "fault"
        M98 P"0:/sys/lib/logging/LogChamberHeaterFault.g" F{var.logFile, var.paramFile}
        abort "Heater fault during chamber heating"
    if var.chamberWaitSkipped
      echo "Chamber wait skipped after timeout"
    else
      echo "Chamber reached target temperature"

    ; Start nozzles when chamber reaches target (within 5C of setpoint)
    if !var.nozzlesStarted
      if var.S0 > 0
        M568 P0 S{var.S0 - var.div_Homing} R{var.S0 - var.div_Homing} A2
      if var.S1 > 0
        M568 P1 S{var.S1 - var.div_Homing} R{var.S1 - var.div_Homing} A2
      if var.S0 > 0 && var.S1 > 0
        M568 P2 S{var.S0 - var.div_Homing, var.S1 - var.div_Homing} R{var.S0 - var.div_Homing, var.S1 - var.div_Homing} A2
        M568 P3 S{var.S0 - var.div_Homing, var.S1 - var.div_Homing} R{var.S0 - var.div_Homing, var.S1 - var.div_Homing} A2
      set var.nozzlesStarted = true
      echo "Nozzle heating started (chamber at target)"

    ; Heat soak requires the chamber to have actually reached target;
    ; skip it if the wait was overridden (rate/timeout warning, "Start Now"),
    ; otherwise we'd force more chamber-heating wait right after the user chose to skip it.
    if !var.chamberWaitSkipped
      ; Calculate heat soak based on how cold the chamber started
      var tempDelta = heat.heaters[3].active - var.chamberStartTemp
      var soakTime = 0

      ; Heat soak tuning parameters
      var soakStartPercentage = 0.2       ; No soak needed if chamber started close enough to target
      var soakFullPercentage = 0.65     ; Full soak if chamber started much colder than target
      var soakMaxTime = 300      ; Maximum heat soak time in seconds

      ; Prevent negative delta if chamber started above target
      if var.tempDelta < 0
        set var.tempDelta = 0

      ; Continuous heat soak function: see https://www.desmos.com/calculator/ke64rh7rro

      var soakStartDelta = var.soakStartPercentage * heat.heaters[3].active
      var soakFullDelta = var.soakFullPercentage * heat.heaters[3].active

      if var.tempDelta <= var.soakStartDelta
        set var.soakTime = 0
        echo "Skipping heat soak - chamber is already warm enough"

      elif var.tempDelta >= var.soakFullDelta
        set var.soakTime = var.soakMaxTime
        echo "Heat soaking chamber after cold start for " ^ floor((var.soakTime / 60)+0.5) ^ " minutes"

      else
        set var.soakTime = var.soakMaxTime * ((var.tempDelta - var.soakStartDelta) / (var.soakFullDelta - var.soakStartDelta))
        var beautifulMinutesCount = max(1, floor((var.soakTime / 60)+0.5))
        echo "Heat soaking chamber to stabilize temperature for " ^ var.beautifulMinutesCount ^ " minutes"

      if var.soakTime > 0
        M291 R"Chamber Heat Soak" P"The chamber has reached temperature. The printer is now heat-soaking briefly so the bed, air, frame and printed part environment can stabilize before printing." S1 T30
        var soakStart = state.upTime
        while (state.upTime - var.soakStart) < var.soakTime
          G4 S1
          if (state.upTime - var.heatStart - var.lastLogTime) >= 1
            set var.lastLogTime = state.upTime - var.heatStart
            M98 P"0:/sys/lib/logging/LogHeating.g" F{var.logFile, var.paramFile} T{var.lastLogTime}
          if heat.heaters[0].state == "fault" || heat.heaters[1].state == "fault" || heat.heaters[2].state == "fault" || heat.heaters[3].state == "fault"
            M98 P"0:/sys/lib/logging/LogSoakHeaterFault.g" F{var.logFile, var.paramFile}
            abort "Heater fault during heat soak"
        echo "Heat soak complete"
    else
      echo "Skipping heat soak - chamber wait was overridden"

; Start nozzles if no trigger fired (bedReached + no chamber, param.W, etc.)
if !var.nozzlesStarted
  if var.S0 > 0
    M568 P0 S{var.S0 - var.div_Homing} R{var.S0 - var.div_Homing} A2
  if var.S1 > 0
    M568 P1 S{var.S1 - var.div_Homing} R{var.S1 - var.div_Homing} A2
  if var.S0 > 0 && var.S1 > 0
    M568 P2 S{var.S0 - var.div_Homing, var.S1 - var.div_Homing} R{var.S0 - var.div_Homing, var.S1 - var.div_Homing} A2
    M568 P3 S{var.S0 - var.div_Homing, var.S1 - var.div_Homing} R{var.S0 - var.div_Homing, var.S1 - var.div_Homing} A2
  set var.nozzlesStarted = true
  echo "Nozzle heating started"

; ============= HEPA Fan Gradual Ramp =============
; Tier 3 already ramped above IF wait section ran; otherwise needs ramp here
if var.bedTarget <= 165
  ; Tier 1 & 2: normal ramp to full user speed
  M106 P7 H-1
  while var.hepaRamp < var.hepaTarget
    set var.hepaRamp = min(var.hepaRamp + 10, var.hepaTarget)
    M106 P7 S{var.hepaRamp}
    G4 P500
  M106 P7 S{var.hepaTarget}
elif var.hepaRamp < var.hepaTarget
  ; Tier 3 with param.W: wait section was skipped, HEPA still OFF — ramp now
  echo "HEPA ramp (Tier 3 fallback): ramping to "^floor(var.hepaTarget / 2.55)^"%"
  M106 P7 H-1
  while var.hepaRamp < var.hepaTarget
    set var.hepaRamp = min(var.hepaRamp + 10, var.hepaTarget)
    M106 P7 S{var.hepaRamp}
    G4 P500
  M106 P7 S{var.hepaTarget}

var heatDuration = state.upTime - var.heatStart
var heatMin = floor(var.heatDuration / 60)
var heatSec = mod(var.heatDuration, 60)
if var.heatDuration < 15
  echo "Machine already at temperature"
else
  echo "Preheat completed in "^var.heatMin^"m "^var.heatSec^"s"

; Hot Home & MBC =========================================================================
M98 P"0:/sys/led/start_hot.g"

; Always re-home hot before mesh. Cold home above is only for safe startup moves.
M84 Y
G4 S2
M98 P"homeall.g" S1 L1                 ; Hot home (L1 keeps probe for mesh)
M98 P"0:/sys/xy_squaring.g"

M98 P"0:/sys/user/variables/PeriodicWiping.g"

if exists(param.A) && exists(param.B) && exists(param.D) && exists(param.J)
  M98 P"mesh.g" A{param.A} B{param.B} D{param.D} J{param.J}
else
  M98 P"mesh.g"


;Clean the nozzles ===========================================================================
T{var.printTool}                         ; Select resolved startup tool/mode and run mode init macros

; Pre-heat to 20°C below target for initial cleaning
; Use active-derived standby throughout initial.g to keep nozzles hot;
; original standby (R0/R1) is only restored in the final temp block below
if var.S0 > 0 && var.S1 > 0
  M568 P0 S{var.S0 - var.div_Cleaning} R{var.S0 - var.div_Cleaning} A2
  M568 P1 S{var.S1 - var.div_Cleaning} R{var.S1 - var.div_Cleaning} A2
  M568 P2 S{var.S0 - var.div_Cleaning, var.S1 - var.div_Cleaning} R{var.S0 - var.div_Cleaning, var.S1 - var.div_Cleaning} A2
  M568 P3 S{var.S0 - var.div_Cleaning, var.S1 - var.div_Cleaning} R{var.S0 - var.div_Cleaning, var.S1 - var.div_Cleaning} A2
elif var.S0 > 0
  M568 P0 S{var.S0 - var.div_Cleaning} R{var.S0 - var.div_Cleaning} A2
elif var.S1 > 0
  M568 P1 S{var.S1 - var.div_Cleaning} R{var.S1 - var.div_Cleaning} A2

M98 P"0:/sys/nozzlewipe.g" C1 W1 T{var.wipeTool}
M42 P4 S0
; Get Nozzles up to Full Temp ===========================================================================
if var.S0 > 0 && var.S1 > 0
  M568 P0 S{var.S0} R{var.R0} A2
  M568 P1 S{var.S1} R{var.R1} A2
  M568 P2 S{var.S0, var.S1} R{var.R0, var.R1} A2
  M568 P3 S{var.S0, var.S1} R{var.R0, var.R1} A2
elif var.S0 > 0
  M568 P0 S{var.S0} R{var.R0} A2
  M568 P1 S{0} R{0} A0
  M568 P2 S{0} R{0} A0
  M568 P3 S{0} R{0} A0
elif var.S1 > 0
  M568 P0 S{0} R{0} A0
  M568 P1 S{var.S1} R{var.R1} A2
  M568 P2 S{0} R{0} A0
  M568 P3 S{0} R{0} A0
else
  M98 P"0:/sys/led/fault.g"
  M568 P0 S{0} R{0} A0
  M568 P1 S{0} R{0} A0
  M568 P2 S{0} R{0} A0
  M568 P3 S{0} R{0} A0
  echo >>"0:/sys/eventlog.txt" "Error: Print cancelled due to Selected Temperature"
  abort "Error: Print cancelled due to Selected Temperature"


;Final Purge and Clean the nozzles ===========================================================================
; Final purge with 50mm extrusion for the selected tool(s)
T{var.printTool}  ; Select resolved startup tool/mode and run mode init macros
M98 P"0:/sys/nozzlewipe.g" E50 W1 T{var.wipeTool}

M42 P4 S0

; Final tool selection (use param.E if provided, otherwise keep current selection)
if exists(param.E)
  T{var.printTool}
; If no param.E, tool is already correctly selected from above


M208 Z-1 S1                            ; set axis minima to allow for wider range of Z - Offset
M204 P5000 T5000                       ; set the accelerations

M42 P4 S0

; Delete diagnostic log files (heating succeeded — no fault)
if fileexists(var.logFile)
  M30 {var.logFile}
if fileexists(var.paramFile)
  M30 {var.paramFile}

; Clear the global status
set global.printerStatus = "None"