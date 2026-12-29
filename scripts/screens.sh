#!/bin/bash
# Runs the app in the Connect IQ simulator and saves a screenshot of each screen to bin/screens/.
# Two builds per device: the demo build (sample data, no network) for Today, Orders and Order detail, and the
# normal build with no token for the Not connected state. Fails when the app crashes in the simulator.
# Runs inside the CI image as root: it installs the screenshot tools (xdotool, ImageMagick) with apt first.
#
#   docker run --rm --entrypoint /bin/bash -v "$PWD:/app" -w /app ghcr.io/matco/connectiq-tester:v2.11.0 scripts/screens.sh
set -uo pipefail

DEVICES=${SCREEN_DEVICES:-"fenix7 venu3 venusq2 fr255s"}
TYPECHECK=${TYPECHECK:-2}
OUT=bin/screens
mkdir -p "$OUT" bin/logs

echo "::group::Install screenshot tools"
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq > /dev/null 2>&1
apt-get install -y -qq --no-install-recommends xdotool imagemagick > /dev/null 2>&1 || { echo "::error::could not install xdotool and imagemagick"; exit 1; }
echo "::endgroup::"

openssl genrsa -out /tmp/developer_key.pem 4096 2>/dev/null
openssl pkcs8 -topk8 -inform PEM -outform DER -in /tmp/developer_key.pem -out /tmp/developer_key.der -nocrypt

export DISPLAY=:1
Xvfb "$DISPLAY" -screen 0 1280x1024x24 > /dev/null 2>&1 &
trap 'kill $(jobs -p) 2>/dev/null' EXIT
sleep 2

crashed=0

shot() {
  local file=$1
  local window
  window=$(xdotool search --name "CIQ Simulator" 2>/dev/null | head -1)
  if [[ -n "$window" ]]; then
    import -window "$window" "$file" 2>/dev/null || import -window root "$file"
  else
    import -window root "$file"
  fi
}

# The simulator draws the device image, unscaled, under a menu bar of this height.
MENU_BAR=${MENU_BAR:-26}

# press <device> <name>...: clicks the first of the named points the device has (a hardware button by its
# behavior or id, or "screen" for a tap in the middle of the display). See scripts/sim_points.py.
press() {
  local device=$1
  shift
  local window point x y
  window=$(xdotool search --name "CIQ Simulator" 2>/dev/null | head -1)
  for name in "$@"; do
    point=$(python3 scripts/sim_points.py "$device" | awk -v n="$name" '$1 == n { print $2, $3; exit }')
    if [[ -n "$point" ]]; then
      read -r x y <<< "$point"
      xdotool mousemove --window "$window" "$x" "$((y + MENU_BAR))" click 1
      sleep 3
      return 0
    fi
  done
  echo "no point named $* on $device"
  return 1
}

# run <device> <variant> <jungle> <steps...>: starts the simulator with that build, takes a screenshot at the start
# (the glance) and one after each step. A step is a list of point names separated by commas: the first the device
# has is clicked.
run() {
  local device=$1 variant=$2 jungle=$3
  shift 3
  local prg="bin/screens-$variant-$device.prg" log="bin/logs/screens-$variant-$device.txt"
  monkeyc -f "$jungle" -d "$device" -o "$prg" -y /tmp/developer_key.der -l "$TYPECHECK" > "bin/logs/screens-build-$variant-$device.log" 2>&1 \
    || { cat "bin/logs/screens-build-$variant-$device.log"; echo "::error::$variant build failed for $device"; exit 1; }
  simulator > /dev/null 2>&1 &
  local simulator_pid=$!
  sleep 8
  timeout 120 monkeydo "$prg" "$device" > "$log" 2>&1 &
  local run_pid=$!
  sleep 12
  local step=1
  shot "$OUT/$device-$variant-$step.png"
  for names in "$@"; do
    # shellcheck disable=SC2086
    press "$device" ${names//,/ }
    step=$((step + 1))
    shot "$OUT/$device-$variant-$step.png"
  done
  kill "$run_pid" "$simulator_pid" 2>/dev/null
  wait "$run_pid" "$simulator_pid" 2>/dev/null
  sleep 2
  echo "::group::Simulator output: $variant on $device"
  cat "$log"
  echo "::endgroup::"
  if grep -qiE 'Unhandled Exception|Error: |Out Of Memory|Stack Overflow|Symbol Not Found|Illegal' "$log"; then
    echo "::error::the $variant build crashed on $device"
    crashed=1
  fi
  rm -f "$prg" "$prg.debug.xml"
}

SELECT=onSelect,enter,screen
BACK=onBack,esc,back
DOWN=onNextPage,nextPage,down

for device in $DEVICES; do
  echo "::group::Click points on $device"; python3 scripts/sim_points.py "$device"; echo "::endgroup::"
  # The glance, then Select (Today), Select (Orders), Select (Order detail), Down, Back, Back.
  run "$device" demo monkey.demo.jungle "$SELECT" "$SELECT" "$SELECT" "$DOWN" "$BACK" "$BACK"
  # No token: the glance, then Select (Not connected).
  run "$device" live monkey.jungle "$SELECT"
done

chmod -R a+rwX bin
ls -la "$OUT"
exit $crashed
