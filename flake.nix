{
    description = "Shiloh's Home Manager Configuration (macOS)";

    inputs = {
        # These branches only advance once the macOS builds pass
        nixpkgs.url          = "github:nixos/nixpkgs/nixpkgs-26.05-darwin";
        nixpkgs-unstable.url = "github:nixos/nixpkgs/nixpkgs-unstable";

        nixvim-config = {
            url                    = "github:ShilohAlleyne/nvim?ref=nixvim";
            inputs.nixpkgs.follows = "nixpkgs";
        };

        home-manager = {
            url = "github:nix-community/home-manager/release-26.05";
            inputs.nixpkgs.follows = "nixpkgs";
        };
    };

    outputs = { nixpkgs, nixpkgs-unstable, home-manager, nixvim-config, ... }:
    let
        system        = "aarch64-darwin";
        # Initialize the package sets
        pkgs          = import nixpkgs { inherit system; config.allowUnfree = true; };
        pkgs-unstable = import nixpkgs-unstable { inherit system; config.allowUnfree = true; };
    in {
        homeConfigurations."shiloh" = home-manager.lib.homeManagerConfiguration {
            inherit pkgs;
            extraSpecialArgs = { inherit pkgs-unstable nixvim-config; };
            modules          = [ ./home.nix ];
        };
    };
}
