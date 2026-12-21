{ config, lib, pkgs, ... }:

let
  settings = config.services.hanix.hanixapp.outline;
in {
  options.services.hanix.hanixapp.outline = {
    package = lib.mkOption {
      type = lib.types.package;
      default = null;
    };
    envFile = lib.mkOption {
      type = lib.types.str;
      default = "/run/secrets/outline.env";
    };
    dataPath = lib.mkOption {
      type = lib.types.str;
      default = "/srv/hanix/apps/outline";
    };
  };

  config = lib.mkIf settings.enabled {
    assertions = [
      {
        assertion = settings.package != null;
        message = "enabled HaNix Outline app requires its pinned package";
      }
      {
        assertion = builtins.elem settings.dataPath settings.storage;
        message = "Outline uploads require the declared fleet storage path";
      }
    ];
    virtualisation.docker.enable = true;
    networking.firewall.allowedTCPPorts = [ 3000 ];
    systemd.services.outline = {
      description = "Outline notes service managed by the HaNix scheduler";
      after = [ "docker.service" "network-online.target" ];
      requires = [ "docker.service" ];
      wants = [ "network-online.target" ];
      wantedBy = lib.mkForce [ ];
      serviceConfig = {
        ExecStart = "${settings.package}/bin/hanix-outline ${settings.envFile} ${settings.dataPath}";
        ExecStop = "-${pkgs.docker}/bin/docker stop --time 30 hanix-outline";
        Restart = "no";
        TimeoutStartSec = 100;
        TimeoutStopSec = 45;
      };
    };
  };
}
