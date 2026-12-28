G90
; Skip retraction if printer is starting up
if global.printerStatus != "prt_starting"
  if state.status == "processing" || state.status == "printing" || state.status == "resuming"
    M83
    if global.tool0RetractDistance != null
      G1 E{global.tool0RetractDistance} F3000
    else
      G1 E-5 F3000

M106 S0

; Move Z to 10mm if lower than that for safety
if move.axes[2].homed && move.axes[2].machinePosition < 10
  if state.status != "processing" || state.status != "printing" || state.status != "pausing" || state.status != "resuming"
    G90
    G1 F18000 Z10

G90
; -999/999 relies on M208 clamping, which does not apply to an unhomed axis.
if move.axes[0].homed && move.axes[3].homed
  G1 X-999 U999 F18000