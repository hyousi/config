{
  description = "zeked's configs";
  inputs = {
    # Where we get most of our software. Giant mono repo with recipes
    # called derivations that say how to build software.
    # Darwin unstable channel. Bump home-manager and darwin together (both master).
    nixpkgs.url = "github:nixos/nixpkgs/nixpkgs-unstable";

    # Manages configs links things into your home directory
    home-manager.url = "github:nix-community/home-manager/master";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";

    # Controls system level software and settings including fonts
    darwin.url = "github:nix-darwin/nix-darwin/master";
    darwin.inputs.nixpkgs.follows = "nixpkgs";

    # LazyVim, built and version-locked through Nix
    lazyvim.url = "github:pfassina/lazyvim-nix";
    lazyvim.inputs.nixpkgs.follows = "nixpkgs";

    # Devbox
    devbox.url = "github:jetify-com/devbox/latest";

    # Pi coding agent (earendil-works/pi), installed via nix instead of Homebrew
    pi.url = "github:earendil-works/pi";
  };
  outputs =
    {
      nixpkgs,
      home-manager,
      darwin,
      lazyvim,
      devbox,
      pi,
      ...
    }:
    let
      system = "aarch64-darwin";
      hostname = import ./host.nix;
    in
    {
      darwinConfigurations.${hostname} = darwin.lib.darwinSystem {
        inherit system;
        specialArgs = { inherit hostname; };
        pkgs = import nixpkgs { inherit system; };
        modules = [
          ./modules/darwin
          { networking.hostName = hostname; }
          home-manager.darwinModules.home-manager
          {
            home-manager = {
              useGlobalPkgs = true;
              useUserPackages = true;
              extraSpecialArgs = {
                inherit
                  lazyvim
                  devbox
                  pi
                  hostname
                  ;
              };
              users.zedang = import ./modules/home-manager;
            };
          }
        ];
      };
    };
}
