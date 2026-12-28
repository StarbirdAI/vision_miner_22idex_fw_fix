if !move.axes[0].homed || !move.axes[1].homed || !move.axes[3].homed
  M99

var activetool = {state.currentTool}
var targetTool = var.activetool
if exists(param.T)
  set var.targetTool = (param.T)

var motionTool = var.targetTool
if var.targetTool == 2
  ; T2 has duplicate-mode offsets, so it is not safe as a wipe coordinate frame.
  ; Use T3 mirror geometry for simultaneous dual-head wipe, then restore below.
  set var.motionTool = 3

if var.motionTool == 0 || var.motionTool == 1
  M98 P"0:/sys/tpre0.g"                                           ; direct X/U wipes need normal IDEX limits and U direction

var changedTool = false
if var.motionTool >= 0 && var.motionTool != state.currentTool
  if var.motionTool == 3
    T{var.motionTool}                                             ; run T3 macros so U mirrors X during dual-head wipe
  else
    T{var.motionTool} P0                                          ; temporarily activate the requested tool without running change macros
  set var.changedTool = true

var ttt = 0
if var.targetTool == 1
  set var.ttt = 1
elif var.targetTool == 0 || var.targetTool == 2 || var.targetTool == 3
  set var.ttt = 0

; Brush parameters
var brush_length = 20.0  ; Total length of brush in mm
var y_center = -62       ; Default Y center position
if global.brushYPosition != null
  set var.y_center = global.brushYPosition

; Calculate brush boundaries from center and length
var brush_min = var.y_center - (var.brush_length / 2)
var brush_max = var.y_center + (var.brush_length / 2)

; Other parameters
var x_center = -193
var u_center = 193
var xu_offset = 3
var xu_step = 1
var num_wipes = 2
var randomY = 0

M98 P"0:/sys/detachedcheck.g" ; Check if the probe is detached

G1 F18000
G90
if move.axes[0].machinePosition > {move.axes[3].min + 5} || move.axes[3].machinePosition < {move.axes[3].max - 5}
  if state.currentTool == 3 || state.currentTool == 2
    G1 Y{var.brush_max + 50} X-999
  else
    G1 Y{var.brush_max + 50} X-999 U999

G90
G1 Y{var.y_center}                            ; Go to the center of purging bucket
M400

; Wait for Temp
if exists(param.W) && sensors.analog[{state.currentTool}].lastReading < tools[{state.currentTool}].active[0]
  M116 S10 P{state.currentTool}

; Purge fillament (skip if printer is starting up)
if global.printerStatus != "prt_starting"
  if (state.status == "processing" || state.status == "printing" || state.status == "pausing" || state.status == "resuming")
    M83
    if state.currentTool == 0
      if global.tool0ExtrudeDistance != null
        G1 E{global.tool0ExtrudeDistance} F9000
      else
        G1 E10 F9000
    if state.currentTool == 1
      if global.tool1ExtrudeDistance != null
        G1 E{global.tool1ExtrudeDistance} F9000
      else
        G1 E10 F9000


