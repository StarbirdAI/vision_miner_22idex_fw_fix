; params
; F - log/param file (array of [csv, txt] paths)

var logFile = param.F[0]   ; log/csv
var paramFile = param.F[1] ; param/txt

echo >>{var.logFile} "RESULT: FAILED - Heater fault during chamber heating"
echo >>{var.paramFile} ""
echo >>{var.paramFile} "=== HEATER FAULT DURING CHAMBER HEATING ==="
M98 P"0:/sys/lib/logging/LogHeaterFault.g" F{var.logFile, var.paramFile}