#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(pwd)"
MODE="auto"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --repo)
      REPO_DIR="$2"
      shift 2
      ;;
    --mode)
      MODE="$2"
      shift 2
      ;;
    *)
      echo "Unknown argument: $1" >&2
      exit 2
      ;;
  esac
done

if [[ ! -d "$REPO_DIR/.git" ]]; then
  echo "error: $REPO_DIR is not a git repository" >&2
  exit 2
fi

MARKER="# git-hooks-security"

ensure_husky_insertion() {
  local file="$1"
  local line="$2"

  mkdir -p "$(dirname "$file")"
  if [[ ! -f "$file" ]]; then
    cat > "$file" <<'SCRIPT'
#!/usr/bin/env bash
set -euo pipefail
SCRIPT
  fi

  local cleaned tmp
  cleaned="$(mktemp)"
  tmp="$(mktemp)"

  # Remove old injected marker/line so we can reinsert in the correct location.
  awk -v marker="$MARKER" -v insert="$line" '
    {
      if ($0 == marker || $0 == insert) {
        next
      }
      print $0
    }
  ' "$file" > "$cleaned"

  # Insert right after first set -e* line; fallback to append.
  awk -v marker="$MARKER" -v insert="$line" '
    BEGIN { inserted = 0 }
    {
      print $0
      if (!inserted && $0 ~ /^set -e/) {
        print ""
        print marker
        print insert
        inserted = 1
      }
    }
    END {
      if (!inserted) {
        print ""
        print marker
        print insert
      }
    }
  ' "$cleaned" > "$tmp"

  rm -f "$cleaned"
  mv "$tmp" "$file"
  chmod +x "$file"
}

install_git_hooks() {
  local hooks_dir="$REPO_DIR/.git/hooks"
  mkdir -p "$hooks_dir"

  cat > "$hooks_dir/pre-commit" <<SCRIPT
#!/usr/bin/env bash
set -euo pipefail
"$SCRIPT_DIR/bin/scan-staged-secrets"
SCRIPT

  cat > "$hooks_dir/pre-push" <<SCRIPT
#!/usr/bin/env bash
set -euo pipefail
"$SCRIPT_DIR/hooks/pre-push"
SCRIPT

  chmod +x "$hooks_dir/pre-commit" "$hooks_dir/pre-push"
  echo "installed git hooks in $hooks_dir"
}

install_husky_hooks() {
  local husky_dir="$REPO_DIR/.husky"
  mkdir -p "$husky_dir"

  ensure_husky_insertion "$husky_dir/pre-commit" "\"$SCRIPT_DIR/bin/scan-staged-secrets\""
  ensure_husky_insertion "$husky_dir/pre-push" "\"$SCRIPT_DIR/hooks/pre-push\""

  echo "patched Husky hooks in $husky_dir"
}

case "$MODE" in
  auto)
    if [[ -d "$REPO_DIR/.husky" ]]; then
      install_husky_hooks
    else
      install_git_hooks
    fi
    ;;
  git)
    install_git_hooks
    ;;
  husky)
    install_husky_hooks
    ;;
  *)
    echo "error: invalid mode '$MODE' (expected auto|git|husky)" >&2
    exit 2
    ;;
esac
