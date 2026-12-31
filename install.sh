#!/usr/bin/env bash
# Install kindctl. Run from a clone (./install.sh) or straight from GitHub:
#   curl -fsSL https://raw.githubusercontent.com/saichler/kindctl/main/install.sh | bash
# Set BINDIR to install somewhere other than ~/.local/bin.
set -euo pipefail

URL="https://raw.githubusercontent.com/saichler/kindctl/main/kindctl"

# Everything runs from main, so a download cut short does nothing.
main() {
  local bindir source tmp tool missing=""
  bindir="${BINDIR:-${HOME}/.local/bin}"
  source="${BASH_SOURCE[0]:-}"

  [ "$(uname -s)" = "Linux" ] || { echo "kindctl runs on Linux only."; exit 1; }

  tmp="$(mktemp)"
  trap "rm -f '${tmp}'" EXIT
  # Use the kindctl next to this script, if it was run from a clone.
  if [ -n "${source}" ] && [ -f "$(dirname "${source}")/kindctl" ]; then
    cp "$(dirname "${source}")/kindctl" "${tmp}"
  else
    command -v curl >/dev/null || { echo "curl not found in PATH"; exit 1; }
    curl -fsSL -o "${tmp}" "${URL}"
  fi
  bash -n "${tmp}"

  mkdir -p "${bindir}"
  install -m 755 "${tmp}" "${bindir}/kindctl"
  echo "Installed ${bindir}/kindctl"

  case ":${PATH}:" in
    *":${bindir}:"*) ;;
    *) echo "${bindir} is not in your PATH. Add it to run 'kindctl' by name." ;;
  esac

  for tool in kind kubectl docker git curl sha256sum tar; do
    command -v "${tool}" >/dev/null || missing="${missing} ${tool}"
  done
  [ -z "${missing}" ] || echo "Install these before using kindctl:${missing}"
}

main "$@"
