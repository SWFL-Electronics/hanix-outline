{
  description = "Outline notes service as a HaNix application";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-24.11";

  outputs = { self, nixpkgs, ... }:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs { inherit system; };
      image = "docker.getoutline.com/outlinewiki/outline@sha256:4583bb244dbb4464d8a632c75044d3b2f9fe44382b6a4b84d97995f473b823e4";
      package = pkgs.writeShellApplication {
        name = "hanix-outline";
        text = ''
          if [ "$#" -ne 2 ]; then
            echo "usage: hanix-outline ENV_FILE DATA_DIRECTORY" >&2
            exit 2
          fi
          exec ${pkgs.docker}/bin/docker run --rm --name hanix-outline \
            --network=host --pull=missing --env-file "$1" \
            --volume "$2:/var/lib/outline/data" ${image}
        '';
      };
    in {
      packages.${system}.default = package;
      nixosModules.default = ./module.nix;
      hanixApps.outline = {
        schemaVersion = 1;
        appId = "hanix.outline";
        instanceId = "outline";
        version = "1.13.0";
        systems = [ system ];
        capabilities = { web = true; sso = true; storage = true; vip = true; };
        module = self.nixosModules.default;
        inherit package;
        units = [ "outline.service" ];
        mainUnit = "outline.service";
        port = 3000;
        readiness = "http";
        readinessPath = "/";
        startupTimeout = 90;
        shutdownTimeout = 45;
        resources = { cpuShares = 300; memoryBytes = 1610612736; };
        dependencies = [ "postgresql" "redis" ];
        storage = [ "/srv/hanix/apps/outline" ];
      };
      checks.${system}.application = pkgs.runCommand "hanix-outline-application" { } ''
        test -x ${package}/bin/hanix-outline
        grep -q 'sha256:4583bb244dbb4464d8a632c75044d3b2f9fe44382b6a4b84d97995f473b823e4' ${./flake.nix}
        touch $out
      '';
    };
}
