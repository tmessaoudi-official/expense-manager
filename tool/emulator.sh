# Starts an emulator and installs a package on it. Read by the scripts that take: <api level> <package file> <picture>.
# Afterwards $adb talks to it, $name is the package and $data its folder.
source "$(dirname "${BASH_SOURCE[0]}")/env.sh"
level=$1 apk=$2 picture=$3
tools=$ANDROID_HOME/cmdline-tools/latest/bin
adb=$ANDROID_HOME/platform-tools/adb
image="system-images;android-$level;default;x86_64"
# On the build server, the graphics driver of Android 17 stops whatever reads the screen: `screencap`, and Android's own
# compositor ("!hasReadColorBufferDma"). It is a fault of the emulator, on every image, and not of the app. So from 37 on
# there is no picture, the compositor is told not to look (below), and only a crash of the app itself counts.
reads_screen=true
if [ "${level%%.*}" -ge 37 ]; then reads_screen=false; fi
# Said aloud: the two tools below do not agree on the default folder when XDG_CONFIG_HOME is set.
ANDROID_AVD_HOME=$(mktemp -d)
export ANDROID_AVD_HOME

"$tools/sdkmanager" --install emulator "$image" >/dev/null
echo no | "$tools/avdmanager" create avd --force --name "minimum$level" --package "$image" >/dev/null
# Android 17 asks for 4 GB. A machine made from no model of phone is given 96 MB, and its kernel stops for want of more.
needs=()
if [ "${level%%.*}" -ge 37 ]; then needs=(-memory 4096); fi
"$ANDROID_HOME/emulator/emulator" -avd "minimum$level" "${needs[@]}" -no-window -no-audio -no-boot-anim -no-snapshot -show-kernel \
  -gpu swiftshader_indirect >emulator.log 2>&1 &
emulator=$!
# Whatever stops the script, what crashed is said: a step that fails halfway may only show that Android started again.
finish() {
  if [ $? -ne 0 ]; then timeout 20 "$adb" logcat -d -b crash -v brief | grep -vE "BuildId|^F/DEBUG.* r[0-9a-z]+ " | tail -n 60 || true; fi
  kill "$emulator" 2>/dev/null || true # it may have stopped by itself
}
trap finish EXIT

if ! timeout 240 "$adb" wait-for-device; then
  "$adb" devices -l
  tail -n 200 emulator.log
  die "The emulator did not start."
fi
echo "The emulator answers after $SECONDS s"
wait_for_android() {
  # shellcheck disable=SC2016
  timeout 300 "$adb" shell 'while [ "$(getprop sys.boot_completed)" != 1 ]; do sleep 2; done'
}
wait_for_android

# The daemon starts again as root, and can close the connection that asked for it ("unable to connect for root: closed",
# once in some thirty starts). What counts is who answers afterwards, so that is what is waited for.
become_root() {
  for _ in $(seq 10); do
    "$adb" root >/dev/null || true
    "$adb" wait-for-device
    if [ "$("$adb" shell id -u)" = 0 ]; then break; fi
    sleep 1
  done
  [ "$("$adb" shell id -u)" = 0 ] || die "The emulator gives no access to the files of the app."
}
if ! $reads_screen; then
  # The compositor measures how light the screen is behind the bars, and dies of it. Read at its start: Android starts
  # again, once. Measured on a PC: the same use woke its thread 334 times before, and not once after.
  become_root
  "$adb" shell setprop debug.sf.luma_sampling 0
  "$adb" shell 'setprop sys.boot_completed 0; stop; start'
  wait_for_android
fi
echo "Android $("$adb" shell getprop ro.build.version.release) is up after $SECONDS s"
grep -m 1 "emulator version" emulator.log || true # for the day the fault above is gone: 37.3.10 does not show it on a PC

