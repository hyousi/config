# zeked's nix-darwin config

Personal declarative config for macOS (Apple Silicon): [Nix](https://nixos.org/),
[nix-darwin](https://github.com/nix-darwin/nix-darwin),
[home-manager](https://github.com/nix-community/home-manager).

同一 repo 同步到多台设备，配置完全相同；唯一本地差异是 `host.nix`。

## Setup

```bash
curl --proto '=https' --tlsv1.2 -sSf -L https://install.determinate.systems/nix | sh -s -- install
git clone <this-repo> ~/config
```

Then set the string in `host.nix` (its header explains how) and run `just install`.
`just skip-host` keeps this device's value out of `git push`.

## Use

`just` lists recipes; `just switch` applies, `just up` updates inputs first.

`switch`/`build`/`install` run `just check` first. That check is the guardrail:
untracked files, unformatted nix, and an empty `host.nix` fail there instead of
as an opaque flake "No such file" error mid-build.

## Convention

Global CLI tools go in `home.packages`; per-project ones in a project's
`devbox.json`. There is no `devbox global` state.
