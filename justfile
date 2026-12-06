# zeked's nix-darwin config. Run `just` to list recipes.
# host.nix is the single per-device file; everything else is shared.
host := `nix eval --impure --raw --expr 'import ./host.nix'`

# list recipes
default:
    @just --list

# apply config changes to this machine
switch:
    sudo darwin-rebuild switch --flake .#{{host}}

# update flake inputs, then apply
up:
    nix flake update
    just switch

# build the config without activating it
build:
    darwin-rebuild build --flake .#{{host}}

# format every git-tracked nix file
fmt:
    nixfmt $(git ls-files '*.nix')

# first-time activation on a fresh machine (before darwin-rebuild exists)
install:
    sudo nix --extra-experimental-features 'nix-command flakes' run nix-darwin -- switch --flake .#{{host}}

# stop pushing this device's host.nix value
skip-host:
    git update-index --skip-worktree host.nix

# free old store paths
gc:
    nix-collect-garbage -d
