; Params:
; L - layer count (L0 = setup)

var layer = 0
var layerMax = 240
var bottomBuffer = 19
var topBuffer = 19
var pressureAdvanceMultiplier = 0.0
var calculatedPressureAdvance = 0.0
var rampStartLayer = 0
var rampEndLayer = 0
var rampLayerCount = 0
var toolId = 0
var nozzleTemp = 0
var tempBed = 0
var tempChamber = 0

if exists(param.L)
  set var.layer = param.L

if var.layer == 0
  ; Lowest pressure advance
  M291 R"PA minimum" P"Enter lowest Pressure Advance (seconds):" S6 L0 H1.5 F0
  if exists(global.testPrintPAMin)
    set global.testPrintPAMin = input
  else
    global testPrintPAMin = input

  ; Highest pressure advance
  M291 R"PA maximum" P"Enter highest Pressure Advance (seconds):" S6 L0 H1.5 F0.15
  if exists(global.testPrintPAMax)
    set global.testPrintPAMax = input
  else
    global testPrintPAMax = input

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

  ; Fan speed — stored globally for per-layer reapply
  M291 R"Cooling" P"Enter part-cooling fan (% 0-100)" S5 L0 H100 F0
  if exists(global.testPrintFanSpeed)
    set global.testPrintFanSpeed = input / 100.0
  else
    global testPrintFanSpeed = input / 100.0

  echo >"0:/sys/logs/PressureAdvance.csv" "Layer,Z_Height,PA_Value,Tool_ID"

  var msg1 = "Tool: "^ var.toolId ^ "<br>"
  var msg2 = "Nozzle temperature: " ^ var.nozzleTemp ^ "<br>"
  var msg3 = "Bed temperature: " ^ var.tempBed ^ "<br>"
  var msg4 = "Chamber temperature: " ^ var.tempChamber ^ "<br>"
  var msg5 = "Fan Speed: " ^ floor(global.testPrintFanSpeed * 100) ^"%<br>"
  var msg6 = "Lowest pressure advance: " ^ global.testPrintPAMin ^ "<br>"
  var msg7 = "Highest pressure advance: " ^ global.testPrintPAMax ^ "<br>"
  var msg = var.msg1 ^ var.msg2 ^ var.msg3 ^ var.msg4 ^ var.msg5 ^ var.msg6 ^ var.msg7

  M291 R"Start printing with parameters:" P{var.msg} S4 K{"Yes","No"}
  if input == 1
    abort "Printing has been cancelled by user"

  M568 P{var.toolId} S{var.nozzleTemp} R{var.nozzleTemp}
  M140 S{var.tempBed}
  M141 S{var.tempChamber}
  M106 S0 ; first layer intended to be with disabled fan

  M98 P"0:/sys/initial.g" E{var.toolId} A-34.5564 B34.5564 D-39.7364 J39.6411
; Calculate PA ramp parameters
set var.rampStartLayer = var.bottomBuffer + 1
set var.rampEndLayer = var.layerMax - var.topBuffer
set var.rampLayerCount = var.rampEndLayer - var.bottomBuffer

if var.rampLayerCount <= 0
  echo "Warning: Bottom_Buffer and Top_Buffer leave no room for PA ramp. Using PA_MIN."
  set var.pressureAdvanceMultiplier = 0.0
else
  set var.pressureAdvanceMultiplier = (global.testPrintPAMax - global.testPrintPAMin) / var.rampLayerCount

if var.layer == 0
  echo "Ramp Start Layer:", var.rampStartLayer
  echo "Ramp End Layer:", var.rampEndLayer
  echo "Ramp Layer Count:", var.rampLayerCount
  echo "PA Multiplier per layer:", var.pressureAdvanceMultiplier
  echo "Fan Speed:", global.testPrintFanSpeed

if var.layer > 0
  echo "Setting Pressure Advance for Current Layer:", var.layer

  if var.layer <= var.bottomBuffer
    set var.calculatedPressureAdvance = global.testPrintPAMin
    M572 D0:1 S{var.calculatedPressureAdvance}
  elif var.layer > var.rampEndLayer
    set var.calculatedPressureAdvance = global.testPrintPAMax
    M572 D0:1 S{var.calculatedPressureAdvance}
  else
    set var.calculatedPressureAdvance = global.testPrintPAMin + (var.layer - var.bottomBuffer) * var.pressureAdvanceMultiplier
    M572 D0:1 S{var.calculatedPressureAdvance}

  echo >>"0:/sys/logs/PressureAdvance.csv" {var.layer ^ "," ^ move.axes[2].machinePosition ^ "," ^ move.extruders[state.currentTool].pressureAdvance ^ "," ^ state.currentTool}
  M106 S{global.testPrintFanSpeed}
