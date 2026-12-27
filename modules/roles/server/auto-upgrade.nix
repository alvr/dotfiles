{
  flake.modules.nixos.server = {
    system.autoUpgrade = {
      enable = true;
      allowReboot = true;
      dates = "03:00";
      flake = "github:alvr/dotfiles";
      upgrade = false;
      flags = [ "--commit-lock-file" ];
      rebootWindow.lower = "03:00";
      rebootWindow.upper = "05:00";
    };
  };
}
