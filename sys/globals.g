; Define persistent global variables and load values from user settings
global APName = "22 IDEX"                                        ; default AP value
M98 P"0:/sys/user/variables/APName.g"

global filamentBackup = false
M98 P"0:/sys/user/variables/FilamentBackup.g"                    ; load filament runout tool swap variable

global heaterFaultTimer = -1                                     ; action after heater fault: -1 auto-shutdown is disabled | 0 turn power off immediately | > 0 turn off after delay
M98 P"0:/sys/user/variables/HeaterFaultTimer.g"

global hepaFan = 191
M98 P"0:/sys/user/variables/HepaFan.g"                           ; load hepa fan speed

global periodicWiping = 0                                        ; disable periodic wiping by default
; loaded in the initial.g macro

global probePickAngle = 170                                      ; Set Z-Probe servo angle
M98 P"0:/sys/user/variables/PickUpAngle.g"

global probePickX = 96.700                                       ; Set X probe pickup position
M98 P"0:/sys/user/variables/PickUpPosition.g"

global probePickY = null
M98 P"0:/sys/user/variables/PickUpPositionY.g"

global stepsCalibration = false
M98 P"0:/sys/user/variables/StepsCalibration.g"

global uOffset = 1.594997
M98 P"0:/sys/user/variables/UOffset.g"

global yOffset = 1.106251
M98 P"0:/sys/user/variables/YOffset.g"

global zOffset = 9.0
M98 P"0:/sys/user/variables/ZOffset.g"

global xCompAuto = 0.0
M98 P"0:/sys/user/variables/XCompAuto.g"                         ; load auto calibration value

global xCompManual = 0.0
M98 P"0:/sys/user/variables/XCompManual.g"                       ; load manual calibration value

global xCompMode = "manual"
M98 P"0:/sys/user/variables/XCompMode.g"                         ; load compensation mode

global xySquareAuto = 0.0
M98 P"0:/sys/user/variables/XySquareAuto.g"                      ; load XY squaring auto value

global xySquareManual = 0.0
M98 P"0:/sys/user/variables/XySquareManual.g"                    ; load XY squaring manual value

global xySquareMode = "manual"
M98 P"0:/sys/user/variables/XySquareMode.g"                      ; load XY squaring mode

global yComp = null
M98 P"0:/sys/user/variables/YComp.g"                             ; load yComp value stored in user settings

global brushYPosition = null
M98 P"0:/sys/user/variables/BrushYPosition.g"                    ; load brush Y center position value

global homeXUPosition = null
M98 P"0:/sys/user/variables/HomeXUPosition.g"                    ; load homing XU position value

global tool1ZOffset = 0.0
M98 P"0:/sys/user/variables/Tool-1-ZOffset.g"

global tool0RetractDistance = null
M98 P"0:/sys/user/variables/Tool-0-Retract.g"                    ; load tool 0 retract value

global tool1RetractDistance = null
M98 P"0:/sys/user/variables/Tool-1-Retract.g"                    ; load tool 1 retract value

global tool0ExtrudeDistance = null
M98 P"0:/sys/user/variables/Tool-0-Extrude.g"                    ; load tool 0 extrude value

global tool1ExtrudeDistance = null
M98 P"0:/sys/user/variables/Tool-1-Extrude.g"                    ; load tool 1 extrude value

global chamberWait = true
M98 P"0:/sys/user/variables/ChamberWait.g"

; Define non-persistent global variables
global periodicWipingLayerCount = 0
global printerStatus = "None"
global filamentError = false
global hepaHighTempMode = false