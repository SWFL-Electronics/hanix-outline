{
  description = "Outline notes service as a HaNix application";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-24.11";

  outputs = { self, nixpkgs, ... }:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs { inherit system; };
      imageTag = "outlinewiki/outline:1.13.0";
      imageArchive = pkgs.dockerTools.pullImage {
        imageName = "outlinewiki/outline";
        imageDigest = "sha256:4583bb244dbb4464d8a632c75044d3b2f9fe44382b6a4b84d97995f473b823e4";
        sha256 = "sha256-2Blh+TcUAPDivAappEPli05EUbxiX223WVGlfJWRGW0=";
        finalImageName = "outlinewiki/outline";
        finalImageTag = "1.13.0";
      };
      package = pkgs.writeShellApplication {
        name = "hanix-outline";
        runtimeInputs = [ pkgs.gnused ];
        text = ''
          if [ "$#" -ne 3 ]; then
            echo "usage: hanix-outline ENV_FILE DATA_DIRECTORY DATABASE_HOST" >&2
            exit 2
          fi
          runtimeEnv="$(${pkgs.coreutils}/bin/mktemp /run/hanix-outline.XXXXXX)"
          trap 'rm -f "$runtimeEnv"' EXIT
          trap 'exit 0' TERM INT
          sed -E "/^DATABASE_URL=/s#@[^/]+:5432/#@$3:5432/#" "$1" > "$runtimeEnv"
          chmod 0600 "$runtimeEnv"
          if ! ${pkgs.docker}/bin/docker image inspect ${imageTag} >/dev/null 2>&1; then
            ${pkgs.docker}/bin/docker load --input ${imageArchive} >/dev/null
          fi
          ${pkgs.docker}/bin/docker run --rm --name hanix-outline \
            --network=host --pull=never --env-file "$runtimeEnv" \
            --env NODE_EXTRA_CA_CERTS=/tmp/hanix-ca-bundle.crt \
            --env REDIS_URL=redis://127.0.0.1:6380 \
            --user 31003:31003 \
            --volume /etc/ssl/certs/ca-certificates.crt:/tmp/hanix-ca-bundle.crt:ro \
            --volume "$2:/var/lib/outline/data" ${imageTag}
        '';
      };
    in {
      packages.${system}.default = package;
      nixosModules.default = ./module.nix;
      hanixApps.outline = {
        schemaVersion = 1;
        appId = "hanix.outline";
        instanceId = "outline";
        version = "1.13.4";
        systems = [ system ];
        capabilities = { web = true; sso = true; storage = true; vip = true; };
        module = self.nixosModules.default;
        inherit package;
        units = [ "outline.service" "redis-outline.service" ];
        mainUnit = "outline.service";
        port = 3000;
        readiness = "tcp";
        readinessPath = "/";
        startupTimeout = 180;
        shutdownTimeout = 45;
        resources = { cpuShares = 200; memoryBytes = 1342177280; };
        dependencies = [ "postgresql" ];
        storage = [ "/srv/hanix/apps/outline" ];
      };
      checks.${system}.application = pkgs.runCommand "hanix-outline-application" { } ''
        test -x ${package}/bin/hanix-outline
        grep -Fq 'DATABASE_URL=/s#@[^/]+:5432/#@$3:5432/#' ${./flake.nix}
        grep -Fq "trap 'exit 0' TERM INT" ${./flake.nix}
        grep -Fq -- '--env NODE_EXTRA_CA_CERTS=/tmp/hanix-ca-bundle.crt' ${./flake.nix}
        grep -Fq -- '--env REDIS_URL=redis://127.0.0.1:6380' ${./flake.nix}
        grep -Fq -- '/etc/ssl/certs/ca-certificates.crt:/tmp/hanix-ca-bundle.crt:ro' ${./flake.nix}
        grep -q 'sha256:4583bb244dbb4464d8a632c75044d3b2f9fe44382b6a4b84d97995f473b823e4' ${./flake.nix}
        touch $out
      '';
    };
}
