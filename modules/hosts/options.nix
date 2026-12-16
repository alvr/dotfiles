{ lib, self, ... }:
let
  ipv4Type = lib.types.submodule {
    options = {
      address = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        description = "Static IPv4 address. When null the interface is configured with DHCP.";
      };
      prefixLength = lib.mkOption {
        type = lib.types.int;
        default = 24;
        description = "Prefix length used when a static address is set.";
      };
      gateway = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        description = "Gateway used when a static address is set. Falls back to network.gateway.";
      };
    };
  };

  interfaceType = lib.types.submodule {
    options.ipv4 = lib.mkOption {
      type = ipv4Type;
      default = { };
    };
  };

  hostOptions = {
    name = lib.mkOption {
      type = lib.types.str;
    };

    system = lib.mkOption {
      type = lib.types.str;
      default = "x86_64-linux";
    };

    role = lib.mkOption {
      type = lib.types.enum [
        "desktop"
        "server"
      ];
      description = ''
        The role module the host imports. Set by the role modules themselves
        (nixos.desktop / nixos.server), so modules shared between roles can
        gate role-specific configuration with `config.dot.host.role`.
      '';
    };

    network = lib.mkOption {
      type = lib.types.submodule {
        options = {
          domain = lib.mkOption {
            type = lib.types.nullOr lib.types.str;
            default = null;
            description = ''
              Public base domain for services hosted on this server. Intended
              for server hosts; non-server hosts leave it unset.
            '';
          };
          subnet = lib.mkOption {
            type = lib.types.str;
            default = "192.168.1.0/24";
          };
          gateway = lib.mkOption {
            type = lib.types.str;
            default = "192.168.1.1";
          };
          ssh = lib.mkOption {
            type = lib.types.submodule {
              options.port = lib.mkOption {
                type = lib.types.port;
                default = 22;
              };
            };
            default = { };
          };
          wifi = lib.mkOption {
            type = interfaceType;
            default = { };
            description = "IPv4 configuration for the wifi module's NetworkManager profile.";
          };
          interfaces = lib.mkOption {
            type = lib.types.attrsOf interfaceType;
            default = { };
            description = "Wired (ethernet) interfaces, keyed by kernel device name.";
          };
        };
      };
    };

    state = lib.mkOption {
      type = lib.types.submodule {
        options = {
          darwin = lib.mkOption {
            type = lib.types.int;
          };
          version = lib.mkOption {
            type = lib.types.str;
          };
        };
      };
    };

    user = lib.mkOption {
      type = lib.types.submodule {
        options = {
          alias = lib.mkOption {
            type = lib.types.str;
            default = self.consts.identity.user.alias;
          };
          email = lib.mkOption {
            type = lib.types.str;
            default = self.consts.identity.user.email;
          };
          name = lib.mkOption {
            type = lib.types.str;
            default = self.consts.identity.user.name;
          };
          sshKeys = lib.mkOption {
            type = lib.types.listOf lib.types.str;
            default = [ ];
          };
          gitSigningKey = lib.mkOption {
            type = lib.types.nullOr lib.types.str;
            default = null;
            description = "SSH public key used by git to sign commits and tags. Signing stays disabled while null.";
          };
        };
      };
    };
  };
in
{
  flake.modules = {
    nixos.base.options.dot.host = hostOptions;
    darwin.base.options.dot.host = hostOptions;
    homeManager.base.options.dot.host = hostOptions;
  };
}
