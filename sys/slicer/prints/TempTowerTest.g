; Params:
; L - layer count (L0 = setup)

var numTempSteps = 6
var tempDelta = 0.0
var layer = 0
var toolId = 0
var tempBed = 0
var tempChamber = 0

if exists(param.L)
  set var.layer = param.L

if var.layer == 0
  echo >"0:/sys/logs/Temp.csv" "Layer #,Z_Height,Tool_ID,Temp (Set),Temp (Actual)"

  ; Nozzle selection
  M291 R"Select active nozzle:" P" " K{"Left","Right"} S4
  ;    "Left" → input=0, "Right" → input=1
  if input == 1
    set var.toolId = 1

  ; Min temp
  M291 R"Min temperature" P"Enter lowest temperature (°C):" S5 L160 H500 F200
  if exists(global.testPrintTempMin)
    set global.testPrintTempMin = input
  else
    global testPrintTempMin = input

  ; Max temp
  M291 R"Max temperature" P"Enter highest temperature (°C):" S5 L160 H500 F260
  if exists(global.testPrintTempMax)
    set global.testPrintTempMax = input
  else
    global testPrintTempMax = input


  ; Build plate temperature
  M291 R"Bed temperature" P"Enter build plate temperature (°C):" S5 L0 H200 F110
  set var.tempBed = input

  ; Chamber temperature
  M291 R"Chamber temperature" P"Enter Chamber (°C)" S5 L0 H100 F0
  set var.tempChamber = input

  ; Fan speed — stored globally for per-layer reapply
  M291 R"Fan Speed" P"Enter part-cooling fan (% 0-100)" S5 L0 H100 F50
  if exists(global.testPrintFanSpeed)
    set global.testPrintFanSpeed = input / 100.0
  else
    global testPrintFanSpeed = input / 100.0

  set var.tempDelta = (global.testPrintTempMax - global.testPrintTempMin) / (var.numTempSteps - 1)
  echo "Temp for Segment 1:", global.testPrintTempMin
  echo "Temp for Segment 2:", {global.testPrintTempMin + var.tempDelta}
  echo "Temp for Segment 3:", {global.testPrintTempMin + var.tempDelta * 2}
  echo "Temp for Segment 4:", {global.testPrintTempMin + var.tempDelta * 3}
  echo "Temp for Segment 5:", {global.testPrintTempMin + var.tempDelta * 4}
  echo "Temp for Segment 6:", {global.testPrintTempMin + var.tempDelta * 5}
  
  var msg1 = "Tool: "^ var.toolId ^ "<br>"
  var msg2 = "Min temperature: " ^ global.testPrintTempMin ^ "<br>"
  var msg3 = "Max temperature: " ^ global.testPrintTempMax ^ "<br>"
  var msg4 = "Bed temperature: " ^ var.tempBed ^ "<br>"
  var msg5 = "Chamber temperature: " ^ var.tempChamber ^ "<br>"
  var msg6 = "Fan Speed: " ^ floor(global.testPrintFanSpeed * 100) ^"%<br>"
  var msg = var.msg1 ^ var.msg2 ^ var.msg3 ^  var.msg4 ^ var.msg5 ^ var.msg6 

  M291 R"Start printing with parameters:" P{var.msg} S4 K{"Yes","No"}
  if input == 1
    abort "Printing has been cancelled by user"

  M568 P{var.toolId} S{global.testPrintTempMin} R{global.testPrintTempMin}
  M140 S{var.tempBed}
  M141 S{var.tempChamber}
  M106 S0 ; first layer intended to be with disabled fan    

  M98 P"0:/sys/initial.g" E{var.toolId} A-21.4909 B21.4909 D-15.1448 J15.1448

elif var.layer > 0
  set var.tempDelta = (global.testPrintTempMax - global.testPrintTempMin) / (var.numTempSteps - 1)

  if var.layer < 86
    M104 S{global.testPrintTempMin}
  elif var.layer < 167
    M104 S{global.testPrintTempMin + var.tempDelta}
  elif var.layer < 248
    M104 S{global.testPrintTempMin + var.tempDelta * 2}
  elif var.layer < 329
    M104 S{global.testPrintTempMin + var.tempDelta * 3}
  elif var.layer < 411
    M104 S{global.testPrintTempMin + var.tempDelta * 4}
  else
    M104 S{global.testPrintTempMin + var.tempDelta * 5}

  M106 S{global.testPrintFanSpeed}

  echo >>"0:/sys/logs/Temp.csv" {var.layer ^ "," ^ move.axes[2].machinePosition ^ "," ^ state.currentTool ^ "," ^ heat.heaters[state.currentTool].active ^ "," ^ heat.heaters[state.currentTool].current}
