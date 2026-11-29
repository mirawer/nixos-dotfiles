{
  description = "my Retro daily config for money not safety";

  inputs = {
    nixpkgs.url = "nixpkgs/nixos-26.05";

    # Only for the coding agents (pi, codex) — the 26.05 versions are too old
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";

    noctalia-greeter = {
      url = "github:noctalia-dev/noctalia-greeter";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # No follows: keeps its own nixpkgs (unstable) so the Cachix cache hits
    noctalia = {
      url = "github:noctalia-dev/noctalia/cachix";
    };

    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    wrapper-modules.url = "github:BirdeeHub/nix-wrapper-modules";

    zen-browser = {
      url = "github:youwen5/zen-browser-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    inputs:
    let
      system = "x86_64-linux";
      niriPackage = import ./niri.nix {
        inherit inputs;
        pkgs = inputs.nixpkgs.legacyPackages.${system};
      };
    in
    {
      nixosConfigurations.echo = inputs.nixpkgs.lib.nixosSystem {
        inherit system;
        specialArgs = { inherit inputs niriPackage; };
        modules = [ ./configuration.nix ];
      };

      # Zachowuje możliwość uruchomienia przez nix run .#niri.
      packages.${system}.niri = niriPackage;
    };
}
