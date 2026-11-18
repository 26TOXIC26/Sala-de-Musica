#!/bin/sh
# Starts the virtual Android phone (the emulator), and runs the app in it. It tries again
# when the phone crashes.
#
# Why: the Android emulator dies by itself now and then, in its own graphics code (signal 11
# in libgfxstream_backend, see plan.md, section 2.5). It is a bug of the emulator, not of
# this project, and it is worse when the computer has little free memory. A `make up` that
# stops there is not a good answer, so we start the phone again (this time from zero, with no
# saved state) and run the app again.
#
# The Makefile calls this file and gives its settings in the environment:
#   ADB FLUTTER AVD PHONE   what to talk to (see the top of the phone rules of the Makefile)
#   PHONE_TRIES             how many tries in all (3)
#   PHONE_COLD              1 = start the phone from zero, from the first try
#   MAKE                    the make program, to run `mobile-run`
#
# Usage (from the folder of the Makefile):
#   sh mobile/tool/phone.sh start   start the phone, and wait until Android is ready
#   sh mobile/tool/phone.sh run     start the phone if it is off, and run the app in it
#
# It ends with 0 when all is good. Inside, the number 3 means: "the phone crashed while it
# was starting".

set -u

: "${ADB:?ADB is not set}" "${FLUTTER:?FLUTTER is not set}" "${AVD:?AVD is not set}"
: "${PHONE:?PHONE is not set}"
PHONE_TRIES=${PHONE_TRIES:-3}
PHONE_COLD=${PHONE_COLD:-}
MAKE=${MAKE:-make}

# adb knows the phone (it may still be starting).
phone_known() {
  "$ADB" -s "$PHONE" get-state >/dev/null 2>&1
}

# The phone is on and answers. (Right after a crash adb can say "offline" for a moment.)
phone_on() {
  [ "$("$ADB" -s "$PHONE" get-state 2>/dev/null)" = device ]
}

# The virtual Android phones that Flutter knows on this computer, one id per line.
android_phones() {
  ( cd mobile && "$FLUTTER" emulators 2>/dev/null ) |
    awk -F'•' 'NF >= 4 {
      platform = $NF; gsub(/[[:space:]]/, "", platform)
      id = $1; gsub(/^[[:space:]]+|[[:space:]]+$/, "", id)
      if (platform == "android" && id != "") print id
    }'
}

# Chooses the phone to start: $AVD when this computer has it, or else the first virtual Android
# phone that Flutter knows (the phone of another computer has another name: `make up` must not stop
# there). With no phone at all it says how to make one, and gives 1.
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

# The emulator program of this phone is still alive. A phone that crashed stays alive for
# some seconds more: the system writes a dump of about 1 GB.
emulator_alive() {
  pgrep -f "[q]emu-system.* -avd $AVD" >/dev/null 2>&1
}

# Starts the phone and waits for it. The first argument is `1` to start it from zero.
# Gives 0 (the phone is there), 3 (it crashed while it was starting) or 1 (it did not start).
start_phone() {
  # "offline" is normal while the phone starts, but then its program is alive. An "offline"
  # phone without its program is only a leftover of a crash: adb forgets it after a moment.
  if phone_on || { phone_known && emulator_alive; }; then
    echo "The phone is already running (its window may be behind other windows)."
    return 0
  fi

  # Android cannot open the same phone twice, so we wait for the old one to be gone.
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

  # Up to 3 minutes. The phone starts as "offline", then adb says "device", then Android
  # says it finished to start. A phone that was there and is gone again has crashed.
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

# Starts the phone and runs the app in it. When the app does not run and the phone is gone,
# it starts again (from zero), up to PHONE_TRIES tries in all.
run_app() {
  try=1
  cold=$PHONE_COLD
  while :; do
    start_phone "$cold"
    code=$?
    if [ "$code" -eq 0 ]; then
      "$MAKE" --no-print-directory mobile-run DEVICE="$PHONE"
      code=$?
      # 0: the user pressed q. (A phone that closes after the app started is a 0 too:
      # Flutter says "Lost connection to device" and ends, so a phone that was closed on
      # purpose does not come back.)
      [ "$code" -eq 0 ] && return 0
      # The phone is still on, so it did not crash: a mistake in the code, for example.
      # The messages above say what it is, and trying again would say it again.
      phone_on && return "$code"
      echo "The phone is gone: it crashed."
    elif [ "$code" -ne 3 ]; then
      return "$code"
    fi

    if [ "$try" -ge "$PHONE_TRIES" ]; then
      echo "The phone crashed $try times. This is a bug of the Android emulator, not of the app"
      echo "(plan.md, section 2.5). Close other big programs (a browser with many tabs, for"
      echo "example) to free memory, and run the command again."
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
