{ inputs, self, ... }:
{
  flake.modules.nixos.bootvine = {
    imports = [ inputs.bootvine.nixosModules.bootvine ];

    nix.settings = {
      extra-substituters = [ self.consts.caches.bootvine.url ];
      extra-trusted-public-keys = [ self.consts.caches.bootvine.key ];
    };

    services.bootvine.enable = true;
  };
}
