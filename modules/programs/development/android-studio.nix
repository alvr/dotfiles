{
  flake.modules.nixos.android-studio = {
    nixpkgs.config.android_sdk.accept_license = true;
  };

  flake.modules.homeManager.android-studio =
    { pkgs, ... }:
    let
      androidSdk =
        (pkgs.androidenv.composeAndroidPackages {
          cmdLineToolsVersion = "latest";
          platformToolsVersion = "latest";

          buildToolsVersions = [ "37.0.0" ];
          platformVersions = [ "37.2" ];
          includeSources = true;

          includeEmulator = true;
          emulatorVersion = "latest";

          includeSystemImages = true;
          systemImageTypes = [ "google_apis_playstore_ps16k" ];
          abiVersions = [ "x86_64" ];
        }).androidsdk;
    in
    {
      home.packages = [ (pkgs.androidStudioPackages.stable.withSdk androidSdk) ];
    };
}
