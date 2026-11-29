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
        User = "alvr";
        IdentityAgent = "~/.bitwarden-ssh-agent.sock";
      };
    };
  };
}
