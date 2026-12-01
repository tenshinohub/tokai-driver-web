#!/usr/bin/env bash
set -Eeuo pipefail

readonly repository_url="${REPOSITORY_URL:-git@github.com:tenshinohub/tokai-driver-web.git}"
readonly branch="${DEPLOY_BRANCH:-main}"
readonly script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

normalize_repository_url() {
  local url="$1"

  case "$url" in
    git@github.com:*)
      url="https://github.com/${url#git@github.com:}"
      ;;
    ssh://git@github.com/*)
      url="https://github.com/${url#ssh://git@github.com/}"
      ;;
  esac

  case "$url" in
    http://github.com/*)
      url="https://github.com/${url#http://github.com/}"
      ;;
  esac
  case "$url" in
    *.git)
      url="${url%.git}"
      ;;
  esac

  printf '%s\n' "$url"
}

repository_root="$(cd "$script_dir" && git rev-parse --show-toplevel 2>/dev/null)" || {
  echo "Error: deploy.sh must be run from a cloned Git repository." >&2
  exit 1
}
readonly repository_root
readonly current_branch="$(cd "$repository_root" && git rev-parse --abbrev-ref HEAD)"

if [[ "$current_branch" != "$branch" ]]; then
  echo "Error: expected branch '$branch', but the checkout is on '$current_branch'." >&2
  exit 1
fi

origin_url="$(cd "$repository_root" && git config --get remote.origin.url)" || {
  echo "Error: the checkout does not have an 'origin' remote." >&2
  exit 1
}
if [[ "$(normalize_repository_url "$origin_url")" != "$(normalize_repository_url "$repository_url")" ]]; then
  echo "Error: origin is not the configured GitHub repository. Set REPOSITORY_URL to its URL if needed." >&2
  exit 1
fi

if [[ -n "$(cd "$repository_root" && git status --porcelain --untracked-files=no)" ]]; then
  echo "Error: tracked files have local changes. Commit or revert them before deploying." >&2
  exit 1
fi

if [[ ! -s "$repository_root/map-config.js" ]]; then
  echo "Error: map-config.js is missing. Copy map-config.example.js to map-config.js and set your MapTiler API key." >&2
  exit 1
fi
if grep -q 'YOUR_MAPTILER_API_KEY' "$repository_root/map-config.js"; then
  echo "Error: replace the placeholder in map-config.js with your MapTiler API key." >&2
  exit 1
fi

web_root_input="${WEB_ROOT:-./public_html}"
mkdir -p "$web_root_input"
web_root="$(cd -- "$web_root_input" && pwd)"
if [[ "$web_root" == "$repository_root" ]]; then
  echo "Error: the web root must not be the repository root." >&2
  exit 1
fi

(cd "$repository_root" && git pull --ff-only origin "$branch")

mkdir -p "$web_root/profile"
install -m 0644 "$repository_root/index.html" "$web_root/index.html"
install -m 0644 "$repository_root/style.css" "$web_root/style.css"
install -m 0644 "$repository_root/map-background.js" "$web_root/map-background.js"
install -m 0644 "$repository_root/map-config.js" "$web_root/map-config.js"
install -m 0644 "$repository_root/profile/index.html" "$web_root/profile/index.html"

echo "Deployed branch '$branch' to '$web_root'."
