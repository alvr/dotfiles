{
  autoPatchelfHook,
  fetchurl,
  lib,
  stdenv,
  stdenvNoCC,
  unzip,
  zlib,
}:
let
  pname = "caupain";
  version = "1.12.0";
  system = stdenv.hostPlatform.system;
  base = "https://github.com/deezer/caupain/releases/download/v${version}";

  # One entry per upstream artifact, keyed by the system that consumes it.
  targets = {
    "x86_64-linux" = {
      name = "linuxX64";
      hash = "sha256-G1/ouiJTfeweFSp3bB83r2monsqMVG4yw4kBRzhGQS8=";
    };
    "aarch64-linux" = {
      name = "linuxArm64";
      hash = "sha256-KSzQWA/oOFp4HYRFlgur1gJXuw9yB54PUm1F4QPQYjk=";
    };
    "aarch64-darwin" = {
      name = "macosArm64";
      hash = "sha256-xewJvbk3vcSttSbwFanWosxCsw/ScdhIrNP4FMLgmSQ=";
    };
  };
  target = targets.${system} or (throw "caupain: unsupported system ${system}");
  src = fetchurl {
    name = "caupain-${version}-${target.name}.zip";
    url = "${base}/caupain-${version}-${target.name}.zip";
    inherit (target) hash;
  };

  completions = {
    bash = fetchurl {
      url = "https://raw.githubusercontent.com/deezer/caupain/v${version}/cli/completions/bash-completion.sh";
      hash = "sha256-qUS6ysS5Qmg82BSoHRyA8VA4+xg7ER/O/P3ESuY4tm4=";
    };
    fish = fetchurl {
      url = "https://raw.githubusercontent.com/deezer/caupain/v${version}/cli/completions/fish-completion.sh";
      hash = "sha256-027NJCSlbHJ91KC8zmglCSo9NC05WF0jUHO87alenCY=";
    };
    zsh = fetchurl {
      url = "https://raw.githubusercontent.com/deezer/caupain/v${version}/cli/completions/zsh-completion.sh";
      hash = "sha256-n1FvrGunoFDQAgD9SKefiLQ13t0XQi/IJP2MgyS0Yic=";
    };
  };

  passthru.updateScript = ./update.sh;

  meta = {
    description = "CLI tool to keep Gradle version catalogs up to date";
    homepage = "https://github.com/deezer/caupain";
    license = lib.licenses.mit;
    mainProgram = "caupain";
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    platforms = builtins.attrNames targets;
  };
in
stdenvNoCC.mkDerivation {
  inherit
    pname
    version
    src
    passthru
    meta
    ;
  sourceRoot = ".";

  nativeBuildInputs = [ unzip ] ++ lib.optionals stdenv.hostPlatform.isLinux [ autoPatchelfHook ];
  buildInputs = lib.optionals stdenv.hostPlatform.isLinux [
    zlib
    stdenv.cc.cc.lib
  ];
  dontBuild = true;

  installPhase = ''
    runHook preInstall
    install -Dm755 caupain $out/bin/caupain
    install -Dm644 ${completions.bash} $out/share/bash-completion/completions/caupain
    install -Dm644 ${completions.fish} $out/share/fish/vendor_completions.d/caupain.fish
    install -Dm644 ${completions.zsh} $out/share/zsh/vendor-completions/_caupain
    runHook postInstall
  '';
}
