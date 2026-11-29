{ self, ... }:
{
  flake.modules.nixos.podman = { config, ... }: {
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

    dot = self.lib.mkIfSystemPersistence config {
      services.restic.exclude = [ "/nix/persist/var/lib/containers" ];
      system.persistence.directories = [ "/var/lib/containers" ];
    };
  };
}
