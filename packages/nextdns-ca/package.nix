{
  coreutils,
  fetchurl,
  openssl,
  runCommandLocal,
}:
let
  pname = "nextdns-ca";
  version = "unstable";
  src = fetchurl {
    url = "https://nextdns.io/ca";
    hash = "sha256-yl+2q4H/a8SLGv4Mt+g8+03uy9ihZxACbsj3uCTog34=";
  };
  passthru.updateScript = ./update.sh;
in
runCommandLocal pname
  {
    inherit
      pname
      version
      src
      passthru
      ;
  }
  ''
    mkdir -p $out/share/nextdns
    cp ${src} $out/share/nextdns/ca.pem
    printf '{"CACertificates":["%s"]}\n' "$(
      ${openssl}/bin/openssl x509 -in $out/share/nextdns/ca.pem -outform DER |
        ${coreutils}/bin/base64 -w0
    )" > $out/share/nextdns/chromium-policy.json
  ''
