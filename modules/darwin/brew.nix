{ lib, ... }:
let
  homebrewMirror = {
    HOMEBREW_API_DOMAIN = "https://mirrors.tuna.tsinghua.edu.cn/homebrew-bottles/api";
    # Bottles are fetched through Homebrew's per-bottle OCI manifest on ghcr.io;
    # HOMEBREW_BOTTLE_DOMAIN's flat-file layout cannot serve that (tuna 404s the
    # manifest, which Homebrew reports as a bogus ENOENT rename), so proxy the
    # registry instead. ustc mirrors the full ghcr OCI layout.
    HOMEBREW_ARTIFACT_DOMAIN = "https://mirrors.ustc.edu.cn/homebrew-bottles";
    # Do not mirror brew.git — tuna snapshot lags and breaks new cask DSL (e.g. command_wrapper).
  };
in
{
  environment.systemPath = [ "/opt/homebrew/bin" ];
  environment.variables = homebrewMirror;
  environment.etc."homebrew/brew.env".text =
    lib.concatStringsSep "\n" (lib.mapAttrsToList (name: value: "${name}=${value}") homebrewMirror)
    + "\n";
  homebrew = {
    enable = true;
    onActivation = {
      autoUpdate = false;
      upgrade = false;
      # master passes --force-cleanup itself when this is uninstall/zap.
      cleanup = "uninstall";
    };
    global.brewfile = true;
    masApps = { };
    casks = [
      "betterdisplay"
      "cleanshot"
      "claude-code"
      "pixelsnap"
      "grok-build-app"
      "cursor-cli"
      "jordanbaird-ice"
      "raycast"
      "rex-app"
      "orbstack"
      "logi-options+"
      "mos"
      "mono-mdk"
      "obsidian"
      "otty"
      "sonarqube-cli"
      "stats"
      "zed"
    ];
    brews = [
      "trippy"
      "cloudflared"
      "mole"
      "pinentry-mac"
    ];
  };
}
