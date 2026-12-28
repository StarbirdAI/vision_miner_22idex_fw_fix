; params
; F - log/param file (array of [log(csv), param(txt)] paths)

var logFile = param.F[0]
var paramFile = param.F[1]

echo >>{var.logFile} "RESULT: FAILED - Heater fault during heat soak"
echo >>{var.paramFile} ""
echo >>{var.paramFile} "=== HEATER FAULT DURING HEAT SOAK ==="
M98 P"0:/sys/lib/logging/LogHeaterFault.g" F{var.logFile, var.paramFile}