; params
; F - log/param file (array of [csv, txt] paths)
; T - tool active targets (array)
; B - bed target
; C - chamber target

var logFile = param.F[0]   ; log/csv
var paramFile = param.F[1] ; param/txt
var logLine = ""
var tool0Active = param.T[0]
var tool1Active = param.T[1]
var chamberTarget = param.C
var bedTarget = param.B

; ============= Heating Diagnostic Logs =============
; --- CSV temperature log ---
var logHeader = "Elapsed(s),Bed(C),ChamberAir(C)"
set var.logHeader = var.logHeader ^ ",ChamberHeater(C),LeftNozzle(C),RightNozzle(C)"
set var.logHeader = var.logHeader ^ ",BedState,ChamberState,H0State,H1State"
set var.logHeader = var.logHeader ^ ",HEPA_RPM/100,HEPA_Req,ChamberFan_Req"
set var.logHeader = var.logHeader ^ ",Vin_Board0,Vin_Board1"
echo >{var.logFile} var.logHeader

; Log initial state
set var.logLine = "0," ^ heat.heaters[2].current
set var.logLine = var.logLine ^ "," ^ heat.heaters[3].current
set var.logLine = var.logLine ^ "," ^ sensors.analog[4].lastReading
set var.logLine = var.logLine ^ "," ^ heat.heaters[0].current
set var.logLine = var.logLine ^ "," ^ heat.heaters[1].current
set var.logLine = var.logLine ^ "," ^ heat.heaters[2].state
set var.logLine = var.logLine ^ "," ^ heat.heaters[3].state
set var.logLine = var.logLine ^ "," ^ heat.heaters[0].state
set var.logLine = var.logLine ^ "," ^ heat.heaters[1].state
set var.logLine = var.logLine ^ "," ^ {fans[7].rpm / 100}
set var.logLine = var.logLine ^ "," ^ fans[7].requestedValue
set var.logLine = var.logLine ^ "," ^ fans[4].requestedValue
set var.logLine = var.logLine ^ "," ^ boards[0].vIn.current
set var.logLine = var.logLine ^ "," ^ boards[1].vIn.current
echo >>{var.logFile} var.logLine

; --- Heater configuration snapshot ---
echo >{var.paramFile} "=== Print Start Heater Configuration ==="
echo >>{var.paramFile} "Date: " ^ state.time
echo >>{var.paramFile} "Tool 0 target: " ^ var.tool0Active ^ "C | Tool 1 target: " ^ var.tool1Active ^ "C"
echo >>{var.paramFile} "Bed target: " ^ var.bedTarget ^ "C | Chamber target: " ^ var.chamberTarget ^ "C"
echo >>{var.paramFile} "Selected tool: " ^ state.currentTool
echo >>{var.paramFile} ""

; H0 - Left Nozzle
echo >>{var.paramFile} "--- H0 (Left Nozzle) ---"
var paramLine = "M307 H0 R" ^ heat.heaters[0].model.heatingRate
set var.paramLine = var.paramLine ^ " K" ^ heat.heaters[0].model.coolingRate ^ ":" ^ heat.heaters[0].model.fanCoolingRate
set var.paramLine = var.paramLine ^ " D" ^ heat.heaters[0].model.deadTime
set var.paramLine = var.paramLine ^ " E" ^ heat.heaters[0].model.coolingExp
set var.paramLine = var.paramLine ^ " S" ^ heat.heaters[0].model.enabled
echo >>{var.paramFile} var.paramLine
echo >>{var.paramFile} "  maxPwm: " ^ heat.heaters[0].model.maxPwm
echo >>{var.paramFile} "  PID P=" ^ heat.heaters[0].model.pid.p ^ " I=" ^ heat.heaters[0].model.pid.i ^ " D=" ^ heat.heaters[0].model.pid.d
echo >>{var.paramFile} "  M570: faultTime=" ^ heat.heaters[0].maxHeatingFaultTime ^ "s excursion=" ^ heat.heaters[0].maxTempExcursion ^ "C badReads=" ^ heat.heaters[0].maxBadReadings
if #heat.heaters[0].monitors > 0
  var h0m = 0
  while var.h0m < #heat.heaters[0].monitors
    if heat.heaters[0].monitors[var.h0m].condition != "disabled"
      echo >>{var.paramFile} "  Monitor " ^ var.h0m ^ ": " ^ heat.heaters[0].monitors[var.h0m].condition ^ " limit=" ^ heat.heaters[0].monitors[var.h0m].limit ^ " action=" ^ heat.heaters[0].monitors[var.h0m].action
    set var.h0m = var.h0m + 1
