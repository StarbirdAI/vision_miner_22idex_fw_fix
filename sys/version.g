; This macro synchronizes this firmware version to /sys/version.txt
; In case of versions mismatch there is an ability to take actions and run migration scripts

var expectedVersion = {"4.1.8", "2026", 4, 1, 8}
var expectedVersionCsv = """" ^ var.expectedVersion[0] ^ """,""" ^ var.expectedVersion[1] ^ """," ^ var.expectedVersion[2] ^ "," ^ var.expectedVersion[3] ^ "," ^ var.expectedVersion[4]
var macrosVersionPath = "0:/sys/version.txt"

if fileexists(var.macrosVersionPath)
  var macrosVersion = fileread(var.macrosVersionPath, 0, 5, ',')
  if (#var.macrosVersion) == (#var.expectedVersion)
    if var.macrosVersion[0] != var.expectedVersion[0]
      ; echo "Versions mismatch! Expected: " ^ var.expectedVersion[0] ^ ", Given: " ^ var.macrosVersion[0] ; this is for debugging
      ; Versions mismatch!
      ; Update version.txt
      M471 S{var.macrosVersionPath} T{var.macrosVersionPath ^ ".bak"} D1
      echo >{var.macrosVersionPath} {var.expectedVersionCsv}
  else
    ; version.txt may be corrupted, so we creating new one
    ; Create version.txt
    echo >{var.macrosVersionPath} {var.expectedVersionCsv}

else
  ; echo "version.txt is missing, expected value " ^ var.expectedVersion[0] ; this is for debugging
  ; Create version.txt
  echo >{var.macrosVersionPath} {var.expectedVersionCsv}


; Check and run migration to 4.1.0 if required
;
; This migration will move user files from old 0:/user/ directory to new:
; 0:/sys/user/actions and 0:/sys/user/variables
; It should be deprecated and removed after a complete migration to the new folders structure
if !fileexists("0:/sys/user/actions") || !fileexists("0:/sys/user/variables")
  M98 P"0:/macros/System/Settings/Firmware/Upgrade to 4.1.0" A1