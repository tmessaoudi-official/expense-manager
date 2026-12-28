#!/usr/bin/env bash
# Installs Flutter when a claude.ai cloud environment is made. The kit claude-code-setup runs it, before Claude starts,
# with little time (cloud/setup.sh there); its words go to /tmp/ccs-setup.log. Anywhere else it does nothing.
set -uo pipefail
[[ "${CLAUDE_CODE_REMOTE:-}" == true && "$(realpath -m -- "${HOME:-}" 2>/dev/null)" == /root ]] || exit 0
cd "$(dirname "${BASH_SOURCE[0]}")/.." || exit 1

if tool/setup; then
  echo "expense-manager: Flutter is ready after $SECONDS s"
else
  # The kit then tells it at the start of the session, and goes on.
  echo "expense-manager: tool/setup failed after $SECONDS s. Run it again in the session."
  exit 1
fi
