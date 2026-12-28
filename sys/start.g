M564 H1 S1

M572 D0:1 S0.035 ; set pressure advance

M80 ; Turn ON 24V PSU

M400
M98 P"0:/sys/lib/DefineLeadscrewAxes.g"
M17 Z ; hold the leadscrews until homing; never M18 here, the loaded rear screw back-drives

M221 D0 S100 ; reset flow rate to 100%
M221 D1 S100 ; reset flow rate to 100%

M568 P0 S0 R0
M568 P1 S0 R0
M568 P2 S0 R0
M568 P3 S0 R0

M204 T5000                 ; set the accelerations

echo >"0:/sys/user/actions/ResetZBabyStep.g" "; do nothing"