{
  flake.modules.homeManager.android-studio = { pkgs, ... }: {
    home.packages = [ pkgs.androidStudioPackages.stable ];
  };
}
