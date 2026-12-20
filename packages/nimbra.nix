{
  appimageTools,
  bubblewrap,
  fetchurl,
  gnutls,
  hunspellDicts,
  lib,
  libtasn1,
  stdenv,
  stdenvNoCC,
  undmg,
  xdg-dbus-proxy,
}:
let
  pname = "nimbra";
  version = "0.1.79";
  system = stdenv.hostPlatform.system;
  base = "https://github.com/nimbra-mail/desktop/releases/download/v${version}";

  # One entry per upstream artifact, keyed by the system that consumes it.
  artifacts = {
    "x86_64-linux" = {
      file = "nimbra-${version}-linux-x86_64.AppImage";
      hash = "sha256-oozLLLhaqlnynD19UAEuBAd9wSsyswwEU9PRpGFhNEc=";
    };
    "aarch64-linux" = {
      file = "nimbra-${version}-linux-aarch64.AppImage";
      hash = "sha256-Tt9bvNn04VjwhPuB2pMp4pJjaYP7L1Lh6/cBT7nDfQI=";
    };
    "aarch64-darwin" = {
      file = "Nimbra-${version}.dmg";
      hash = "sha256-G5uBqgtuFffiak5XVgidGxfkwZz0CgC+VkkDNXt4VZ0=";
    };
  };
  artifact = artifacts.${system} or (throw "nimbra: unsupported system ${system}");
  src = fetchurl {
    url = "${base}/${artifact.file}";
    inherit (artifact) hash;
  };

  meta = {
    description = "A calm, fast email client";
    homepage = "https://nimbra.me";
    license = lib.licenses.gpl3Plus;
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    platforms = builtins.attrNames artifacts;
  }
  // lib.optionalAttrs stdenv.hostPlatform.isLinux {
    mainProgram = "nimbra";
  };
in
if stdenv.hostPlatform.isDarwin then
  stdenvNoCC.mkDerivation {
    inherit
      pname
      version
      src
      meta
      ;
    sourceRoot = "Nimbra.app";
    nativeBuildInputs = [ undmg ];
    installPhase = ''
      runHook preInstall
      mkdir -p $out/Applications
      cp -R . $out/Applications/Nimbra.app
      runHook postInstall
    '';
  }
else
  appimageTools.wrapType2 (finalAttrs: {
    inherit
      pname
      version
      src
      meta
      ;

    # WPE WebKit uses these FHS paths for its renderer sandbox and spellchecker.
    extraPkgs = _: [
      bubblewrap
      xdg-dbus-proxy
      # The bundled GIO TLS module needs these libraries at runtime.
      gnutls
      libtasn1
      hunspellDicts.en_US
      hunspellDicts.es_ES
    ];

    extraInstallCommands = ''
      install -Dm444 ${finalAttrs.contents}/usr/share/applications/com.riangle.nimbra.desktop \
        $out/share/applications/com.riangle.nimbra.desktop
      mkdir -p $out/share/icons
      cp -r ${finalAttrs.contents}/usr/share/icons/hicolor $out/share/icons/
      install -Dm444 ${finalAttrs.contents}/usr/share/metainfo/com.riangle.nimbra.metainfo.xml \
        $out/share/metainfo/com.riangle.nimbra.metainfo.xml
    '';
  })
