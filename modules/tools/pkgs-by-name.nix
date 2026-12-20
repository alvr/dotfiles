{ inputs, withSystem, ... }:
{
  imports = [ inputs.pkgs-by-name-for-flake-parts.flakeModule ];

  perSystem = {
    pkgsDirectory = inputs.packages;
    pkgsFilterByPlatforms = true;
  };

  flake.overlays.default =
    _final: prev:
    withSystem prev.stdenv.hostPlatform.system (
      { config, ... }:
      config.packages // { local = config.packages; }
    );
}
