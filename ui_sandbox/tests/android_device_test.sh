#!/usr/bin/env bash
# Installs the exported HUDTEST APK on the running emulator and drives it with real touches.
set -uo pipefail
APK="$1"
PKG=com.zguenkz.emberwildriftbound.hudtest
OUT=device-results
mkdir -p "$OUT"
failures=0

log() { adb logcat -d -s godot:V AndroidRuntime:E DEBUG:E > "$OUT/logcat.txt"; }
count() { log; grep -cF -- "$1" "$OUT/logcat.txt"; }
pass() { echo "PASS: $1"; }
fail() { echo "FAIL: $1"; failures=$((failures + 1)); }
shot() { adb exec-out screencap -p > "$OUT/$1.png"; }
rect() { grep -F "HUDRECT $1 " "$OUT/logcat.txt" | tail -1 | awk '{print $(NF-1), $NF}'; }
# expect <label> <log text> <adb shell input ...>
expect() {
  local label="$1" text="$2" before after
  shift 2
  before=$(count "$text")
  adb shell input "$@"
  for _ in $(seq 1 20); do
    sleep 1
    after=$(count "$text")
    if [ "$after" -gt "$before" ]; then pass "$label"; return; fi
  done
  fail "$label (no '$text' in logcat)"
}
tap() { expect "$1" "$2" tap $(rect "$3"); }
scenario() {
  tap "open pause for scenario $1" "HUDEV paused true" pause
  sleep 1
  tap "load scenario $1" "HUDEV scenario $1" "pause_$1"
  sleep 2
}

# Redmi Pad SE 8.7: 800x1340 natural panel, about 179 dpi.
adb shell wm size 800x1340
adb shell wm density 180
adb shell settings put secure immersive_mode_confirmations confirmed
adb install -r "$APK" && pass "APK installs" || { fail "APK installs"; exit 1; }
adb logcat -G 16M
adb logcat -c
adb shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1 >/dev/null
for _ in $(seq 1 90); do
  sleep 2
  [ "$(count 'HUDTEST READY')" -gt 0 ] && break
done
[ "$(count 'HUDTEST READY')" -gt 0 ] && pass "HUD reports ready on Android" || fail "HUD reports ready on Android"
sleep 8
shot 1_launch
grep -E "HUDTEST (BOOT|READY)|OpenGL" "$OUT/logcat.txt"
python3 - "$OUT/1_launch.png" <<'PY' && pass "screen is not a blank gray frame" || fail "screen is not a blank gray frame"
import sys
from PIL import Image
im = Image.open(sys.argv[1]).convert("RGB").resize((320, 200))
colors = len(set(im.getdata()))
print("launch screenshot distinct colors:", colors, "size:", Image.open(sys.argv[1]).size)
sys.exit(0 if colors > 200 else 1)
PY

expect "joystick swipe moves" "HUDEV move" swipe $(rect joystick) $(rect joystick | awk '{print $1, $2-70}') 700
tap "FIRE button" "HUDEV action fire" fire
tap "CAST button" "HUDEV action cast" cast
tap "DODGE button" "HUDEV action dodge" dodge
tap "MELEE button" "HUDEV action melee" melee
scenario 2
tap "INTERACT replaces FIRE" "HUDEV action interact" fire
shot 2_interact
scenario 6
expect "long press GUN swaps the firearm" "HUDEV swap CHINA BROOM" swipe $(rect gun_button) $(rect gun_button) 2000
shot 3_swapped
scenario 7
expect "long press VIGOR swaps the Vigor" "HUDEV swap MURDER OF CROWS" swipe $(rect vigor_button) $(rect vigor_button) 2000
scenario 8
tap "short press GUN cycles" "HUDEV select MACHINE GUN" gun_button
expect "Android back button pauses" "HUDEV paused true" keyevent 4
sleep 1
shot 4_paused
tap "RESUME button" "HUDEV paused false" pause_resume
adb shell input keyevent 3
sleep 3
adb shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1 >/dev/null
sleep 6
tap "HUD still responds after backgrounding" "HUDEV action melee" melee
shot 5_after_resume

log
if grep -E "SCRIPT ERROR|Parse Error|HUDTEST DIAGNOSTIC|FATAL EXCEPTION|Fatal signal" "$OUT/logcat.txt"; then
  fail "logcat has no script errors or crashes"
else
  pass "logcat has no script errors or crashes"
fi
echo "--- logcat errors and warnings ---"
grep -A4 -E "ERROR|WARNING" "$OUT/logcat.txt" | head -40
echo "ANDROID RESULT: $failures failure(s)"

# Small copies of the screenshots in the job log, for review without downloading artifacts.
python3 - "$OUT" <<'PY'
import base64, io, pathlib, sys
from PIL import Image
for path in sorted(pathlib.Path(sys.argv[1]).glob("*.png")):
    buffer = io.BytesIO()
    im = Image.open(path).convert("RGB")
    im.thumbnail((670, 670))
    im.save(buffer, "JPEG", quality=55)
    text = base64.b64encode(buffer.getvalue()).decode()
    for i in range(0, len(text), 2000):
        print("IMG %s %s" % (path.stem, text[i:i + 2000]))
PY
[ "$failures" -eq 0 ]