echo >>{var.paramFile} ""

; H1 - Right Nozzle
echo >>{var.paramFile} "--- H1 (Right Nozzle) ---"
set var.paramLine = "M307 H1 R" ^ heat.heaters[1].model.heatingRate
set var.paramLine = var.paramLine ^ " K" ^ heat.heaters[1].model.coolingRate ^ ":" ^ heat.heaters[1].model.fanCoolingRate
set var.paramLine = var.paramLine ^ " D" ^ heat.heaters[1].model.deadTime
set var.paramLine = var.paramLine ^ " E" ^ heat.heaters[1].model.coolingExp
set var.paramLine = var.paramLine ^ " S" ^ heat.heaters[1].model.enabled
echo >>{var.paramFile} var.paramLine
echo >>{var.paramFile} "  maxPwm: " ^ heat.heaters[1].model.maxPwm
echo >>{var.paramFile} "  PID P=" ^ heat.heaters[1].model.pid.p ^ " I=" ^ heat.heaters[1].model.pid.i ^ " D=" ^ heat.heaters[1].model.pid.d
echo >>{var.paramFile} "  M570: faultTime=" ^ heat.heaters[1].maxHeatingFaultTime ^ "s excursion=" ^ heat.heaters[1].maxTempExcursion ^ "C badReads=" ^ heat.heaters[1].maxBadReadings
if #heat.heaters[1].monitors > 0
  var h1m = 0
  while var.h1m < #heat.heaters[1].monitors
    if heat.heaters[1].monitors[var.h1m].condition != "disabled"
      echo >>{var.paramFile} "  Monitor " ^ var.h1m ^ ": " ^ heat.heaters[1].monitors[var.h1m].condition ^ " limit=" ^ heat.heaters[1].monitors[var.h1m].limit ^ " action=" ^ heat.heaters[1].monitors[var.h1m].action
    set var.h1m = var.h1m + 1
echo >>{var.paramFile} ""

; H2 - Bed
echo >>{var.paramFile} "--- H2 (Bed Heater) ---"
set var.paramLine = "M307 H2 R" ^ heat.heaters[2].model.heatingRate
set var.paramLine = var.paramLine ^ " K" ^ heat.heaters[2].model.coolingRate ^ ":" ^ heat.heaters[2].model.fanCoolingRate
set var.paramLine = var.paramLine ^ " D" ^ heat.heaters[2].model.deadTime
set var.paramLine = var.paramLine ^ " E" ^ heat.heaters[2].model.coolingExp
set var.paramLine = var.paramLine ^ " S" ^ heat.heaters[2].model.enabled
echo >>{var.paramFile} var.paramLine
echo >>{var.paramFile} "  maxPwm: " ^ heat.heaters[2].model.maxPwm
echo >>{var.paramFile} "  PID P=" ^ heat.heaters[2].model.pid.p ^ " I=" ^ heat.heaters[2].model.pid.i ^ " D=" ^ heat.heaters[2].model.pid.d
echo >>{var.paramFile} "  M570: faultTime=" ^ heat.heaters[2].maxHeatingFaultTime ^ "s excursion=" ^ heat.heaters[2].maxTempExcursion ^ "C badReads=" ^ heat.heaters[2].maxBadReadings
if #heat.heaters[2].monitors > 0
  var h2m = 0
  while var.h2m < #heat.heaters[2].monitors
    if heat.heaters[2].monitors[var.h2m].condition != "disabled"
      echo >>{var.paramFile} "  Monitor " ^ var.h2m ^ ": " ^ heat.heaters[2].monitors[var.h2m].condition ^ " limit=" ^ heat.heaters[2].monitors[var.h2m].limit ^ " action=" ^ heat.heaters[2].monitors[var.h2m].action
    set var.h2m = var.h2m + 1
