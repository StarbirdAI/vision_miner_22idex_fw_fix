; ============================================================================
; DefineLeadscrewAxes.g  —  SINGLE SOURCE OF TRUTH for the Z leadscrew axis and
; its coupled HIDDEN compensation axes V/W/A, which deliberately SHARE Z's three
; physical drivers:
;
;     Z = 1.0 (Right) : 1.1 (Rear) : 1.2 (Left)
;     V = 1.0 (Right)     W = 1.2 (Left)     A = 1.1 (Rear)
;
; V/W/A are moved by compensatex.g / compensatey.g, Motor Direction and XY Auto
; Squaring to drive one leadscrew at a time while Z stays mapped to all three.
; Every user re-datums them with G92 after M584 P7, so their positions need no reset.
;
; WHY THIS RUNS EVERY JOB (not only at boot)
; ------------------------------------------
; It re-asserts the group's currents, fractions, microstepping, steps/mm, speeds and
; limits, healing whatever an aborted calibration macro or the console left behind.
;
; CALLERS:   config.g (boot)   and   start.g (every job, BEFORE homing).
; NOTES:
;   * M350 (not M584) clears the Z homed flag, so initial.g cold-homes every job.
;     M584 on an existing axis changes nothing but the driver list.
;   * Nothing here powers the screws down or up. Callers must not M18/M84 Z first:
;     the rear screw carries most of the bed weight and back-drives.
;   * Never add 'I' to a runtime M906: RRF 3.5.4 writes the idle current as the base
;     current of the shared drivers through idle V/W/A (fixed upstream in 542c637e2).
;   * X / Y / U / E are intentionally NOT touched (not coupled to the leadscrews).
;   * M669 (kinematics) and M671 (leadscrew geometry) persist across the Z re-map,
;     so they are set once in config.g and are not repeated here.
; ============================================================================

var zSteps = move.axes[2].stepsPerMm                            ; preserve the calibrated Z steps/mm across the re-map

; --- Z leadscrew axis ---
M584 Z1.0:1.1:1.2                                               ; Right, Rear, Left
M906 Z850                                                       ; single source for the leadscrew current; V/W/A copy it below
M350 Z16 I1                                                     ; re-assert microstepping after the (re)map
M92  Z{var.zSteps}                                             ; re-assert calibrated steps/mm
M566 Z200                                                       ; re-assert jerk after the (re)map
M203 Z1200                                                      ; re-assert max speed after the (re)map
M201 Z500                                                       ; re-assert acceleration after the (re)map
M208 Z-1 S1                                                      ; minima (must persist across the per-job M584 re-map)
M208 Z450 S0                                                    ; maxima (must persist across the per-job M584 re-map)

; --- Hidden compensation axes sharing Z's drivers ---
M584 V1.0 W1.2 A1.1 P7                                          ; create hidden axes; P4 keeps only X/Y/Z/U visible
M906 V{move.axes[2].current} W{move.axes[2].current} A{move.axes[2].current}   ; aliases share Z's drivers: copy Z's current
M913 Z100 V100 W100 A100                                       ; clear leftover reductions; must follow the V/W/A M906 (new axes start at 0 mA)
M350 V16 W16 A16 I1                                            ; match Z microstepping
M92  V{var.zSteps} W{var.zSteps} A{var.zSteps}                 ; match Z steps/mm
M566 V200 W200 A200                                           ; match Z jerk
M203 V1200 W1200 A1200                                         ; match Z max speed
M201 V500 W500 A500                                           ; match Z acceleration
M208 V-100 W-100 A-100 S1                                      ; minima (wide range so compensation moves never clip)
M208 V100  W100  A100  S0                                      ; maxima
G92  V0 W0 A0                                                   ; mark hidden axes as homed at zero
M584 P4
