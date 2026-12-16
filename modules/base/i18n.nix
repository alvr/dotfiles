{ self, ... }:
{
  flake.modules.nixos.base =
    { config, lib, ... }:
    let
      locale = self.consts.locale;
    in
    {
      time.timeZone = locale.timeZone;

      i18n.defaultLocale = locale.defaultLocale;
      i18n.extraLocaleSettings = lib.genAttrs [
        "LC_ADDRESS"
        "LC_IDENTIFICATION"
        "LC_MEASUREMENT"
        "LC_MONETARY"
        "LC_NAME"
        "LC_NUMERIC"
        "LC_PAPER"
        "LC_TELEPHONE"
        "LC_TIME"
      ] (_: locale.defaultLocale);

      services.xserver.xkb = lib.mkIf (self.lib.isDesktop config) {
        layout = locale.keyMap;
        variant = "";
      };

      console.keyMap = locale.keyMap;
    };
}
