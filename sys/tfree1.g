G90
; Skip retraction if printer is starting up
if global.printerStatus != "prt_starting"
  if state.status == "processing" || state.status == "printing" || state.status == "resuming"
    M83
    if global.tool1RetractDistance != null
      G1 E{global.tool1RetractDistance} F3000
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

M400
; Pairs with tpre1.g - both halves are skipped together when Z is unhomed.
if move.axes[2].homed
  G91
  G1 Z{tools[1].offsets[2]}
G90