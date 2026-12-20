{
  flake.modules.homeManager.nimbra = { pkgs, ... }: {
    home.packages = [ pkgs.nimbra ];

    xdg.mimeApps.defaultApplications = {
      "x-scheme-handler/mailto" = "com.riangle.nimbra.desktop";
      "x-scheme-handler/nimbra" = "com.riangle.nimbra.desktop";
      "message/rfc822" = "com.riangle.nimbra.desktop";
    };
  };
}
