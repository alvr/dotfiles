{ inputs, self, ... }:
{
  flake.modules.homeManager.opencode = { pkgs, ... }: {
    home.packages = [ pkgs.opencode-desktop ];

    programs.opencode = {
      enable = true;
      enableMcpIntegration = true;

      settings.plugins = map (name: inputs."skills-${name}") self.consts.ai.plugins;

      cli.theme = {
        name = "matugen";
        mode = "system";
      };
    };

    xdg.configFile."opencode/plugins/graphify.js".source =
      "${pkgs.graphify-opencode-plugin}/graphify.js";
  };
}
