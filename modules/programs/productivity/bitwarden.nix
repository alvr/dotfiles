{ self, ... }:
{
  flake.modules.homeManager.bitwarden = { config, pkgs, ... }: {
    home.packages = with pkgs; [
      bitwarden-cli
      bitwarden-desktop
    ];

    home.sessionVariables.SSH_AUTH_SOCK = "${config.home.homeDirectory}/.bitwarden-ssh-agent.sock";

    programs.rbw = {
      enable = true;

      settings = {
        base_url = "https://vault.${self.consts.identity.domain}";
        email = config.dot.host.user.email;
        pinentry = pkgs.pinentry-qt;
        sso_id = "vaultwarden";
      };
    };
  };
}
