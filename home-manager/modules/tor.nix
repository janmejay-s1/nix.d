{ config, pkgs, lib, ... }:
let
  cfg = config.tor;

  stateDir = "${config.home.homeDirectory}/.local/state/tor";
  label = "org.nix-community.home.tor";
  socksPort = 9050;

  torrc = pkgs.writeText "torrc" ''
    SocksPort 127.0.0.1:${toString socksPort}
    DataDirectory ${stateDir}
    Log notice stdout
  '';

  checkTor = "${pkgs.curl}/bin/curl -s --max-time 10 --socks5-hostname 127.0.0.1:${toString socksPort} https://check.torproject.org/api/ip";

  torOn = pkgs.writeShellScriptBin "tor-on" ''
    launchctl kickstart "gui/$(id -u)/${label}"
    echo -n "waiting for tor circuit"
    for _ in $(seq 60); do
      if out=$(${checkTor}) && [[ "$out" == *'"IsTor":true'* ]]; then
        echo; echo "$out"; exit 0
      fi
      echo -n .; sleep 2
    done
    echo; echo "tor did not come up; see ~/Library/Logs/tor.log" >&2; exit 1
  '';

  torOff = pkgs.writeShellScriptBin "tor-off" ''
    launchctl kill TERM "gui/$(id -u)/${label}"
  '';

  torStatus = pkgs.writeShellScriptBin "tor-status" ''
    launchctl print "gui/$(id -u)/${label}" | grep -E '^\s+(state|pid) ='
    ${checkTor} && echo
  '';
in
{
  options.tor = {
    enable = lib.mkEnableOption "On-demand tor SOCKS proxy + tor-only firefox";
  };

  config = lib.mkIf cfg.enable {
    home.packages = [ pkgs.tor torOn torOff torStatus ];

    # RunAtLoad/KeepAlive off so tor only runs between tor-on and tor-off.
    launchd.agents.tor = {
      enable = true;
      config = {
        ProgramArguments = [ "${pkgs.tor}/bin/tor" "-f" "${torrc}" ];
        RunAtLoad = false;
        KeepAlive = false;
        StandardOutPath = "${config.home.homeDirectory}/Library/Logs/tor.log";
        StandardErrorPath = "${config.home.homeDirectory}/Library/Logs/tor.log";
      };
    };

    # Firefox is used exclusively as the tor browser; with failover_direct
    # off it fails closed (no browsing) whenever tor is stopped.
    programs.firefox = {
      enable = true;
      package = pkgs.firefox-bin;
      profiles.tor = {
        isDefault = true;
        settings = {
          "network.proxy.type" = 1;
          "network.proxy.socks" = "127.0.0.1";
          "network.proxy.socks_port" = socksPort;
          "network.proxy.socks_version" = 5;
          "network.proxy.socks_remote_dns" = true;
          "network.proxy.no_proxies_on" = "";
          "network.proxy.failover_direct" = false;
          "network.trr.mode" = 5;
          "network.dns.disablePrefetch" = true;
          "network.prefetch-next" = false;
          "network.predictor.enabled" = false;
          "media.peerconnection.enabled" = false;
          "privacy.resistFingerprinting" = true;
          "browser.startup.homepage" = "https://check.torproject.org";
        };
      };
    };
  };
}
