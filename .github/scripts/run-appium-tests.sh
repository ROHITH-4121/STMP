#!/usr/bin/env bash
set -Eeuo pipefail

cd "$GITHUB_WORKSPACE"
: "${ANDROID_APP_PATH:?The APK build step did not export ANDROID_APP_PATH}"
export ANDROID_DEVICE_NAME="GitHub Android Emulator"
export APPIUM_SERVER_URL="http://127.0.0.1:4723"

if [[ ! -s "$ANDROID_APP_PATH" ]]; then
  echo "Appium APK does not exist or is empty: $ANDROID_APP_PATH" >&2
  exit 1
fi

mkdir -p e2e/appium/reports
appium_pid=""
cleanup() {
  if [[ -n "$appium_pid" ]]; then
    kill "$appium_pid" 2>/dev/null || true
  fi
  adb logcat -d -t 1500 > e2e/appium/reports/android-logcat.log 2>/dev/null || true
}
trap cleanup EXIT

adb devices -l | tee e2e/appium/reports/android-devices.log
adb wait-for-device

booted=false
for ((attempt = 1; attempt <= 120; attempt++)); do
  if [[ "$(adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" == "1" ]]; then
    booted=true
    break
  fi
  sleep 1
done

if [[ "$booted" != true ]]; then
  adb logcat -d -t 1000 > e2e/appium/reports/android-logcat.log || true
  echo "Android emulator did not finish booting" >&2
  exit 1
fi

./e2e/appium/node_modules/.bin/appium --address 127.0.0.1 --port 4723 > e2e/appium/reports/appium-server.log 2>&1 &
appium_pid=$!

ready=false
for ((attempt = 1; attempt <= 90; attempt++)); do
  if curl --fail --silent http://127.0.0.1:4723/status > /dev/null; then
    ready=true
    break
  fi
  sleep 1
done

if [[ "$ready" != true ]]; then
  cat e2e/appium/reports/appium-server.log >&2 || true
  exit 1
fi

if node e2e/appium/report.mjs; then
  :
else
  if [[ -s e2e/appium/reports/appium-run.log ]]; then
    cat e2e/appium/reports/appium-run.log >&2
  fi
  exit 1
fi
