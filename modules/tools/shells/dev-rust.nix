{
  perSystem = {
    devenv.shells.dev-rust = {
      name = "dev-rust";

      languages.rust = {
        enable = true;
        lsp.enable = true;
        channel = "nixpkgs";
      };

      git-hooks.hooks = {
        clippy.enable = true;
        rustfmt.enable = true;
      };
    };
  };
}
