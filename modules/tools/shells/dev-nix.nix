{
  perSystem =
    { lib, pkgs, ... }:
    let
      currentUser = "$(${lib.getExe' pkgs.coreutils "id"} -un)";
    in
    {
      devenv.shells.dev-nix = {
        name = "dev-nix";

        languages.nix = {
          enable = true;
          lsp.enable = true;
        };

        git-hooks.package = pkgs.prek;

        git-hooks.hooks = {
          deadnix.enable = true;
          flake-checker.enable = true;
          nixfmt.enable = true;
          statix.enable = true;
        };

        scripts.tack = {
          description = "Run tack with a decrypted GitHub token";
          exec = ''
            set +x

            # Resolve the repo from git so pure eval's relative DEVENV_ROOT does not matter.
            root="$(${lib.getExe pkgs.git} -C "$PWD" rev-parse --show-toplevel 2>/dev/null || echo "$DEVENV_ROOT")"
            GITHUB_TOKEN="$(${lib.getExe pkgs.sops} -d --extract '["tokens"]["github"]' \
              "$root/secrets/users/${currentUser}/tokens.yaml")" || exit 1
            export GITHUB_TOKEN
            exec ${lib.getExe pkgs.tack} "$@"
          '';
        };

        packages = with pkgs; [
          deploy-rs
          git
          just
          sops
        ];
      };
    };
}