if exists(param.E)
  M83                                                             ; Relative extruder moves
  if state.currentTool == 0 && heat.heaters[state.currentTool].current < 160
    M291 S5 J1 F250 L150 H450 R"Set Left Tool Temperature" P"Please set the temperature for the filament previously loaded in the Left Tool."
    M568 P0 R{input} S{input}
    M568 P0 A2
    M116 P0 S10
  elif state.currentTool == 1 && heat.heaters[state.currentTool].current < 160
    M291 S5 J1 F250 L150 H450 R"Set Right Tool Temperature" P"Please set the temperature for the filament previously loaded in the Right Tool."
    M568 P1 R{input} S{input}
    M568 P1 A2
    M116 P1 S10
  elif state.currentTool != 0 && state.currentTool != 1
    if heat.heaters[0].current < 160 || heat.heaters[1].current < 160
      M291 S5 J1 F250 L150 H450 R"Set Left Tool Temperature" P"Please set the temperature for the filament previously loaded in the Left Tool."
      M568 P2 R{input} S{input}
      M568 P3 R{input} S{input}
      M291 S5 J1 F250 L150 H450 R"Set Right Tool Temperature" P"Please set the temperature for the filament previously loaded in the Right Tool."
      M568 P2 R{input} S{input}
      M568 P3 R{input} S{input}
      M568 P0 A2
      M568 P1 A2
      M116 P0 S10
      M116 P1 S10

  if heat.heaters[0].state == "fault" || heat.heaters[1].state == "fault" || heat.heaters[2].state == "fault" || heat.heaters[3].state == "fault"
    M568 P0 A0
    M568 P1 A0
    M140 S0
    M141 S0
    if var.changedTool && var.motionTool == 3
      T-1                                                        ; run tfree3.g to restore normal IDEX motion before aborting
    G1 X-999 U999 Y150 Z100 F18000
    M291 S1 R"Error" P"Heater fault detected"
    abort "Error: Heater fault detected"
  G1 E{(param.E)} F{60}*{3}                                       ; extrude filament
  M400
  G4 S1

G90
G1 F12000
set var.randomY = random(floor(var.brush_max - var.brush_min + 1)) + var.brush_min
G1 Y{var.randomY}     ; Go to random poit of the brush

if var.ttt = 0

  ; 1st cleaning loop (Staright Left to Right moves)
  if !exists(param.L)
    while iterations < var.num_wipes
      G91
      G1 X25
      M400
      G90
      G1 Y{var.brush_max + 5}
      G1 X-999
      set var.randomY = random(floor(var.brush_max - var.brush_min + 1)) + var.brush_min
      G1 Y{var.randomY} ; Go to random poit of the brush
      M400

  ; 2nd cleaning loop (Ramp Cleaning)
  if exists(param.C)
    G90
    G1 X{var.x_center - var.xu_offset * 2} Y{var.brush_min}
    M400

    while move.axes[0].machinePosition < {var.x_center + var.xu_offset} && iterations < 50
      G91
      G1 X{var.xu_step}
      G90
      G1 Y{var.brush_max}
      G1 Y{var.brush_min}
      M400

    while move.axes[0].machinePosition > {var.x_center - var.xu_offset} && iterations < 50
      G91
      G1 X{-var.xu_step}
      G90
      G1 Y{var.brush_max}
      G1 Y{var.brush_min}
      M400
  G90
  G1 X-999
  G1 Y{var.y_center}                           ; Go to the center of purging bucket

if var.ttt = 1

  ; 1st cleaning loop (Staright Left to Right moves)
  if !exists(param.L)
    while iterations < var.num_wipes
      G91
      G1 U-25
      M400
      G90
      G1 Y{var.brush_max + 5}
      G1 U999
      set var.randomY = random(floor(var.brush_max - var.brush_min + 1)) + var.brush_min
      G1 Y{var.randomY} ; Go to random poit of the brush
      M400
  
  ; 2nd cleaning loop (Ramp Cleaning)
  if exists(param.C)
    G90
    G1 U{var.u_center + var.xu_offset * 2} Y{var.brush_min}
    M400
  
    while move.axes[3].machinePosition > {var.u_center - var.xu_offset} && iterations < 50
      G91
      G1 U{-var.xu_step}
      G90
      G1 Y{var.brush_max}
      G1 Y{var.brush_min}
      M400
  
    while move.axes[3].machinePosition < {var.u_center + var.xu_offset} && iterations < 50
      G91
      G1 U{var.xu_step}
      G90
      G1 Y{var.brush_max}
      G1 Y{var.brush_min}
      M400
  G90
  G1 U999
  G1 Y{var.y_center}                           ; Go to the center of purging bucket

G1 Y{var.y_center}                           ; Go to the center of purging bucket

if var.changedTool && var.motionTool == 3
  T-1                                                            ; run tfree3.g to restore normal IDEX motion before restoring caller tool

if var.changedTool
  if var.activetool >= 0
    T{var.activetool} P0
  else
    T-1 P0