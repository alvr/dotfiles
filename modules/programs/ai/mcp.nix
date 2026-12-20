{ inputs, ... }:
{
  flake.modules.homeManager.ai-mcp =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      sops.secrets = {
        "tokens/context7" = {
          sopsFile = "${inputs.secrets}/users/${config.dot.host.user.alias}/tokens.yaml";
          mode = "0400";
        };

        "tokens/github" = {
          sopsFile = "${inputs.secrets}/users/${config.dot.host.user.alias}/tokens.yaml";
          mode = "0400";
        };
      };

      programs.mcp = {
        enable = true;

        servers = {
          # Documentation
          astro.url = "https://mcp.docs.astro.build/mcp";
          deepwiki.url = "https://mcp.deepwiki.com/mcp";
          kotlinlang.url = "https://mcp.kotlinlang.org/mcp";
          nixos.command = lib.getExe pkgs.mcp-nixos;
          context7 = {
            command = lib.getExe pkgs.context7-mcp;
            env.CONTEXT7_API_KEY.file = config.sops.secrets."tokens/context7".path;
          };

          # Document conversion
          markitdown.command = lib.getExe pkgs.markitdown-mcp;

          # Knowledge graph
          graphify.command = "${pkgs.graphify-mcp}/bin/graphify-mcp";

          # Local files
          filesystem = {
            command = lib.getExe pkgs.mcp-server-filesystem;
            args = [ config.xdg.userDirs.projects ];
          };

          # Repositories
          git.command = lib.getExe pkgs.mcp-server-git;
          github = {
            command = lib.getExe pkgs.github-mcp-server;
            args = [ "stdio" ];
            env.GITHUB_PERSONAL_ACCESS_TOKEN.file = config.sops.secrets."tokens/github".path;
          };

          # Web
          fetch.command = lib.getExe pkgs.mcp-server-fetch;
        };
      };
    };
}
