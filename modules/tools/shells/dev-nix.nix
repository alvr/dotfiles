{
  perSystem =
    {
      lib,
      pkgs,
      ...
    }:
    let
      currentUser = "$(${lib.getExe' pkgs.coreutils "id"} -un)";
      tackWithToken = pkgs.writeShellScriptBin "tack" ''
        set +x

        GITHUB_TOKEN="$(${lib.getExe pkgs.sops} -d --extract '["tokens"]["github"]' \
          "$PRJ_ROOT/secrets/users/${currentUser}/tokens.yaml")" || exit 1
        export GITHUB_TOKEN
        exec ${lib.getExe pkgs.tack} "$@"
      '';
    in
    {
      devshells.dev-nix.devshell = {
        name = "dev-nix";

        packages =
          (with pkgs; [
            deploy-rs
            git
            just
            nil
            nixd
            prek
            sops
            statix
          ])
          ++ [ tackWithToken ];

        startup.prek.text = ''
          prek install -f --hook-type pre-commit
        '';

        startup.tack.text = ''
          source <(COMPLETE=bash ${lib.getExe pkgs.tack})
        '';
      };
    };
}
