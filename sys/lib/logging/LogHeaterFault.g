; params
; F - log/param file (array of [csv, txt] paths)

var logFile = param.F[0]   ; log/csv
var paramFile = param.F[1] ; param/txt

echo >>{var.paramFile} "Time: " ^ state.time
if heat.heaters[0].state == "fault"
  echo >>{var.paramFile} "FAULTED: H0 (Left Nozzle) at " ^ heat.heaters[0].current ^ "C target=" ^ heat.heaters[0].active ^ "C"
if heat.heaters[1].state == "fault"
  echo >>{var.paramFile} "FAULTED: H1 (Right Nozzle) at " ^ heat.heaters[1].current ^ "C target=" ^ heat.heaters[1].active ^ "C"
if heat.heaters[2].state == "fault"
  echo >>{var.paramFile} "FAULTED: H2 (Bed) at " ^ heat.heaters[2].current ^ "C target=" ^ heat.heaters[2].active ^ "C"
if heat.heaters[3].state == "fault"
  echo >>{var.paramFile} "FAULTED: H3 (Chamber) at " ^ heat.heaters[3].current ^ "C target=" ^ heat.heaters[3].active ^ "C"