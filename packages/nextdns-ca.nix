{
  coreutils,
  fetchurl,
  openssl,
  runCommandLocal,
}:
runCommandLocal "nextdns-ca" { } ''
  mkdir -p $out/share/nextdns
  cp ${
    fetchurl {
      url = "https://nextdns.io/ca";
      hash = "sha256-yl+2q4H/a8SLGv4Mt+g8+03uy9ihZxACbsj3uCTog34=";
    }
  } $out/share/nextdns/ca.pem
  printf '{"CACertificates":["%s"]}\n' "$(
    ${openssl}/bin/openssl x509 -in $out/share/nextdns/ca.pem -outform DER |
      ${coreutils}/bin/base64 -w0
  )" > $out/share/nextdns/chromium-policy.json
''
