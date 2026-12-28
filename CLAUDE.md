# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Repository Purpose

This is a personal multi-machine Nix configuration repository managing NixOS systems, macOS (nix-darwin), and home-manager user environments across multiple machines using Nix Flakes.

## Common Commands

### System Rebuild

```bash
# NixOS (Linux)
sudo nixos-rebuild switch --flake .#<host>

# macOS (nix-darwin)
sudo darwin-rebuild switch --flake .#<machine>

# Home-manager (user environment)
home-manager switch --flake .#janmejay@<hostname>
```

Hosts: `jnix`, `lenovo`, `dell`, `obsl` (NixOS) | `jpl`, `js1` (Darwin)

### Update Dependencies

```bash
nix flake update
nix flake check
```

### Development Shells

```bash
nix develop .#<shell-name>
```

Available shells: `amm` (Scala), `linux` (kernel dev), `c` (C/C++), `fdb` (FoundationDB), `plot` (Python data science), `ob` (Obesrvo work), `s1` (SentinelOne work)

### Garbage Collection

```bash
./trim-generations.sh 2 0 home-manager  # Keep 2 generations
sudo nix-collect-garbage -d
```

## Architecture

```
flake.nix              # Main entry point defining all outputs
├── nixos/             # NixOS system configurations per machine
├── darwin/            # macOS (nix-darwin) system configs
├── home-manager/      # User-level configurations
│   ├── modules/       # Modular configs (shared.nix, nixvim.nix, linux.nix, osx.nix)
│   └── addons/        # Optional add-ons (zscalar.nix)
├── dots/              # Dotfiles (tmux, warpd, karabiner, aerospace, etc.)
├── pkgs/              # Custom package definitions (warpd, copyq, find-cursor, hackery)
├── modules/           # Shared modules (shells.nix for dev shells)
└── secrets/           # SOPS-encrypted secrets (age encryption)
```

## Key Files

- `flake.nix` - Defines nixosConfigurations, darwinConfigurations, homeConfigurations, and devShells
- `home-manager/modules/shared.nix` - Shared user config (git, shell, packages)
- `home-manager/modules/nixvim.nix` - Neovim configuration with LSP, Telescope, Treesitter, Copilot
- `darwin/base.nix` - macOS system configuration
- `nixos/common-configuration.nix` - Shared NixOS settings
- `modules/shells.nix` - Development shell definitions

## External Dependencies

- `dev_utils` - Fetched from janmejay's dev_utils repo, provides shell configs, jq helpers, and custom scripts
- Custom packages in `pkgs/` are built from external sources (warpd fork, copyq, find-cursor)

## Temporary pins

Packages pinned to an older nixpkgs because the current rev has no cached binary. After every `nix flake update`, check each one and remove the pin if the main `nixpkgs` now has a cached build. Remove the entry here once its pin is gone.

- **wezterm** (pinned 2026-12-28): input `nixpkgs-wezterm` in `flake.nix`, used in `darwin/base.nix`. Hydra build of `wezterm-0-unstable-2026-12-21` failed on aarch64-darwin. Check with:
  ```bash
  nix path-info --store https://cache.nixos.org \
    $(nix eval --raw .#darwinConfigurations.jpl.pkgs.wezterm.outPath)
  ```
  If it prints the path, unpin: drop the `nixpkgs-wezterm` input, restore plain `wezterm` in `darwin/base.nix`, and run `nix flake lock` to prune it from `flake.lock` (only once the colima pin below is also gone, since it shares the input).

- **colima** (pinned 2026-12-28): reuses the `nixpkgs-wezterm` input, via `pinned.colima` in the `s1` shell in `modules/shells.nix`. Current `colima` pulls krunkit → libkrun-efi → rutabaga_gfx → gfxstream, and `gfxstream-0.1.2` fails to build on aarch64-darwin with no cached binary. Check with:
  ```bash
  nix path-info --store https://cache.nixos.org \
    $(nix eval --raw nixpkgs#legacyPackages.aarch64-darwin.gfxstream.outPath)
  ```
  If it prints the path, restore plain `colima` in `modules/shells.nix` and drop the `pinned` binding and `nixpkgs-wezterm` arg.

## Secrets

Uses SOPS with age encryption. Configuration in `.sops.yaml`, secrets in `secrets/` directory.

## Machine Variants

- **js1** (work Mac): Includes ZScaler VPN support and SentinelOne-specific configs
- **jpl** (personal Mac): Standard personal configuration
- **obsl** (Linux): Observability workstation with pan-jail network isolation

## Code Style

Use comments sparingly. Comments should explain "why", not "what" - the code itself should communicate what it does.
