; This macro synchronizes Slicer version 
; and stores it in /sys/slicer/version.txt
; It is called in Slicer in Printers -> Custom G-Code section.
;
; Parameters:
; - V"{string}" - version in SemVer format e.g. 4.3.6
; - D"{string}" - release date
; - X{integer} - Major part from SemVer string, e.g. 4
; - Y{integer} - Minor part from SemVer string, e.g. 3
; - Z{integer} - Patch part from SemVer string, e.g. 6
;
; Call Example:
; M98 P"0:/sys/slicer/SlicerSyncVersion.g" V"4.3.6" D"2026" X4 Y3 Z6

var displayVersion = exists(param.V) ? param.V : "unknown"
var releaseDate = exists(param.D) ? param.D : "unknown"

var major = exists(param.X) ? param.X : 0
var minor = exists(param.Y) ? param.Y : 0
var patch = exists(param.Z) ? param.Z : 0


; Format for storing in version.txt is following:
; "string","string",int,int,int
; Example:
; "1.2.3","2026",1,2,3

echo >"0:/sys/slicer/version.txt" """" ^ var.displayVersion ^ """,""" ^ var.releaseDate ^ """," ^ var.major ^ "," ^ var.minor ^ "," ^ var.patch