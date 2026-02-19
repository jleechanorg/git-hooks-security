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

append_if_missing() {
  local file="$1"
  local line="$2"

  mkdir -p "$(dirname "$file")"
  if [[ ! -f "$file" ]]; then
    cat > "$file" <<'SCRIPT'
#!/usr/bin/env bash
set -euo pipefail
SCRIPT
  fi

  if ! grep -Fq "$MARKER" "$file"; then
    {
      echo ""
      echo "$MARKER"
      echo "$line"
    } >> "$file"
  fi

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

  append_if_missing "$husky_dir/pre-commit" "\"$SCRIPT_DIR/bin/scan-staged-secrets\""
  append_if_missing "$husky_dir/pre-push" "\"$SCRIPT_DIR/hooks/pre-push\""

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
