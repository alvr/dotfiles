{ self, ... }:
{
  flake.modules.nixos.apeiron =
    { config, pkgs, ... }:
    let
      persistRoot = self.consts.paths.persistRoot;
    in
    {
      environment.systemPackages = [ pkgs.mergerfs ];

      systemd.tmpfiles.rules = [
        "d ${persistRoot}/dotfiles 0755 ${config.dot.host.user.alias} users -"
      ];

      fileSystems = {
        "/data" = {
          fsType = "fuse.mergerfs";
          device = "/storage/*";
          depends = [
            "/storage/primary"
            "/storage/secondary"
            "/storage/tertiary"
          ];
          options = [
            "defaults"
            "allow_other"
            "use_ino"
            "cache.files=partial"
            "dropcacheonclose=true"
            "category.create=msppfrd"
            # tertiary is an external USB disk: never block or fail the boot on it
            "nofail"
          ];
        };

        "/storage/tertiary" = {
          options = [
            "nofail"
            "x-systemd.device-timeout=60s"
          ];
        };

        "/etc/nixos" = {
          device = "${persistRoot}/dotfiles";
          fsType = "none";
          options = [
            "bind"
            "ro"
            "nofail"
          ];
        };

        "${persistRoot}".neededForBoot = true;
      };
    };
}
