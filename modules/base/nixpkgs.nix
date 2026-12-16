{ inputs, self, ... }:
let
  overlay = self.overlays.default;
  caches = self.consts.caches;

  commonNixpkgs = { config, ... }: {
    nix.settings = {
      extra-substituters = [ caches.chaotic.url ];
      extra-trusted-public-keys = [ caches.chaotic.key ];
    };

    nixpkgs = {
      config.allowUnfree = true;
      hostPlatform = config.dot.host.system;

      overlays = [
        inputs.chaotic.overlays.default
        overlay
      ];
    };
  };
in
{
  flake.modules.nixos.base = commonNixpkgs;
  flake.modules.darwin.base = commonNixpkgs;
}
