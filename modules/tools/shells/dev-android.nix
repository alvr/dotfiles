{
  perSystem =
    { config, pkgs, ... }:
    let
      androidEnv =
        (pkgs.androidenv.composeAndroidPackages.override {
          licenseAccepted = true;
        })
          {
            cmdLineToolsVersion = "latest";
            platformToolsVersion = "latest";
            buildToolsVersions = [ "37.0.0" ];
            platformVersions = [ "37.2" ];
            includeSources = true;
          };
      androidSdk = androidEnv.androidsdk;
      sdkRoot = "${androidSdk}/libexec/android-sdk";
      kotlinNative = pkgs.lib.optional (builtins.elem pkgs.stdenv.hostPlatform.system [
        "x86_64-linux"
        "aarch64-darwin"
      ]) pkgs.kotlin-native;
    in
    {
      devshells.dev-android = {
        devshell = {
          name = "dev-android";

          packages =
            (with pkgs; [
              androidSdk
              androidEnv.platform-tools
              config.packages.caupain
              gradle_9
              kotlin
              zulu25
            ])
            ++ kotlinNative;
        };

        env = [
          {
            name = "JAVA_HOME";
            value = "${pkgs.zulu25.home}";
          }
          {
            name = "ANDROID_SDK_ROOT";
            value = sdkRoot;
          }
          {
            name = "ANDROID_HOME";
            value = sdkRoot;
          }
          {
            name = "GRADLE_OPTS";
            eval = ''"-Dorg.gradle.project.android.aapt2FromMavenOverride=$(echo "$ANDROID_SDK_ROOT/build-tools/"*"/aapt2")"'';
          }
        ];
      };
    };
}