aapt2=$(find "$ANDROID_HOME/build-tools" -name aapt2 | sort -V | tail -n 1)
name=$("$aapt2" dump packagename "$apk")
"$adb" shell df -h /data
# It can hang: 19 minutes on Android 7, where all of the start takes two (run 53075289782).
if ! timeout 300 "$adb" install "$apk"; then
  # What stopped, and why. Each line is asked for whatever became of the one before: the phone may be gone, and the
  # script stops at the first command that fails.
  timeout 20 "$adb" shell uptime || true
  timeout 20 "$adb" shell pidof system_server || true
  timeout 60 "$adb" logcat -d -b all -v brief >logcat.txt || true
  grep -aE "Fatal signal|FATAL EXCEPTION|Watchdog.*(KILL|BLOCK)|lowmemorykiller|Exit zygote|am_crash" logcat.txt | tail -n 60 || true
  tail -n 40 emulator.log || true
  die "The package could not be installed."
fi
# What was written before the app is no fault of its own. A log that something still reads, as right after the start of
# Android 7, refuses to be cleared for a moment ("failed to clear the 'system' log": run 52963461734).
cleared=no
for _ in $(seq 15); do
  if "$adb" logcat -c; then
    cleared=yes
    break
  fi
  sleep 1
done
[ "$cleared" = yes ] || die "The log could not be cleared."
become_root
data=/data/data/$name

picture_to() {
  if $reads_screen; then "$adb" exec-out screencap -p >"$1"; fi
}

# The crashes in the log file $1. Where the emulator itself stops programs, only those of the app: it is named in each
# crash of Java and in each one below it, and everything of Flutter is its own.
crashes_in() {
  if $reads_screen; then
    grep -E "FATAL EXCEPTION|^[EF]/(flutter|libc|DEBUG)|Fatal signal" "$1"
  else
    grep -E "^[EF]/flutter|Process: ${name}[,:]|>>> $name(:[^ ]*)? <<<" "$1"
  fi
}

# A slow server can make Android's own screen late, and its question then covers the app ("System UI isn't responding", once
# in some forty starts: run 52683729420). It is answered with "Wait". The same question about the app is a fault of the app.
wait_for_system_ui() {
  local button
  [[ $1 == *'text="System UI isn'?'t responding"'* ]] || return 0
  button=$(grep -oE '"android:id/aerr_wait"[^>]*bounds="\[[0-9]+,[0-9]+\]\[[0-9]+,[0-9]+\]"' <<<"$1") || return 0
  [[ $button =~ \[([0-9]+),([0-9]+)\]\[([0-9]+),([0-9]+)\] ]]
  echo "Android's own screen was slow, and is waited for"
  "$adb" shell input tap $(((BASH_REMATCH[1] + BASH_REMATCH[3]) / 2)) $(((BASH_REMATCH[2] + BASH_REMATCH[4]) / 2))
}

# Starts the app from nothing and waits until the screen says $1. The words come from the screen reader's view.
start_and_expect() {
  "$adb" shell am force-stop "$name"
  "$adb" shell am start -W -n "$name/io.github.tmessaoudiofficial.expense_manager.MainActivity"
  expect_words "$1"
}

# Waits until the screen says $1.
expect_words() {
  local words=$1 screen
  "$adb" shell rm -f /sdcard/screen.xml # or a view that cannot be read would pass for the one before
  for _ in $(seq 20); do
    "$adb" shell uiautomator dump /sdcard/screen.xml >/dev/null 2>&1 || true # it fails while the screen moves
    screen=$("$adb" shell cat /sdcard/screen.xml 2>/dev/null || true) # none when the view could not be read
    if [[ $screen == *"$words"* ]]; then return 0; fi
    wait_for_system_ui "$screen"
    sleep 3
  done
  picture_to "$picture"
  "$adb" shell cat /sdcard/screen.xml || true # there is none when no view could be read; what follows says so
  "$adb" logcat -d -v brief >logcat.txt
  die "The screen never said: $words"
}
