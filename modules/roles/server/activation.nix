{
  flake.modules.nixos.server = {
    systemd.tmpfiles.rules = [
      "d /run/private 0700 - - -"
    ];

    # impermanence's createPersistentStorageDirs snippet syncs the mode of
    # /var/lib/private from the persisted source directory, which defaults to
    # 0755. systemd requires the parent of a DynamicUser StateDirectory to be
    # exactly root:root 0700 and refuses anything more permissive.
    system.activationScripts.fixPrivateDirsMode = {
      deps = [ "persist-files" ];
      text = ''
        for dir in /var/lib/private /var/log/private /var/cache/private /run/private; do
          [ -d "$dir" ] && chmod 0700 "$dir"
        done
      '';
    };
  };
}
 