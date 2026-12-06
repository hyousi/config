# zeked's nix-darwin config. Run `just` to list recipes.
# host.nix is the single per-device file; everything else is shared.
host := `nix eval --impure --raw --expr 'import ./host.nix'`

# list recipes
default:
    @just --list

# apply config changes to this machine
switch: check
    sudo darwin-rebuild switch --flake .#{{host}}

# github's anonymous API rate limit is easy to hit (HTTP 403); `gh auth token`
# authenticates the lookups without storing the token anywhere.
# update flake inputs, then apply
up:
    nix flake update --option access-tokens "github.com=$(gh auth token)"
    just switch

# build the config without activating it
build: check
    darwin-rebuild build --flake .#{{host}}

# format every git-tracked nix file
fmt:
    nixfmt $(git ls-files '*.nix')

# verify invariants flakes enforce silently at build time
check:
    #!/usr/bin/env bash
    set -euo pipefail
    git ls-files --error-unmatch host.nix >/dev/null \
      || { echo "FAIL host.nix is not git-tracked (flakes only see tracked files)"; exit 1; }
    while IFS= read -r f; do
      git ls-files --error-unmatch "$f" >/dev/null 2>&1 \
        || { echo "FAIL untracked nix file: $f (flakes only see tracked files; git add it)"; exit 1; }
    done < <(find . -path ./.git -prune -o -path ./result -prune -o -name '*.nix' -print | sed 's|^\./||')
    [ -n "$(nix eval --impure --raw --expr 'import ./host.nix')" ] \
      || { echo "FAIL host.nix must evaluate to a non-empty hostname string"; exit 1; }
    nixfmt --check $(git ls-files '*.nix')
    echo "ok: host tracked, all nix files tracked, hostname set, formatted"

# first-time activation on a fresh machine (before darwin-rebuild exists)
# no check dependency: nixfmt is not installed yet at this point
install:
    sudo nix --extra-experimental-features 'nix-command flakes' run nix-darwin -- switch --flake .#{{host}}

# stop pushing this device's host.nix value
skip-host:
    git update-index --skip-worktree host.nix

# free old store paths
gc:
    nix-collect-garbage -d
