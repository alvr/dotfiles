{
  flake.modules.homeManager.rtk =
    { pkgs, ... }:
    {
      home.packages = [ pkgs.rtk ];

      home.file.".pi/agent/extensions/rtk.ts".source = "${pkgs.rtk.src}/hooks/pi/rtk.ts";
      xdg.configFile."opencode/plugins/rtk.ts".source = "${pkgs.rtk.src}/hooks/opencode/rtk.ts";
      xdg.configFile."rtk/config.toml".text = ''
        [display]
        pro_hint = false
      '';
    };
}