echo >>{var.paramFile} ""

; H3 - Chamber
echo >>{var.paramFile} "--- H3 (Chamber Heater) ---"
set var.paramLine = "M307 H3 R" ^ heat.heaters[3].model.heatingRate
set var.paramLine = var.paramLine ^ " K" ^ heat.heaters[3].model.coolingRate ^ ":" ^ heat.heaters[3].model.fanCoolingRate
set var.paramLine = var.paramLine ^ " D" ^ heat.heaters[3].model.deadTime
set var.paramLine = var.paramLine ^ " E" ^ heat.heaters[3].model.coolingExp
set var.paramLine = var.paramLine ^ " S" ^ heat.heaters[3].model.enabled
echo >>{var.paramFile} var.paramLine
echo >>{var.paramFile} "  maxPwm: " ^ heat.heaters[3].model.maxPwm
echo >>{var.paramFile} "  PID P=" ^ heat.heaters[3].model.pid.p ^ " I=" ^ heat.heaters[3].model.pid.i ^ " D=" ^ heat.heaters[3].model.pid.d
echo >>{var.paramFile} "  M570: faultTime=" ^ heat.heaters[3].maxHeatingFaultTime ^ "s excursion=" ^ heat.heaters[3].maxTempExcursion ^ "C badReads=" ^ heat.heaters[3].maxBadReadings
if #heat.heaters[3].monitors > 0
  var h3m = 0
  while var.h3m < #heat.heaters[3].monitors
    if heat.heaters[3].monitors[var.h3m].condition != "disabled"
      echo >>{var.paramFile} "  Monitor " ^ var.h3m ^ ": " ^ heat.heaters[3].monitors[var.h3m].condition ^ " limit=" ^ heat.heaters[3].monitors[var.h3m].limit ^ " action=" ^ heat.heaters[3].monitors[var.h3m].action
    set var.h3m = var.h3m + 1
echo >>{var.paramFile} ""

echo >>{var.paramFile} "=== Heater PWM (at print start) ==="
echo >>{var.paramFile} "H0 avgPwm: " ^ heat.heaters[0].avgPwm
echo >>{var.paramFile} "H1 avgPwm: " ^ heat.heaters[1].avgPwm
echo >>{var.paramFile} "H2 avgPwm: " ^ heat.heaters[2].avgPwm
echo >>{var.paramFile} "H3 avgPwm: " ^ heat.heaters[3].avgPwm
echo >>{var.paramFile} ""
echo >>{var.paramFile} "=== Board Voltages ==="
echo >>{var.paramFile} "Board 0 Vin: " ^ boards[0].vIn.current ^ "V (min:" ^ boards[0].vIn.min ^ " max:" ^ boards[0].vIn.max ^ ")"
echo >>{var.paramFile} "Board 1 Vin: " ^ boards[1].vIn.current ^ "V (min:" ^ boards[1].vIn.min ^ " max:" ^ boards[1].vIn.max ^ ")"
echo >>{var.paramFile} ""
echo >>{var.paramFile} "=== MCU Temperatures ==="
echo >>{var.paramFile} "Board 0 MCU: " ^ boards[0].mcuTemp.current ^ "C (min:" ^ boards[0].mcuTemp.min ^ " max:" ^ boards[0].mcuTemp.max ^ ")"
echo >>{var.paramFile} "Board 1 MCU: " ^ boards[1].mcuTemp.current ^ "C (min:" ^ boards[1].mcuTemp.min ^ " max:" ^ boards[1].mcuTemp.max ^ ")"
echo >>{var.paramFile} ""
echo >>{var.paramFile} "=== Firmware ==="
echo >>{var.paramFile} "Board 0: " ^ boards[0].firmwareFileName ^ " v" ^ boards[0].firmwareVersion
echo >>{var.paramFile} "Board 1: " ^ boards[1].firmwareFileName ^ " v" ^ boards[1].firmwareVersion
