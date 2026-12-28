var t0 = 0
var t1 = 0
var bed = 0
var chamber = 0
; var fan = 0.0

; --- Tool 0 (left) ---
M291 R"Left nozzle temp" P"Enter Left nozzle (°C)" S5 L160 H500 F230
set var.t0 = input

; --- Tool 1 (right), default matches left ---
M291 R"Right nozzle temp" P"Enter Right nozzle (°C)" S5 L160 H500 F{var.t0}
set var.t1 = input

; --- Bed ---
M291 R"Bed temperature" P"Enter build plate temperature (°C):" S5 L0 H200 F110
set var.bed = input

; --- Chamber (optional) ---
M291 R"Chamber temperature" P"Enter Chamber (°C)" S5 L0 H100 F0
set var.chamber = input

; --- Fan speed (% 0-100) ---
; M291 R"Cooling" P"Enter part-cooling fan (% 0-100)" S5 L0 H100 F0
; set var.fan = input / 100.0
; M106 S{var.fan}

var msg1 = "Tool 0 temperature: "^ var.t0 ^ "<br>"
var msg2 = "Tool 1 temperature: " ^ var.t1 ^ "<br>"
var msg3 = "Bed temperature: " ^ var.bed  ^ "<br>"
var msg4 = "Chamber temperature: " ^ var.chamber ^ "<br>"
;var msg5 = "Fan Speed: " ^ floor(var.fan * 100) ^"%<br>"
var msg = var.msg1 ^ var.msg2 ^ var.msg3 ^ var.msg4 ;^ var.msg5 

M291 R"Start printing with parameters:" P{var.msg} S4 K{"Yes","No"}
if input == 1
  abort "Printing has been cancelled by user"

M568 P0 S{var.t0} R{var.t0}
M568 P1 S{var.t1} R{var.t1}
M140 S{var.bed}
M141 S{var.chamber}

M98 P"0:/sys/initial.g" E0 A-19.9946 B19.9946 D-81.8361 J-41.847