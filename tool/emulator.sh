# Starts an emulator and installs a package on it. Read by the scripts that take: <api level> <package file> <picture>.
# Afterwards $adb talks to it, $name is the package and $data its folder.
source "$(dirname "${BASH_SOURCE[0]}")/env.sh"
level=$1 apk=$2 picture=$3
tools=$ANDROID_HOME/cmdline-tools/latest/bin
adb=$ANDROID_HOME/platform-tools/adb
image="system-images;android-$level;default;x86_64"
# On the build server, the graphics driver of Android 17 stops whatever reads the screen: `screencap`, and Android's own
# compositor ("!hasReadColorBufferDma"). It is a fault of the emulator, on every image, and not of the app. So there is no
# picture from 37 on, and only a crash of the app itself counts.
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
trap 'kill "$emulator" 2>/dev/null || true' EXIT # it may have stopped by itself, which is reported below

if ! timeout 240 "$adb" wait-for-device; then
  "$adb" devices -l
  tail -n 200 emulator.log
  die "The emulator did not start."
fi
echo "The emulator answers after $SECONDS s"
# shellcheck disable=SC2016
timeout 300 "$adb" shell 'while [ "$(getprop sys.boot_completed)" != 1 ]; do sleep 2; done'
echo "Android $("$adb" shell getprop ro.build.version.release) is up after $SECONDS s"
grep -m 1 "emulator version" emulator.log || true # for the day the fault above is gone: 37.3.10 does not show it on a PC

aapt2=$(find "$ANDROID_HOME/build-tools" -name aapt2 | sort -V | tail -n 1)
name=$("$aapt2" dump packagename "$apk")
"$adb" shell df -h /data
if ! "$adb" install "$apk"; then
  # What stopped, and why. The buffer of crashes keeps it when Android itself has started again. Each line is asked for
  # whatever became of the one before: the phone may be gone, and the script stops at the first command that fails.
  "$adb" shell uptime || true
  "$adb" shell pidof system_server || true
  "$adb" logcat -d -b crash -v brief | tail -n 120 || true
  "$adb" logcat -d -b all -v brief >logcat.txt || true
  grep -aE "Fatal signal|FATAL EXCEPTION|Watchdog.*(KILL|BLOCK)|lowmemorykiller|Exit zygote|am_crash" logcat.txt | tail -n 60 || true
  tail -n 40 emulator.log || true
  die "The package could not be installed."
fi
"$adb" logcat -c
# The daemon starts again as root, and can close the connection that asked for it ("unable to connect for root: closed",
# once in some thirty starts). What counts is who answers afterwards, so that is what is waited for.
for _ in $(seq 10); do
  "$adb" root >/dev/null || true
  "$adb" wait-for-device
  if [ "$("$adb" shell id -u)" = 0 ]; then break; fi
  sleep 1
done
[ "$("$adb" shell id -u)" = 0 ] || die "The emulator gives no access to the files of the app."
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
    grep -E "^[EF]/flutter|Process: $name[,:]|>>> $name(:[^ ]*)? <<<" "$1"
  fi
}

# Starts the app from nothing and waits until the screen says $1. The words come from the screen reader's view.
start_and_expect() {
  local words=$1
  "$adb" shell am force-stop "$name"
  "$adb" shell am start -W -n "$name/io.github.tmessaoudiofficial.expense_manager.MainActivity"
  for _ in $(seq 20); do
    "$adb" shell uiautomator dump /sdcard/screen.xml >/dev/null 2>&1 || true # it fails while the screen moves
    if "$adb" shell cat /sdcard/screen.xml 2>/dev/null | grep -qF "$words"; then return 0; fi
    sleep 3
  done
  picture_to "$picture"
  "$adb" shell cat /sdcard/screen.xml
  "$adb" logcat -d -v brief >logcat.txt
  die "The screen never said: $words"
}
