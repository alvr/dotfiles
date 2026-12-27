{
  perSystem =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      kotlinNative = lib.optional (builtins.elem pkgs.stdenv.hostPlatform.system [
        "x86_64-linux"
        "aarch64-darwin"
      ]) pkgs.kotlin-native;
      caupain = config.packages.caupain;
    in
    {
      devenv.shells.dev-android = { config, ... }: {
        name = "dev-android";

        languages.java = {
          enable = true;
          jdk.package = pkgs.zulu25;
          gradle = {
            enable = true;
            package = pkgs.gradle_9;
          };
          lsp.enable = true;
        };

        android = {
          enable = true;
          cmdLineTools.version = "latest";
          buildTools.version = [ "37.0.0" ];
          platforms.version = [ "37.2" ];
          cmake.version = [ ];
          sources.enable = true;
          emulator.enable = true;
          systemImages.enable = true;
          systemImageTypes = [ "google_apis_ps16k" ];
          abis = [ "x86_64" ];
          ndk.enable = false;
          googleAPIs.enable = false;
          googleTVAddOns.enable = false;
          extras = [ ];
          extraLicenses = [ ];
        };

        packages = [
          caupain
          pkgs.kotlin
          pkgs.kotlin-language-server
        ]
        ++ kotlinNative;

        env.ANDROID_SDK_ROOT = config.env.ANDROID_HOME;

        enterShell = ''
          export ANDROID_USER_HOME="$HOME/.android"
          export ANDROID_AVD_HOME="$HOME/.android/avd"
          mkdir -p "$ANDROID_AVD_HOME"

          for bin_dir in ${config.env.ANDROID_HOME}/cmdline-tools/*/bin; do
            if [ -d "$bin_dir" ]; then
              export PATH="$PATH:$bin_dir"
            fi
          done
        '';
      };
    };
}
