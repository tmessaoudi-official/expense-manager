# Sourced by the other commands: where the pinned Flutter lives, and nothing else.
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
cd "$root"

flutter_version=$(sed -n 's/^  flutter: //p' pubspec.yaml)
# The commit the release tag points to. A tag can be moved, a commit cannot.
flutter_commit=493b58a7f990b9f69491a0116208c713946ece77
flutter_home=${EXPENSE_MANAGER_FLUTTER:-${XDG_CACHE_HOME:-$HOME/.cache}/expense-manager/flutter-$flutter_version}
export PATH="$flutter_home/bin:$PATH"

die() {
  echo "$1" >&2
  exit 1
}
