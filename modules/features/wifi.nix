{ inputs, self, ... }:
{
  flake.modules.nixos.wifi =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      network = config.dot.host.network;

      connections = {
        home = {
          uuid = "bed12b7e-b230-4f68-870d-8ab0cf89eb26";
          autoconnect-priority = 10;
          inherit (network.wifi) ipv4;
        };
      };

      primary = lib.head (
        lib.sort (a: b: connections.${a}.autoconnect-priority > connections.${b}.autoconnect-priority) (
          lib.attrNames connections
        )
      );

      profile = name: conn: {
        connection = {
          inherit (conn) autoconnect-priority uuid;

          id = name;
          type = "wifi";
          autoconnect = true;
          autoconnect-retries = 0;
        };
        ipv4 = self.lib.mkIpv4 network.gateway conn.ipv4;
        ipv6 = {
          addr-gen-mode = "default";
          method = "auto";
        };
        wifi = {
          mode = "infrastructure";
          ssid = config.sops.placeholder."wifi/${name}/ssid";
        };
        wifi-security = {
          key-mgmt = "wpa-psk";
          psk = config.sops.placeholder."wifi/${name}/psk";
        };
      };

      secret = {
        sopsFile = "${inputs.secrets}/common/wifi.yaml";
        mode = "0400";
      };
    in
    {
      networking.networkmanager.wifi.backend = "wpa_supplicant";

      sops.secrets = lib.concatMapAttrs (name: _: {
        "wifi/${name}/ssid" = secret;
        "wifi/${name}/psk" = secret;
      }) connections;

      sops.templates = lib.concatMapAttrs (name: conn: {
        "${name}.nmconnection" = {
          path = "/etc/NetworkManager/system-connections/${name}.nmconnection";
          mode = "0600";
          restartUnits = [ "NetworkManager.service" ];
          content = lib.generators.toINI { } (profile name conn);
        };
      }) connections;

      systemd.services.wifi-up = lib.mkIf (connections != { }) {
        description = "Bring up the declarative wifi connection";
        wantedBy = [
          "multi-user.target"
          "network-online.target"
        ];
        before = [
          "network-online.target"
          "NetworkManager-wait-online.service"
        ];
        wants = [
          "NetworkManager.service"
          "iwd.service"
        ];
        after = [
          "NetworkManager.service"
          "iwd.service"
          "sops-install-secrets.service"
        ];
        path = [ pkgs.coreutils ];
        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = true;
          TimeoutStartSec = 240;
        };
        script = ''
          # sops writes the keyfile while NetworkManager may already be reading
          # it, so make NM re-read /etc/NetworkManager/system-connections before
          # activating; otherwise it can hold a copy without the psk.
          ${pkgs.networkmanager}/bin/nmcli connection reload

          ${pkgs.networkmanager}/bin/nmcli -g STATE general status \
            | ${pkgs.gnugrep}/bin/grep -qi '^connected' \
            && exit 0

          for _ in 1 2 3 4 5 6; do
            ${pkgs.networkmanager}/bin/nmcli --wait 20 connection up ${primary} && exit 0
            sleep 5
          done

          exit 1
        '';
      };
    };
}
