{
  description = "Work package list shared by nix.d shells and the app2 dev-shell";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    nixpkgs-wezterm.url = "github:NixOS/nixpkgs/a2bc81dfa2ad8a28beb277984ff7902f7d24755c";
  };

  outputs = { nixpkgs, nixpkgs-wezterm, ... }: {
    lib.workPkgs = (import ../modules/shells.nix { inherit nixpkgs nixpkgs-wezterm; }).workPkgs;
  };
}
