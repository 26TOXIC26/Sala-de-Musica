#!/bin/sh

set -u

: "${ADB:?ADB is not set}" "${FLUTTER:?FLUTTER is not set}" "${AVD:?AVD is not set}"
: "${PHONE:?PHONE is not set}"
PHONE_TRIES=${PHONE_TRIES:-3}
PHONE_COLD=${PHONE_COLD:-}
MAKE=${MAKE:-make}

phone_known() {
  "$ADB" -s "$PHONE" get-state >/dev/null 2>&1
}

phone_on() {
  [ "$("$ADB" -s "$PHONE" get-state 2>/dev/null)" = device ]
}

android_phones() {
  ( cd mobile && "$FLUTTER" emulators 2>/dev/null ) |
    awk -F'•' 'NF >= 4 {
      platform = $NF; gsub(/[[:space:]]/, "", platform)
      id = $1; gsub(/^[[:space:]]+|[[:space:]]+$/, "", id)
      if (platform == "android" && id != "") print id
    }'
}

pick_phone() {
  phones=$(android_phones)
  if printf '%s\n' "$phones" | grep -qx "$AVD"; then
    return 0
  fi
  first=$(printf '%s\n' "$phones" | sed -n '1p')
  if [ -n "$first" ]; then
    echo "There is no phone $AVD on this computer: starting $first instead (choose one with  make up AVD=<name>)."
    AVD=$first
    return 0
  fi
  echo "No virtual Android phone was found on this computer."
  echo "  Make one in Android Studio (Device Manager), or:  cd mobile && flutter emulators --create --name $AVD"
  echo "  The app also runs in a browser, with no phone:  make web"
  return 1
}

emulator_alive() {
  pgrep -f "[q]emu-system.* -avd $AVD" >/dev/null 2>&1
}

start_phone() {
  if phone_on || { phone_known && emulator_alive; }; then
    echo "The phone is already running (its window may be behind other windows)."
    return 0
  fi

  waited=0
  while emulator_alive && [ "$waited" -lt 60 ]; do
    [ "$waited" -eq 0 ] && echo "The old phone is still closing ..."
    waited=$((waited + 1))
    sleep 1
  done
  if emulator_alive; then
    echo "The old phone does not close. Close its window, or run:  make mobile-down"
    return 1
  fi

  pick_phone || return 1
  if [ -n "$1" ]; then
    echo "Starting the phone $AVD from zero (no saved state) ..."
  else
    echo "Starting the phone $AVD ..."
  fi
  ( cd mobile && "$FLUTTER" emulators --launch "$AVD" ${1:+--cold} ) || return 1

  seen=no
  checks=0
  while [ "$checks" -lt 90 ]; do
    state=$("$ADB" -s "$PHONE" get-state 2>/dev/null)
    if [ -n "$state" ]; then
      seen=yes
    elif [ "$seen" = yes ]; then
      echo "The phone crashed while it was starting."
      return 3
    fi
    if [ "$state" = device ] &&
      [ "$("$ADB" -s "$PHONE" shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = 1 ]; then
      echo "The phone is ready."
      return 0
    fi
    checks=$((checks + 1))
    sleep 2
  done
  echo "The phone is still starting: wait for its home screen."
  return 0
}

run_app() {
  try=1
  cold=$PHONE_COLD
  while :; do
    start_phone "$cold"
    code=$?
    if [ "$code" -eq 0 ]; then
      "$MAKE" --no-print-directory mobile-run DEVICE="$PHONE"
      code=$?
      [ "$code" -eq 0 ] && return 0
      phone_on && return "$code"
      echo "The phone is gone: it crashed."
    elif [ "$code" -ne 3 ]; then
      return "$code"
    fi

    if [ "$try" -ge "$PHONE_TRIES" ]; then
      echo "The phone crashed $try times. This is a bug of the Android emulator, not of the app."
      echo "Close other big programs (a browser with many tabs, for example) to free memory,"
      echo "and run the command again."
      return 1
    fi
    try=$((try + 1))
    cold=1
    echo "Trying again ($try of $PHONE_TRIES). This time the phone starts from zero."
  done
}

case "${1:-}" in
  start)
    start_phone "$PHONE_COLD"
    code=$?
    [ "$code" -eq 3 ] && echo "Run the command again. To start from zero:  make mobile-emulator PHONE_COLD=1"
    exit "$code"
    ;;
  run)
    run_app
    exit $?
    ;;
  *)
    echo "Usage: sh mobile/tool/phone.sh start|run" >&2
    exit 2
    ;;
esac
