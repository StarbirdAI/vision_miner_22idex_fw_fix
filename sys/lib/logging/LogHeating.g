; params
; F - log/param file (array of [csv, txt] paths)
; T - last log Time

var logFile = param.F[0]   ; log/csv
var paramFile = param.F[1] ; param/txt
var logLine = ""
var lastLogTime = param.T

set var.logLine = var.lastLogTime ^ "," ^ heat.heaters[2].current
set var.logLine = var.logLine ^ "," ^ heat.heaters[3].current
set var.logLine = var.logLine ^ "," ^ sensors.analog[4].lastReading
set var.logLine = var.logLine ^ "," ^ heat.heaters[0].current
set var.logLine = var.logLine ^ "," ^ heat.heaters[1].current
set var.logLine = var.logLine ^ "," ^ heat.heaters[2].state
set var.logLine = var.logLine ^ "," ^ heat.heaters[3].state
set var.logLine = var.logLine ^ "," ^ heat.heaters[0].state
set var.logLine = var.logLine ^ "," ^ heat.heaters[1].state
set var.logLine = var.logLine ^ "," ^ {fans[7].rpm / 100}
set var.logLine = var.logLine ^ "," ^ fans[7].requestedValue
set var.logLine = var.logLine ^ "," ^ fans[4].requestedValue
set var.logLine = var.logLine ^ "," ^ boards[0].vIn.current
set var.logLine = var.logLine ^ "," ^ boards[1].vIn.current
echo >>{var.logFile} var.logLine