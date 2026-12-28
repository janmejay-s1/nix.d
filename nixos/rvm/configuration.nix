{ pkgs, lib, inputs, ... }:
let
  impure = builtins ? currentSystem;
in {
  # Boot, filesystems, users and stateVersion stay owned by the VM's existing
  # config; this module only layers the shared dev-VM setup on top of it.
  # Pure eval (e.g. `nix flake check`) can't read /etc/nixos, so stand in just
  # enough to evaluate; real rebuilds use --impure and never see these stubs.
  imports = if impure then [
    /etc/nixos/hardware-configuration.nix
    /etc/nixos/configuration.nix
  ] else [{
    warnings = [ "rvm evaluated in pure mode with stub boot/fs config; rebuild with --impure." ];
    fileSystems."/" = { device = "/dev/disk/by-label/nixos"; fsType = "ext4"; };
    boot.loader.grub.enable = false;
    system.stateVersion = lib.trivial.release;
  }];

  networking.hostName = lib.mkDefault "rvm";

  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  services.openssh.enable = true;
  security.sudo.wheelNeedsPassword = false;

  users.defaultUserShell = pkgs.zsh;
  programs.zsh.enable = true;
  environment.shells = [ pkgs.zsh ];
  programs.gnupg.agent = {
    enable = true;
    enableSSHSupport = true;
  };

  time.timeZone = lib.mkDefault "Asia/Kolkata";
  i18n.defaultLocale = lib.mkDefault "en_US.UTF-8";

  environment.systemPackages = (with pkgs; [
    git
    curl
    wget
    zsh
    gnumake
    gcc
    pkg-config
  ]) ++ [
    inputs.home-manager.packages.${pkgs.system}.home-manager
  ];

  services.fstrim.enable = true;
  boot.kernelPackages = pkgs.linuxPackages_latest;
}
