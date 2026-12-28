M98 P"0:/sys/user/variables/XySquareManual.g"
M98 P"0:/sys/user/variables/XySquareAuto.g"
M98 P"0:/sys/user/variables/XySquareMode.g"

var active = global.xySquareManual
if global.xySquareMode != "manual"
  set var.active = global.xySquareAuto

if !move.axes[1].homed
  M98 P"0:/sys/homey.g" L1

G90
G1 Y0 F6000
M400
G4 S2
M584 Y0.4
G91
G1 Y{-var.active} F150   ; Crossbar Alignment
M400
M584 Y0.1
G1 Y{var.active} F150   ; Crossbar Alignment
M400
M584 Y0.1:0.4
G90
