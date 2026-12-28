{
  description = "NixConfig";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    # Temporary: wezterm (aarch64-darwin) and colima's gfxstream dep have no cached
    # binary at newer revs. See "Temporary pins" in CLAUDE.md.
    nixpkgs-wezterm.url = "github:NixOS/nixpkgs/a2bc81dfa2ad8a28beb277984ff7902f7d24755c";
    nix-darwin = {
      url = "github:LnL7/nix-darwin/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    sops-nix.url = "github:Mic92/sops-nix";
    nix-homebrew.url = "github:zhaofengli/nix-homebrew";
    homebrew-core = { url = "github:homebrew/homebrew-core"; flake = false; };
    homebrew-cask = { url = "github:homebrew/homebrew-cask"; flake = false; };
    homebrew-bundle = { url = "github:homebrew/homebrew-bundle"; flake = false; };

    home-manager.url = "github:nix-community/home-manager";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";

    nixvim = {
      url = "github:nix-community/nixvim";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixos-lima = {
      url = "github:nixos-lima/nixos-lima/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };


    hardware.url = "github:nixos/nixos-hardware";
  };

  outputs = { self, nixpkgs, nix-darwin, nix-homebrew, home-manager, nixvim, sops-nix, ... }@inputs:
    let
      linuxSystem = "x86_64-linux";
      darwinSystem = "aarch64-darwin";
      pkgsl = nixpkgs.legacyPackages.${linuxSystem};
      pkgsd = nixpkgs.legacyPackages.${darwinSystem};

      home-mgr-cfg-l = email : home-manager.lib.homeManagerConfiguration {
          pkgs = pkgsl;
          extraSpecialArgs = { inherit inputs email; user = "janmejay"; };
          modules = [ 
            ({ ... }: {
              home.username = "janmejay";
              home.homeDirectory = "/home/janmejay";
            })
           ./home-manager/local_linux.nix 
           nixvim.homeModules.nixvim
          ];
      };

      linux-cfg = cfg-file : nixpkgs.lib.nixosSystem {
        system = linuxSystem;
        specialArgs = { inherit inputs; };
        modules = [ cfg-file sops-nix.nixosModules.sops ];
      };

      darwin-cfg = {user, host, addons}: nix-darwin.lib.darwinSystem {
        system = darwinSystem;
        modules = [ 
          ./darwin/base.nix
          nix-homebrew.darwinModules.nix-homebrew {
            nix-homebrew = {
              enable = true;
              enableRosetta = true;
              user = user;
              taps = {
                "homebrew/core" = inputs.homebrew-core;
                "homebrew/cask" = inputs.homebrew-cask;
                "homebrew/bundle" = inputs.homebrew-bundle;
              };
              mutableTaps = false;
              autoMigrate = true;
            };
          }
        ] ++ addons;
        specialArgs = { inherit user host inputs; };
      };

      home-mgr-cfg-d = {user, email, addons, ai ? "copilot"} : home-manager.lib.homeManagerConfiguration {
        pkgs = pkgsd;
        extraSpecialArgs = { inherit inputs nixvim user ai email; };
        modules = [ 
            ({ ... }: {
              home.username = user;
              home.homeDirectory = "/Users/${user}";
            })
            ./home-manager/darwin.nix 
            nixvim.homeModules.nixvim
        ] ++ addons;
      };

      bvm-cfg = extra: nixpkgs.lib.nixosSystem {
        system = "aarch64-linux";
        specialArgs = { inherit inputs; };
        modules = [
          inputs.nixos-lima.nixosModules.lima
          ./nixos/bvm/configuration.nix
        ] ++ extra;
      };

      bvm-home-cfg = { hostUser, email }: home-manager.lib.homeManagerConfiguration {
        pkgs = nixpkgs.legacyPackages."aarch64-linux";
        extraSpecialArgs = { inherit inputs email hostUser; user = "lima"; ai = "copilot"; };
        modules = [
          ({ ... }: {
            home.username = "lima";
            home.homeDirectory = "/home/lima";
          })
          ./home-manager/bvm.nix
          nixvim.homeModules.nixvim
        ];
      };

      rvm-home-cfg = email: home-manager.lib.homeManagerConfiguration {
        pkgs = pkgsl;
        extraSpecialArgs = { inherit inputs email; user = "user"; ai = "copilot"; };
        modules = [
          ({ ... }: {
            home.username = "user";
            home.homeDirectory = "/home/user";
          })
          ./home-manager/headless_linux.nix
          nixvim.homeModules.nixvim
        ];
      };
      shells = import ./modules/shells.nix {nixpkgs = nixpkgs; nixpkgs-wezterm = inputs.nixpkgs-wezterm;};
    in {

      # build: 'nixos-rebuild --flake .#the-hostname'
      nixosConfigurations = {
        lenovo = linux-cfg ./nixos/lenovo/configuration.nix;
        dell = linux-cfg ./nixos/dell/configuration.nix;
        obsl = linux-cfg ./nixos/obsl/configuration.nix;

        # Headless aarch64 NixOS build VM run via Lima (see lima/bvm.yaml,
        # bvm.readme.md). Rebuilt from inside the VM against this flake.lock.
        # bvmp = personal (no zscalar); bvmw = work/js1 (zscalar CA trust).
        bvmp = bvm-cfg [ ];
        bvmw = bvm-cfg [ ./nixos/zscalar.nix ];

        # Headless x86_64 dev VM that already runs NixOS (nothing lima-specific).
        # Imports the VM's own /etc/nixos config, so rebuild with --impure.
        rvm = nixpkgs.lib.nixosSystem {
          system = linuxSystem;
          specialArgs = { inherit inputs; };
          modules = [ ./nixos/rvm/configuration.nix ];
        };
      };

      darwinConfigurations = {
        jpl = darwin-cfg { user = "janmejay"; host = "jpl"; addons = [./darwin/appstore.nix]; };
        js1 = darwin-cfg { user = "janmejay.singh"; host = "HV9JX62PP7"; addons = [./darwin/zscalar.nix];};
      };	

      # Available through 'home-manager --flake .#janmejay@jnix'
      homeConfigurations = {
        "janmejay@jnix" = home-mgr-cfg-l "singh.janmejay@gmail.com";
        "janmejay@lenovo" = home-mgr-cfg-l "singh.janmejay@gmail.com";
        "janmejay@dell" = home-mgr-cfg-l "singh.janmejay@gmail.com";
        "janmejay@obsl" = home-mgr-cfg-l "singh.janmejay@gmail.com";
        "janmejay@jpl" = home-mgr-cfg-d { user = "janmejay"; email = "singh.janmejay@gmail.com"; ai = "copilot"; addons = []; };
        "janmejay@js1" = home-mgr-cfg-d { user = "janmejay.singh"; email = "janmejay.singh@sentinelone.com"; ai = "copilot"; addons = [
          ./home-manager/addons/zscalar.nix
          { nixvim.telescope = { layout = "vertical"; previewSize = 0.7; }; }
          ({ lib, ... }: { programs.zsh.initContent = lib.mkAfter "export CDPATH=$CDPATH:~/rs"; })
        ]; };

        # Lima build VM: guest user `lima`, home /home/lima (pinned in lima/bvm.yaml).
        # Reuses ./home-manager/local_linux.nix via bvm.nix.
        # lima@bvmp = personal email; lima@bvmw = work email (match the nixos variant).
        "lima@bvmp" = bvm-home-cfg { hostUser = "janmejay"; email = "singh.janmejay@gmail.com"; };
        "lima@bvmw" = bvm-home-cfg { hostUser = "janmejay.singh"; email = "janmejay.singh@sentinelone.com"; };

        "user@rvm" = rvm-home-cfg "janmejay.singh@sentinelone.com";
      };

      devShells = shells.devShells;

   };
}
