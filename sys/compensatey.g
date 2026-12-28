if !exists(global.yCompMode) ; add this variable check for further implementation (same as xCompMode)
  global yCompMode = "manual"

var mm = 0.0 ; Set default compensation value

if global.yComp != null
    set var.mm = global.yComp
else
    set var.mm = 0.0

if global.yCompMode == "disabled" || var.mm == 0
  M99 ; exit and do not perform compensate Y

if abs(var.mm) > 0.3 ; cancel printing job if compensate Y value is too high
  abort "Printing is cancelled due to high compensate Y value: " ^ var.mm

; Apply Y-tilt via hidden axis A (Rear, driver 1.1). Z stays mapped to all three
; drivers the whole time, so no leadscrew ever de-energizes.
;
; V/W/A are hidden via M584 P4 in config.g. Hidden axes are silently dropped
; from G1, so we un-hide them, re-establish their homed state, move, then hide.
M584 P7                  ; un-hide V/W/A (7 axes visible)
G92 V0 W0 A0             ; re-establish homed state

G91                      ; relative positioning
M400                     ; settle queued motion before the phantom move
G1 A{var.mm} F240        ; lift/lower the rear leadscrew only
G90                      ; absolute positioning
M400 

M584 P4   ; hide V/W/A again (only X/Y/Z/U visible)

echo "Mesh bed adjusted for "^{var.mm}^" mm (used global.yComp value)"