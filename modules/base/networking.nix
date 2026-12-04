{ self, ... }:
{
  flake.modules.nixos.base =
    { config, lib, ... }:
    let
      network = config.dot.host.network;
    in
    {
      networking = {
        hostName = config.dot.host.name;
        domain = lib.mkIf (network.domain != null) network.domain;

        firewall.enable = true;
        networkmanager.enable = true;
      };

      environment.etc = lib.mapAttrs' (name: interface: {
        name = "NetworkManager/system-connections/${name}.nmconnection";
        value = {
          mode = "0600";
          text = lib.generators.toINI { } {
            connection = {
              id = name;
              type = "ethernet";
              interface-name = name;
            };
            ipv4 = self.lib.mkIpv4 network.gateway interface.ipv4;
            ipv6.method = "auto";
          };
        };
      }) network.interfaces;
    };
}
