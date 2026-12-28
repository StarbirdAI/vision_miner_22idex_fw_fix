; Ensure global variables exist
M98 P"0:/sys/user/variables/XCompMode.g"
M98 P"0:/sys/user/variables/XCompAuto.g"
M98 P"0:/sys/user/variables/XCompManual.g"

var mm = 0.0 ; Set default compensation value

; Set compensation value based on mode
if global.xCompMode == "auto"
  set var.mm = global.xCompAuto
else
  set var.mm = global.xCompManual

if global.xCompMode == "disabled" || var.mm == 0
  M99 ; exit and do not perform compensate X

if abs(var.mm) > 0.3 ; cancel printing job if compensate X value is too high
  abort "Printing is cancelled due to high compensate X value: " ^ var.mm

; Apply X-tilt via hidden axes V (Right, driver 1.0) and W (Left, driver 1.2).
; Opposite signs rotate the bed around Y. Z stays mapped to all three drivers
; the whole time, so no leadscrew ever de-energizes.
;
; V/W/A are hidden via M584 P4 in config.g. Hidden axes are silently dropped
; from G1, so we un-hide them, re-establish their homed state, move, then hide.
M584 P7             ; un-hide V/W/A (7 axes visible)
G92 V0 W0 A0        ; re-establish homed state

G91                                ; relative positioning
M400                               ; settle queued motion before the phantom move
G1 V{var.mm} W{-var.mm} F240       ; tilt: right up, left down (positive mm)
G90                                ; absolute positioning
M400

M584 P4             ; hide V/W/A again (only X/Y/Z/U visible)

echo "Mesh bed adjusted for "^{var.mm}^" mm in "^{global.xCompMode}^" mode"