{ config, lib, pkgs, ... }:

let
  settings = config.services.hanix.hanixapp.outline;
  redisName = "redis-outline";
  redisPath = "${settings.dataPath}/redis";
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
    databaseHost = lib.mkOption {
      type = lib.types.str;
      default = "127.0.0.1";
      description = "Private PostgreSQL host used by the registered database dependency.";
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
      {
        assertion = settings.databaseHost != "";
        message = "Outline requires a PostgreSQL host";
      }
    ];
    virtualisation.docker.enable = true;
    networking.firewall.allowedTCPPorts = [ 3000 ];
    services.redis.servers.outline = {
      enable = true;
      bind = "127.0.0.1";
      port = 6380;
      appendOnly = true;
      appendFsync = "everysec";
      settings.dir = lib.mkForce redisPath;
    };
    systemd.tmpfiles.rules = [
      "d ${redisPath} 0750 ${redisName} ${redisName} -"
    ];
    systemd.services.${redisName} = {
      wantedBy = lib.mkForce [ ];
      requires = [ "srv-hanix-apps.mount" ];
      after = [ "srv-hanix-apps.mount" ];
      unitConfig.RequiresMountsFor = [ redisPath ];
      serviceConfig = {
        PrivateUsers = lib.mkForce false;
        ReadWritePaths = [ redisPath ];
      };
    };
    systemd.services.outline = {
      description = "Outline notes service managed by the HaNix scheduler";
      after = [ "docker.service" "network-online.target" "${redisName}.service" ];
      requires = [ "docker.service" "${redisName}.service" ];
      wants = [ "network-online.target" ];
      wantedBy = lib.mkForce [ ];
      serviceConfig = {
        ExecStart = "${settings.package}/bin/hanix-outline ${settings.envFile} ${settings.dataPath} ${settings.databaseHost}";
        ExecStop = "-${pkgs.docker}/bin/docker stop --time 30 hanix-outline";
        Restart = "no";
        TimeoutStartSec = 100;
        TimeoutStopSec = 45;
      };
    };
  };
}
