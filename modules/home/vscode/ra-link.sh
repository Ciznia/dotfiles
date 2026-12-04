# rust-analyzer only discovers the Cargo workspace at the folder root and one
# level below, so nested standalone workspaces (demos/*) get no IDE support.
# Lists every workspace of the current git repo in .vscode/settings.json.
#
#   ra-link                 refresh the list (what the direnv hook runs)
#   ra-link --worktrees     also link the worktrees inside this checkout, from now on
#   ra-link --no-worktrees  stop linking them
#
# The choice is kept in the repo's local git config (ra-link.worktrees), so the
# direnv runs keep following it and nothing is committed.
root=$(git rev-parse --show-toplevel 2>/dev/null) || exit 0
cd "$root"

case "${1:-}" in
  --worktrees) git config --local ra-link.worktrees true ;;
  --no-worktrees) git config --local --unset ra-link.worktrees || true ;;
  "") ;;
  *)
    echo "usage: ra-link [--worktrees | --no-worktrees]" >&2
    exit 2
    ;;
esac

# Workspaces of one checkout, as ./paths from $root. Tracked or untracked but
# not ignored, so target/, .direnv/ and worktrees/ (other checkouts) are left
# out the same way git leaves them out.
workspaces_of() {
  local checkout=$1 manifest workspace
  git -C "$checkout" ls-files --cached --others --exclude-standard -- ':(glob)**/Cargo.toml' |
    while read -r manifest; do
      workspace=$(cargo locate-project --workspace --manifest-path "$checkout/$manifest" --message-format plain 2>/dev/null) || continue
      echo "./${workspace#"$root"/}"
    done
}

mapfile -t workspaces < <(
  {
    workspaces_of "$root"
    if [ "$(git config --local --get ra-link.worktrees)" = true ]; then
      # Only the worktrees that live inside this checkout, not the main one.
      git worktree list --porcelain | sed -n 's/^worktree //p' | while read -r checkout; do
        case "$checkout" in "$root"/*) workspaces_of "$checkout" ;; esac
      done
    fi
  } | sort -u
)
# A single workspace is found by rust-analyzer on its own.
[ "${#workspaces[@]}" -gt 1 ] || exit 0

settings=.vscode/settings.json
current='{}'
if [ -f "$settings" ]; then
  if ! current=$(jq . "$settings" 2>/dev/null); then
    echo "ra-link: $settings is not plain JSON (comments?), left as is" >&2
    exit 0
  fi
fi

linked=$(printf '%s\n' "${workspaces[@]}" | jq -R . | jq -s .)
updated=$(jq --argjson linked "$linked" '.["rust-analyzer.linkedProjects"] = $linked' <<<"$current")
[ "$updated" != "$current" ] || exit 0

mkdir -p .vscode
printf '%s\n' "$updated" >"$settings"
echo "ra-link: ${#workspaces[@]} cargo workspaces linked in $settings" >&2
