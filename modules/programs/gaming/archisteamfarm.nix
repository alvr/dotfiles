{ inputs, ... }:
{
  flake.modules.nixos.archisteamfarm =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      loginPlaceholder = "#steamLogin#";
      ownerPlaceholder = "#steamOwnerID#";
      botNames = [
        "main"
        "bot"
        "secondary"
      ];

      mkBot = name: extraSettings: {
        username = loginPlaceholder;
        passwordFile = config.sops.secrets."archisteamfarm/bots/${name}/password".path;
        settings = {
          AcceptGifts = true;
          FarmingOrders = [
            4
            15
          ];
          OnlineFlags = 256;
          OnlineStatus = 0;
        }
        // extraSettings;
      };

      replace = secretName: needle: file: ''
        ${lib.getExe pkgs.replace-secret} '${needle}' '${
          config.sops.secrets.${secretName}.path
        }' config/${file}
      '';

      asfSecret = {
        sopsFile = "${inputs.secrets}/${config.dot.host.name}/programs/archisteamfarm.yaml";
        owner = "archisteamfarm";
        group = "archisteamfarm";
        mode = "0400";
        restartUnits = [ "archisteamfarm.service" ];
      };
    in
    {
      services.archisteamfarm = {
        enable = true;
        ipcPasswordFile = config.sops.secrets."archisteamfarm/ipc-password".path;

        settings = {
          DefaultBot = "main";
          SteamOwnerID = ownerPlaceholder;
        };

        bots = {
          main = mkBot "main" { };

          bot = mkBot "bot" {
            BotBehaviour = 32;
            GamesPlayedWhileIdle = [ 753 ];
          };

          secondary = mkBot "secondary" { };
        };
      };

      sops.secrets = {
        "archisteamfarm/ipc-password" = asfSecret;
        "archisteamfarm/steamOwnerID" = asfSecret;
        "archisteamfarm/bots/main/password" = asfSecret;
        "archisteamfarm/bots/main/username" = asfSecret;
        "archisteamfarm/bots/bot/password" = asfSecret;
        "archisteamfarm/bots/bot/username" = asfSecret;
        "archisteamfarm/bots/secondary/password" = asfSecret;
        "archisteamfarm/bots/secondary/username" = asfSecret;
      };

      systemd.services.archisteamfarm.preStart = lib.mkAfter ''
        ${lib.concatMapStrings (
          bot: replace "archisteamfarm/bots/${bot}/username" loginPlaceholder "${bot}.json"
        ) botNames}
        ${replace "archisteamfarm/steamOwnerID" "\"${ownerPlaceholder}\"" "ASF.json"}

        if ${lib.getExe pkgs.gnugrep} -rqE '#steam(Login|OwnerID)#' config/; then
          echo "archisteamfarm: unreplaced secret placeholder in config/" >&2
          exit 1
        fi
      '';
    };
}
