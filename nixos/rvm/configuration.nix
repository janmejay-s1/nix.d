{ pkgs, lib, inputs, ... }:
{
  # Boot, filesystems, users and stateVersion stay owned by the VM's existing
  # config; this module only layers the shared dev-VM setup on top of it.
  imports = [
    /etc/nixos/hardware-configuration.nix
    /etc/nixos/configuration.nix
  ];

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
