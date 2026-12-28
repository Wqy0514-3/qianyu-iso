R=/root/qianyu-build/rootfs
cat > $R/usr/share/color-schemes/qianyu.colors <<'EOF'
[ColorEffects:Disabled]
Color=238,230,236
ColorAmount=0
ColorEffect=0
ContrastAmount=0.5
ContrastEffect=1
IntensityAmount=0
IntensityEffect=0

[ColorEffects:Inactive]
ChangeSelectionColor=true
Color=244,228,236
ColorAmount=0.05
ColorEffect=2
ContrastAmount=0.1
ContrastEffect=2
Enable=false
IntensityAmount=0
IntensityEffect=0

[Colors:Button]
BackgroundAlternate=255,241,248
BackgroundNormal=255,253,254
DecorationFocus=232,99,150
DecorationHover=246,150,186
ForegroundActive=232,99,150
ForegroundInactive=146,134,160
ForegroundLink=219,74,128
ForegroundNegative=226,78,86
ForegroundNeutral=214,138,52
ForegroundNormal=62,54,74
ForegroundPositive=46,163,118
ForegroundVisited=156,107,224

[Colors:Complementary]
BackgroundAlternate=72,58,86
BackgroundNormal=58,46,70
DecorationFocus=246,150,186
DecorationHover=255,183,213
ForegroundActive=255,183,213
ForegroundInactive=206,192,216
ForegroundLink=255,183,213
ForegroundNegative=255,138,144
ForegroundNeutral=255,209,140
ForegroundNormal=252,244,255
ForegroundPositive=140,232,190
ForegroundVisited=214,183,255

[Colors:Header]
BackgroundAlternate=255,228,240
BackgroundNormal=255,238,246
DecorationFocus=232,99,150
DecorationHover=246,150,186
ForegroundActive=232,99,150
ForegroundInactive=146,134,160
ForegroundLink=219,74,128
ForegroundNegative=226,78,86
ForegroundNeutral=214,138,52
ForegroundNormal=62,54,74
ForegroundPositive=46,163,118
ForegroundVisited=156,107,224

[Colors:Header][Inactive]
BackgroundAlternate=252,236,245
BackgroundNormal=255,244,250
DecorationFocus=232,99,150
DecorationHover=246,150,186
ForegroundActive=240,125,170
ForegroundInactive=160,148,172
ForegroundLink=219,74,128
ForegroundNegative=226,78,86
ForegroundNeutral=214,138,52
ForegroundNormal=92,84,104
ForegroundPositive=46,163,118
ForegroundVisited=156,107,224

[Colors:Selection]
BackgroundAlternate=232,99,150
BackgroundNormal=244,138,178
DecorationFocus=232,99,150
DecorationHover=255,255,255
ForegroundActive=255,255,255
ForegroundInactive=255,236,244
ForegroundLink=255,255,255
ForegroundNegative=255,226,228
ForegroundNeutral=255,244,214
ForegroundNormal=255,255,255
ForegroundPositive=226,255,238
ForegroundVisited=243,232,255

[Colors:Tooltip]
BackgroundAlternate=255,246,250
BackgroundNormal=255,255,255
DecorationFocus=232,99,150
DecorationHover=246,150,186
ForegroundActive=232,99,150
ForegroundInactive=146,134,160
ForegroundLink=219,74,128
ForegroundNegative=226,78,86
ForegroundNeutral=214,138,52
ForegroundNormal=62,54,74
ForegroundPositive=46,163,118
ForegroundVisited=156,107,224

[Colors:View]
BackgroundAlternate=252,244,250
BackgroundNormal=255,255,255
DecorationFocus=232,99,150
DecorationHover=246,150,186
ForegroundActive=232,99,150
ForegroundInactive=146,134,160
ForegroundLink=219,74,128
ForegroundNegative=226,78,86
ForegroundNeutral=214,138,52
ForegroundNormal=62,54,74
ForegroundPositive=46,163,118
ForegroundVisited=156,107,224

[Colors:Window]
BackgroundAlternate=255,238,246
BackgroundNormal=255,247,251
DecorationFocus=232,99,150
DecorationHover=246,150,186
ForegroundActive=232,99,150
ForegroundInactive=146,134,160
ForegroundLink=219,74,128
ForegroundNegative=226,78,86
ForegroundNeutral=214,138,52
ForegroundNormal=62,54,74
ForegroundPositive=46,163,118
ForegroundVisited=156,107,224

[General]
ColorScheme=qianyu
Name=qianyu 可爱简约
shadeSortColumn=true

[KDE]
contrast=4

[WM]
activeBackground=255,230,241
activeBlend=232,99,150
activeForeground=62,54,74
inactiveBackground=252,242,248
inactiveBlend=200,184,210
inactiveForeground=146,134,160
EOF
echo written; head -5 $R/usr/share/color-schemes/qianyu.colors
ls -la $R/usr/share/color-schemes/ | grep -i qianyu