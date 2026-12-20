{
  flake.modules.homeManager.graphify = { pkgs, ... }: {
    home.packages = [ pkgs.graphify ];
  };
}
