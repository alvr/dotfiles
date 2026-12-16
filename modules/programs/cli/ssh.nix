{ self, ... }:
{
  flake.modules.homeManager.ssh = { config, lib, ... }: {
    programs.ssh = {
      enable = true;
      enableDefaultConfig = false;
    }
    // lib.optionalAttrs (self.lib.isDesktop config) {
      settings.apeiron = {
        HostName = "192.168.1.200";
        Port = 1311;
        User = self.consts.identity.user.alias;
        IdentityAgent = "~/.bitwarden-ssh-agent.sock";
      };
    };
  };
}
