{
  perSystem = {
    devenv.shells.dev-python = {
      name = "dev-python";

      languages.python = {
        enable = true;
        lsp.enable = true;
        uv.enable = true;
      };

      git-hooks.hooks = {
        ruff.enable = true;
        ruff-format.enable = true;
      };
    };
  };
}
