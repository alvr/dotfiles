{ inputs, ... }:
{
  flake.modules.homeManager.nvchad = { pkgs, ... }: {
    imports = [ inputs.nix4nvchad.homeManagerModules.default ];

    home.sessionVariables = {
      EDITOR = "nvim";
      VISUAL = "nvim";
    };

    programs.nvchad = {
      enable = true;

      extraPackages = [ pkgs.wakatime-cli ];

      extraPlugins = ''
        return {
          { "wakatime/vim-wakatime" },
          {
            "OXY2DEV/markview.nvim",
            ft = "markdown",
            dependencies = { "nvim-treesitter/nvim-treesitter" },
          },
        }
      '';
    };
  };
}
