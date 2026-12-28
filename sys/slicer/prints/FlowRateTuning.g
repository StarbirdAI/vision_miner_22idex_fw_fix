; Params:
; C - default | fan-speed

var case = null
if exists(param.C)
  set var.case = param.C

if var.case == "default"
  var toolId = 0
  var nozzleTemp = 0
  var tempBed = 0
  var tempChamber = 0
  var pressureAdvance = 0.0

  ; Nozzle selection
  M291 R"Select active nozzle:" P" " K{"Left","Right"} S4
  ;    "Left" → input=0, "Right" → input=1
  if input == 1
    set var.toolId = 1

  M291 R"Nozzle temperature" P"Enter temperature for selected nozzle (°C):" S5 L160 H500 F230
  set var.nozzleTemp = input

  ; Build plate temperature
  M291 R"Bed temperature" P"Enter build plate temperature (°C):" S5 L0 H200 F110
  set var.tempBed = input

  ; Chamber temperature
  M291 R"Chamber temperature" P"Enter Chamber (°C)" S5 L0 H100 F0
  set var.tempChamber = input

  ; Fan speed — stored globally so mid-print fan-speed calls can reapply it
  M291 R"Cooling" P"Enter part-cooling fan (% 0-100)" S5 L0 H100 F0
  if exists(global.testPrintFanSpeed)
    set global.testPrintFanSpeed = input / 100.0
  else
    global testPrintFanSpeed = input / 100.0

  ; Pressure Advance
  M291 R"Pressure Advance" P"Enter Pressure Advance (seconds 0-1.5):" S6 L0 H1.5 F0.035
  set var.pressureAdvance = input

  var msg1 = "Tool: "^ var.toolId ^ "<br>"
  var msg2 = "Nozzle temperature: " ^ var.nozzleTemp ^ "<br>"
  var msg3 = "Bed temperature: " ^ var.tempBed ^ "<br>"
  var msg4 = "Chamber temperature: " ^ var.tempChamber ^ "<br>"
  var msg5 = "Fan Speed: " ^ floor(global.testPrintFanSpeed * 100) ^"%<br>"
  var msg6 = "Pressure Advance: " ^ var.pressureAdvance ^ "<br>"
  var msg = var.msg1 ^ var.msg2 ^ var.msg3 ^ var.msg4 ^ var.msg5 ^ var.msg6

  M291 R"Start printing with parameters:" P{var.msg} S4 K{"Yes","No"}
  if input == 1
    abort "Printing has been cancelled by user"

  M568 P{var.toolId} S{var.nozzleTemp} R{var.nozzleTemp}
  M140 S{var.tempBed}
  M141 S{var.tempChamber}
  M106 S0 ; first layer intended to be with disabled fan
  M572 D0:1 S{var.pressureAdvance}

  M98 P"0:/sys/initial.g" E{var.toolId} A-63.3455 B63.3455 D-93.1814 J93.1808 ;

elif var.case == "fan-speed"
  M106 S{global.testPrintFanSpeed}
