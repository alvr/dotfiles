{ inputs, self, ... }:
{
  flake.modules.nixos.restic =
    { config, lib, ... }:
    let
      cfg = config.dot.services.restic;

      destinations = [ "mega" ];
      persistRoot = self.consts.paths.persistRoot;

      mkBackup = name: {
        initialize = true;
        checkOpts = [ "--read-data-subset=5%" ];
        rcloneConfigFile = config.sops.secrets."restic/${name}/config".path;
        repositoryFile = config.sops.secrets."restic/${name}/repo".path;
        passwordFile = config.sops.secrets."restic/${name}/password".path;

        paths = [
          "/data/backups"
          persistRoot
        ]
        ++ cfg.include;

        exclude = [
          "${persistRoot}/dotfiles"
          "${persistRoot}/lost+found"
          "${persistRoot}/var/lib/systemd"
          "${persistRoot}/var/log"
          "${persistRoot}/home/*/.config/sops/age"
        ]
        ++ cfg.exclude;

        pruneOpts = [ "--keep-monthly 14" ];

        timerConfig = {
          OnCalendar = "02:30";
          Persistent = true;
        };
      };

      mkSecrets =
        name:
        let
          restic-secret = {
            sopsFile = "${inputs.secrets}/${config.dot.host.name}/services/restic.yaml";
            mode = "0400";
          };
        in
        {
          "restic/${name}/config" = restic-secret;
          "restic/${name}/repo" = restic-secret;
          "restic/${name}/password" = restic-secret;
        };
    in
    {
      options.dot.services.restic = {
        include = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [ ];
        };

        exclude = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [ ];
        };
      };

      config = {
        services.restic.backups = lib.genAttrs destinations mkBackup;

        sops.secrets = lib.foldl' (acc: name: acc // mkSecrets name) { } destinations;
      };
    };
}
