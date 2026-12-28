; params
; L - array of {Active, Standby} for Left tool (T0)
; R - array of {Active, Standby} for Right tool (T1)
; D - array of {Left Active, Left Standby, Right Active, Right Standby} for Duplicate mode (T2)
; M - array of {Left Active, Left Standby, Right Active, Right Standby} for Mirror mode (T3)
; B - array of {Active, Standby} for Bed
; C - array of {Active, Standby} for Chamber
;
; Convention:
; - missing parameter  -> do not change anything for that group
; - missing array item -> do not change that specific temperature
; - value -1          -> do not change that specific temperature


; --------------------
; T0 Left single tool
; --------------------

if exists(param.L)
  if #param.L > 0
    if param.L[0] != -1
      M568 P0 S{param.L[0]}

  if #param.L > 1
    if param.L[1] != -1
      M568 P0 R{param.L[1]}


; --------------------
; T1 Right single tool
; --------------------

if exists(param.R)
  if #param.R > 0
    if param.R[0] != -1
      M568 P1 S{param.R[0]}

  if #param.R > 1
    if param.R[1] != -1
      M568 P1 R{param.R[1]}


; --------------------
; T2 Duplicate mode
; D = {Left Active, Left Standby, Right Active, Right Standby}
; --------------------

var t2Active0 = tools[2].active[0]
var t2Active1 = tools[2].active[1]
var t2Standby0 = tools[2].standby[0]
var t2Standby1 = tools[2].standby[1]

var setT2Active = false
var setT2Standby = false

if exists(param.D)
  if #param.D > 0
    if param.D[0] != -1
      set var.t2Active0 = param.D[0]
      set var.setT2Active = true

  if #param.D > 1
    if param.D[1] != -1
      set var.t2Standby0 = param.D[1]
      set var.setT2Standby = true

  if #param.D > 2
    if param.D[2] != -1
      set var.t2Active1 = param.D[2]
      set var.setT2Active = true

  if #param.D > 3
    if param.D[3] != -1
      set var.t2Standby1 = param.D[3]
      set var.setT2Standby = true

if var.setT2Active
  M568 P2 S{var.t2Active0, var.t2Active1}

if var.setT2Standby
  M568 P2 R{var.t2Standby0, var.t2Standby1}


; --------------------
; T3 Mirror mode
; M = {Left Active, Left Standby, Right Active, Right Standby}
; --------------------

var t3Active0 = tools[3].active[0]
var t3Active1 = tools[3].active[1]
var t3Standby0 = tools[3].standby[0]
var t3Standby1 = tools[3].standby[1]

var setT3Active = false
var setT3Standby = false

if exists(param.M)
  if #param.M > 0
    if param.M[0] != -1
      set var.t3Active0 = param.M[0]
      set var.setT3Active = true

  if #param.M > 1
    if param.M[1] != -1
      set var.t3Standby0 = param.M[1]
      set var.setT3Standby = true

  if #param.M > 2
    if param.M[2] != -1
      set var.t3Active1 = param.M[2]
      set var.setT3Active = true

  if #param.M > 3
    if param.M[3] != -1
      set var.t3Standby1 = param.M[3]
      set var.setT3Standby = true

if var.setT3Active
  M568 P3 S{var.t3Active0, var.t3Active1}

if var.setT3Standby
  M568 P3 R{var.t3Standby0, var.t3Standby1}


; --------------------
; Bed
; B = {Active, Standby}
; --------------------

if exists(param.B)
  if #param.B > 0
    if param.B[0] != -1
      M140 S{param.B[0]}

  if #param.B > 1
    if param.B[1] != -1
      M140 R{param.B[1]}


; --------------------
; Chamber
; C = {Active, Standby}
; --------------------

if exists(param.C)
  if #param.C > 0
    if param.C[0] != -1
      M141 S{param.C[0]}

  if #param.C > 1
    if param.C[1] != -1
      M141 R{param.C[1]}