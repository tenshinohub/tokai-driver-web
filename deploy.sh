#!/usr/bin/env bash
set -Eeuo pipefail

readonly repository_url="${REPOSITORY_URL:-git@github.com:tenshinohub/tokai-driver-web.git}"
readonly branch="${DEPLOY_BRANCH:-main}"
readonly script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
repository_root="$(git -C "$script_dir" rev-parse --show-toplevel 2>/dev/null)" || {
  echo "Error: deploy.sh must be run from a cloned Git repository." >&2
  exit 1
}
readonly repository_root
readonly current_branch="$(git -C "$repository_root" branch --show-current)"

if [[ "$current_branch" != "$branch" ]]; then
  echo "Error: expected branch '$branch', but the checkout is on '$current_branch'." >&2
  exit 1
fi

origin_url="$(git -C "$repository_root" remote get-url origin)"
if [[ "$origin_url" != "$repository_url" ]]; then
  echo "Error: origin URL does not match the configured repository." >&2
  exit 1
fi

if [[ -n "$(git -C "$repository_root" status --porcelain --untracked-files=no)" ]]; then
  echo "Error: tracked files have local changes. Commit or revert them before deploying." >&2
  exit 1
fi

web_root_input="${WEB_ROOT:-./public_html}"
mkdir -p "$web_root_input"
web_root="$(cd -- "$web_root_input" && pwd)"
if [[ "$web_root" == "$repository_root" ]]; then
  echo "Error: the web root must not be the repository root." >&2
  exit 1
fi

git -C "$repository_root" pull --ff-only origin "$branch"

mkdir -p "$web_root/profile"
install -m 0644 "$repository_root/index.html" "$web_root/index.html"
install -m 0644 "$repository_root/style.css" "$web_root/style.css"
install -m 0644 "$repository_root/profile/index.html" "$web_root/profile/index.html"

echo "Deployed branch '$branch' to '$web_root'."
