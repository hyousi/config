{ pkgs, lib, ... }:
let
  username = "zedang";
  # Login shortname is "zedang" but this account's actual home directory is
  # /Users/zeked (predates this config) — don't derive it from username.
  homeDirectory = "/Users/zeked";
in
{
  imports = [ ./brew.nix ];

  # nix-darwin manages system-level programs and configuration
  users.users.${username}.home = homeDirectory;
  system.primaryUser = username;
  programs.zsh.enable = true;
  ids.gids.nixbld = 350;
  environment = {
    shells = with pkgs; [
      bash
      zsh
    ];
    systemPackages = [
      pkgs.coreutils
      pkgs.nixd
    ];
    pathsToLink = [ "/Applications" ];
  };
  nix.settings = {
    experimental-features = [
      "nix-command"
      "flakes"
    ];
    # Unsandboxed builds can read ~/.ssh and gh tokens.
    sandbox = true;
    substituters = lib.mkForce [
      "https://cache.nixos.org/"
      "https://mirrors.tuna.tsinghua.edu.cn/nix-channels/store"
    ];
    trusted-public-keys = lib.mkForce [
      "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
    ];
  };
  nix.gc = {
    automatic = true;
    interval = {
      Weekday = 0;
      Hour = 3;
      Minute = 0;
    };
    options = "--delete-older-than 30d";
  };
  # Disabled: suspected of racing with concurrent builds and cross-linking
  # unrelated store paths via hardlink dedup, causing content corruption
  # (observed 2026-09-07 — multiple unrelated store files silently overwritten
  # with the same unrelated text). Re-enable only after confirming root cause.
  nix.optimise.automatic = false;
  fonts = {
    packages = with pkgs; [
      nerd-fonts.meslo-lg
    ];
  };
  security.pam.services.sudo_local.touchIdAuth = true;
  system.keyboard.enableKeyMapping = true;
  system.keyboard.remapCapsLockToEscape = true;
  system.defaults = {
    finder.AppleShowAllExtensions = true;
    finder._FXShowPosixPathInTitle = true;
    dock.autohide = false;
    dock.expose-group-apps = true;
    NSGlobalDomain.AppleShowAllExtensions = true;
    NSGlobalDomain.InitialKeyRepeat = 14;
    NSGlobalDomain.KeyRepeat = 1;
  };
  # backwards compat; don't change
  system.stateVersion = 4;
}
