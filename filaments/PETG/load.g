var ttt = 240
M568 S{var.ttt} R{var.ttt} ; Set current tool temperature

var msg = "Keep either the lid or front door open for the entire print. "
set var.msg = var.msg ^ "PETG can overheat and clog the heat break in an enclosed chamber."
set var.msg = var.msg ^ "<br><br>If you're just starting, we recommend "
set var.msg = var.msg ^ "printing with ABS or ABS-CF instead."
M291 R"Warning: Clogging Risk" P{var.msg} S2

M98 P"0:/sys/baseload.g"