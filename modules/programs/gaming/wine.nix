{
  flake.modules.homeManager.wine = { pkgs, ... }: {
    home.packages = with pkgs; [
      wineWow64Packages.full
      winetricks
    ];
  };
}
