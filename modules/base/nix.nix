{ inputs, self, ... }:
let
  caches = self.consts.caches;

  commonNix =
    { config, ... }:
    {
      nix = {
        registry = {
          dotfiles.flake = self;
          nixpkgs.flake = inputs.nixpkgs;
        };

        extraOptions = ''
          !include ${config.sops.templates."nix-access-tokens".path}
        '';

        settings = {
          auto-optimise-store = true;
          experimental-features = [
            "nix-command"
            "flakes"
          ];
          require-sigs = true;
          fallback = true;

          substituters = [
            caches.nixos.url
            caches.nixCommunity.url
          ];
          trusted-public-keys = [
            caches.nixos.key
            caches.nixCommunity.key
          ];
        };
      };

      sops.secrets."nix-access-tokens/github.com" = {
        sopsFile = "${inputs.secrets}/common/secrets.yaml";
        mode = "0400";
      };

      sops.templates."nix-access-tokens" = {
        content = "access-tokens = github.com=${config.sops.placeholder."nix-access-tokens/github.com"}";
        mode = "0400";
      };

      environment.variables.NIXPKGS_ALLOW_UNFREE = "1";

      programs = {
        nh = {
          enable = true;
          clean.enable = true;
          clean.extraArgs = "--delete-older-than 14d";
        };

        nix-ld.enable = true;
      };
    };
in
{
  flake.modules.nixos.base = commonNix;
  flake.modules.darwin.base = commonNix;
}
