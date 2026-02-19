# git-hooks-security

Reusable git hook toolkit for preventing secret leaks across multiple repositories.

## What it provides

- `bin/scan-staged-secrets`: scans **staged content** only using gitleaks.
- `hooks/pre-commit`: blocks commit if secrets are detected.
- `hooks/pre-push`: optional repository scan before push.
- `install.sh`: installs hooks into either `.git/hooks` or Husky scripts.
- `config/gitleaks.toml`: baseline gitleaks config.

## Requirements

- `git`
- `bash`
- `gitleaks` (v8+)

Install gitleaks (macOS):

```bash
brew install gitleaks
```

## Quick start

1. Clone this repo somewhere on your machine.
2. Run installer inside a target repository.

```bash
/absolute/path/to/git-hooks-security/install.sh --repo /path/to/target-repo --mode auto
```

Modes:

- `auto` (default): if `.husky` exists, patch Husky; otherwise install `.git/hooks`.
- `husky`: patch `.husky/pre-commit` and `.husky/pre-push`.
- `git`: install `.git/hooks/pre-commit` and `.git/hooks/pre-push`.

## CI parity

Add this to CI to mirror local checks:

```bash
gitleaks detect --source . --config /path/to/git-hooks-security/config/gitleaks.toml
```

## Upgrading

Pin this repo to a release tag in your bootstrap tooling. Upgrade intentionally by bumping the tag and rerunning `install.sh`.

## Notes

- Pre-commit checks staged files only, so it stays fast and avoids scanning unrelated files.
- Pre-push hook can be disabled per repo if it is too expensive.
