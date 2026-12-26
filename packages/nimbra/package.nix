{
  appimageTools,
  bubblewrap,
  fetchurl,
  gnutls,
  hunspellDicts,
  lib,
  libtasn1,
  python3,
  stdenv,
  stdenvNoCC,
  undmg,
  xdg-dbus-proxy,
}:
let
  pname = "nimbra";
  version = "0.1.85";
  system = stdenv.hostPlatform.system;
  base = "https://github.com/nimbra-mail/desktop/releases/download/v${version}";

  # One entry per upstream artifact, keyed by the system that consumes it.
  artifacts = {
    "x86_64-linux" = {
      file = "nimbra-${version}-linux-x86_64.AppImage";
      hash = "sha256-E2bKiKRgJxM3IcUqfmVgHI6Nb/69bzdsVcX7MnVO++A=";
    };
    "aarch64-linux" = {
      file = "nimbra-${version}-linux-aarch64.AppImage";
      hash = "sha256-PzAv2ExSWynk/pKZRzhTyWux/JKlhVs+wg3ng/ol3tA=";
    };
    "aarch64-darwin" = {
      file = "Nimbra-${version}.dmg";
      hash = "sha256-AHoG1j4w8uzhaEerT8oRIXr8f5THjFUEUg+O3zr73MA=";
    };
  };
  artifact = artifacts.${system} or (throw "nimbra: unsupported system ${system}");
  passthru.updateScript = ./update.sh;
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
      passthru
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
  let
    contents = appimageTools.extract {
      inherit pname version src;
      # WPE's bubblewrap sandbox binds these compile-time paths. Point them at
      # NixOS's store and OpenGL drivers so the sandbox can run its helpers.
      postExtract = ''
        cd $out
        ${python3}/bin/python3 - <<'PY'
        import os

        swaps = [
            (b"/usr/local/lib\0", b"/nix/store"),
            (b"/opt/nimbra-wpe/share\0", b"/run/opengl-driver"),
            # The FHS wrapper links /etc/fonts and friends through /.host-etc.
            (b"/usr/local/share\0", b"/.host-etc"),
        ]
        for name in os.listdir("usr/lib"):
            if not name.startswith("libWPEWebKit-2.0.so"):
                continue
            path = os.path.join("usr/lib", name)
            if os.path.islink(path) or not os.path.isfile(path):
                continue
            data = open(path, "rb").read()
            for old, new in swaps:
                assert data.count(old) == 1, f"expected one {old!r} in {name}"
                data = data.replace(old, new + b"\0" * (len(old) - len(new)))
            open(path, "wb").write(data)
        PY
      '';
    };
  in
  appimageTools.wrapAppImage {
    inherit
      pname
      version
      contents
      passthru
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
      install -Dm444 ${contents}/usr/share/applications/com.riangle.nimbra.desktop \
        $out/share/applications/com.riangle.nimbra.desktop
      mkdir -p $out/share/icons
      cp -r ${contents}/usr/share/icons/hicolor $out/share/icons/
      install -Dm444 ${contents}/usr/share/metainfo/com.riangle.nimbra.metainfo.xml \
        $out/share/metainfo/com.riangle.nimbra.metainfo.xml
    '';
  }
