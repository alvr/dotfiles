{ self, ... }:
let
  inherit (self.modules) nixos homeManager;

  shared = [
    "cli"
    "gaming"
    "productivity"
    "window-manager"
  ];

  systemOnly = [
    "hardware"
    "vpn"
  ];

  pick = module: names: map (name: module.${name}) names;
in
{
  flake.modules = {
    nixos.desktop = { config, pkgs, ... }: {
      imports = pick nixos (
        [
          "android-studio"
          "base"
          "audio"
          "bluetooth"
          "bootvine"
          "nextdns"
          "oo7"
          "printing"
          "sops"
          "theming"
        ]
        ++ shared
        ++ systemOnly
      );

      environment.systemPackages = [ pkgs.wl-clipboard ];

      dot.host.role = "desktop";

      users.users.${config.dot.host.user.alias}.extraGroups = [
        "audio"
        "camera"
        "lp"
        "scanner"
        "video"
      ];
    };

    homeManager.desktop = {
      imports = pick homeManager (
        [
          "ai"
          "base"
          "development"
          "messaging"
          "sops"
          "theming"
        ]
        ++ shared
      );

      xdg.userDirs = {
        enable = true;
        createDirectories = true;
        setSessionVariables = true;
      };
    };
  };
}
