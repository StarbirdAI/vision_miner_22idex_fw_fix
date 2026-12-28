M98 P"0:/sys/user/actions/ToolOffset.g"

M400
; Pairs with tfree1.g. Skipped together when Z is unhomed: the offset means nothing
; without a datum, and the move alone wakes three idle leadscrews (idle factor from config.g).
if move.axes[2].homed
  G91
  G1 Z{-tools[1].offsets[2]}
G90