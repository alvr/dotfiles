{ self, ... }:
{
  flake.modules.nixos.podman =
    { config, lib, ... }:
    let
      cfg = config.dot.services.podman;
      persistRoot = self.consts.paths.persistRoot;
    in
    {
      options.dot.services.podman.storageDir = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        description = ''
          Where to keep podman images and container root filesystems instead of
          the default /var/lib/containers, which lives on the small ${persistRoot}
          volume. It is bind mounted over /var/lib/containers rather than written
          into storage.conf as graphroot, because rootless podman also reads that
          file and would then try to create a root owned directory and fail. The
          path must be on a filesystem overlayfs can use as an upperdir, so not
          mergerfs.
        '';
      };

      config = {
        virtualisation = {
          oci-containers.backend = "podman";

          podman = {
            enable = true;
            autoPrune = {
              enable = true;
              dates = "daily";
              flags = [
                "--all"
                "--filter"
                "until=720h"
              ];
            };
            defaultNetwork.settings.dns_enabled = true;
            dockerCompat = true;
          };
        };

        fileSystems = lib.mkIf (cfg.storageDir != null) {
          "/var/lib/containers" = {
            device = cfg.storageDir;
            fsType = "none";
            options = [
              "bind"
              "x-systemd.requires-mounts-for=${lib.dirOf cfg.storageDir}"
            ];
          };
        };

        systemd = lib.mkIf (cfg.storageDir != null) {
          tmpfiles.rules = [ "d ${cfg.storageDir} 0700 root root -" ];
          services.podman.unitConfig.RequiresMountsFor = "/var/lib/containers/storage";
        };

        dot = self.lib.mkIfSystemPersistence config (
          lib.mkIf (cfg.storageDir == null) {
            services.restic.exclude = [ "${persistRoot}/var/lib/containers" ];
            system.persistence.directories = [ "/var/lib/containers" ];
          }
        );
      };
    };
}
