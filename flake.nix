{
  description = "hunter's nix config";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    claude-code.url = "github:sadjow/claude-code-nix";
    pi = {
      url = "github:earendil-works/pi/stable";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };
    jovian-nixos = {
      url = "github:Jovian-Experiments/Jovian-NixOS";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Keep Aurora's own nixpkgs: its binary cache only covers that pin.
    aurora.url = "github:aurora-silicon/nixos-aurora/channel-testing";
    home-manager-aurora = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "aurora/nixpkgs";
    };
  };

  outputs =
    {
      nixpkgs,
      home-manager,
      ...
    }@inputs:
    let
      linuxPkgs = import nixpkgs {
        system = "x86_64-linux";
        config.allowUnfree = true;
      };
      macPkgs = import nixpkgs {
        system = "aarch64-darwin";
        config.allowUnfree = true;
      };
    in
    {
      formatter = {
        x86_64-linux = linuxPkgs.nixfmt-tree;
        aarch64-darwin = macPkgs.nixfmt-tree;
      };

      homeConfigurations = {
        hunter = home-manager.lib.homeManagerConfiguration {
          pkgs = linuxPkgs;
          extraSpecialArgs = { inherit inputs; };
          modules = [
            {
              imports = [
                ./home/base.nix
                ./home/dev.nix
                ./home/desktop.nix
                ./home/gaming.nix
              ];

              home.username = "hunter";
              home.homeDirectory = "/home/hunter";

              targets.genericLinux.enable = true;

              home.sessionVariables.ROCM_PATH = "/opt/rocm";

              home.sessionPath = [
                "/opt/rocm/bin"
                "$HOME/.npm-global/bin"
              ];
            }
          ];
        };

        hunterross = home-manager.lib.homeManagerConfiguration {
          pkgs = macPkgs;
          extraSpecialArgs = { inherit inputs; };
          modules = [
            {
              imports = [
                ./home/base.nix
                ./home/dev.nix
              ];

              home.username = "hunterross";
              home.homeDirectory = "/Users/hunterross";
            }
          ];
        };
      };

      nixosConfigurations.aspire = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        specialArgs = { inherit inputs; };
        modules = [
          ./hosts/aspire/nixos.nix
          { nixpkgs.pkgs = linuxPkgs; }
          home-manager.nixosModules.home-manager
          {
            home-manager = {
              useGlobalPkgs = true;
              useUserPackages = true;
              backupFileExtension = "backup";
              extraSpecialArgs = { inherit inputs; };
              users.hunter = {
                imports = [
                  ./home/base.nix
                  ./home/dev.nix
                ];

                home.username = "hunter";
                home.homeDirectory = "/home/hunter";
              };
            };
          }
        ];
      };

      nixosConfigurations.darwin = inputs.aurora.inputs.nixpkgs.lib.nixosSystem {
        system = "aarch64-linux";
        specialArgs = { inherit inputs; };
        modules = [
          inputs.aurora.inputs.apple-silicon.nixosModules.default
          inputs.aurora.nixosModules.default
          inputs.aurora.nixosModules.image
          inputs.aurora.nixosModules.installed
          ./hosts/darwin/nixos.nix
          {
            nixpkgs.config.allowUnfree = true;
            nixpkgs.overlays = [
              inputs.aurora.inputs.apple-silicon.overlays.default
              inputs.aurora.overlays.default
            ];
          }
          inputs.home-manager-aurora.nixosModules.home-manager
          {
            home-manager = {
              useGlobalPkgs = true;
              useUserPackages = true;
              backupFileExtension = "backup";
              extraSpecialArgs = { inherit inputs; };
              users.hunter = {
                imports = [
                  ./home/base.nix
                  ./home/dev.nix
                  ./home/niri.nix
                ];

                home.username = "hunter";
                home.homeDirectory = "/home/hunter";
              };
            };
          }
        ];
      };
    };
}
