{ lib, ... }:
let
  homebrewMirror = {
    HOMEBREW_API_DOMAIN = "https://mirrors.tuna.tsinghua.edu.cn/homebrew-bottles/api";
    HOMEBREW_BOTTLE_DOMAIN = "https://mirrors.tuna.tsinghua.edu.cn/homebrew-bottles";
    # Do not mirror brew.git — tuna snapshot lags and breaks new cask DSL (e.g. command_wrapper).
  };
in
{
  environment.systemPath = [ "/opt/homebrew/bin" ];
  environment.variables = homebrewMirror;
  environment.etc."homebrew/brew.env".text =
    lib.concatStringsSep "\n" (
      lib.mapAttrsToList (name: value: "${name}=${value}") homebrewMirror
    ) + "\n";
  homebrew = {
    enable = true;
    onActivation = {
      autoUpdate = false;
      upgrade = false;
      # nix-darwin 25.05 emits deprecated `brew bundle --cleanup`; use
      # `--force-cleanup` directly until the darwin input is bumped.
      cleanup = "none";
      extraFlags = [ "--force-cleanup" ];
    };
    global.brewfile = true;
    masApps = { };
    casks = [
      "betterdisplay"
      "cleanshot"
      "pixelsnap"
      "claude-code@latest"
      "cursor"
      "cursor-cli"
      "jordanbaird-ice"
      "raycast"
      "orbstack"
      "logi-options+"
      "mono-mdk"
      "obsidian"
      "otty"
    ];
    brews = [
      "trippy"
      "cloudflared"
      "mole"
    ];
  };
}
