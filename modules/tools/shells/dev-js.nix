{
  perSystem = {
    devenv.shells.dev-js = {
      name = "dev-js";

      languages.javascript = {
        enable = true;
        nodejs.enable = false;
        bun.enable = true;
        bun.install.enable = false;
        lsp.enable = false;
      };

      languages.typescript = {
        enable = true;
        lsp.enable = true;
      };

      git-hooks.hooks = {
        oxfmt.enable = true;
        oxlint = {
          enable = true;
          settings.denyWarnings = true;
        };
      };
    };
  };
}
