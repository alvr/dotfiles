{
  flake.modules.nixos.audio =
    { pkgs, ... }:
    let
      audioSplit = pkgs.writeShellScriptBin "audio-split-front-rear" ''
        set -e

        export LC_ALL=C
        VIRTUAL=headset_front

        for _ in $(seq 1 30); do
          PHYSICAL=$(pactl list sinks short | awk '$2 ~ /\.analog-stereo$/ {print $2; exit}')
          [ -n "$PHYSICAL" ] && break
          sleep 1
        done

        [ -n "$PHYSICAL" ] || exit 1

        pactl list sinks short | awk -v v="$VIRTUAL" '$2 == v {f=1} END {exit !f}' || \
          pactl load-module module-remap-sink \
            sink_name="$VIRTUAL" \
            master="$PHYSICAL" \
            sink_properties=device.description=Headset \
            channels=2 \
            master_channel_map=front-left,front-right \
            channel_map=front-left,front-right \
            remix=no

        CARD=$(pactl list sinks | awk -v s="$PHYSICAL" '
          $1 == "Name:" && $2 == s { found = 1; next }
          found && $1 == "alsa.card" { gsub(/[^0-9]/, "", $3); print $3; exit }
        ')
        [ -n "$CARD" ] && amixer -c "$CARD" sset "Auto-Mute Mode" Disabled >/dev/null || true

        active_port() {
          pactl list sinks | awk -v s="$PHYSICAL" '
            $1 == "Name:" && $2 == s { found = 1; next }
            found && $1 == "Active" && $2 == "Port:" { print $3; exit }
          '
        }

        sync() {
          case "$(pactl get-default-sink)" in
            "$VIRTUAL") PORT=analog-output-headphones ;;
            "$PHYSICAL") PORT=analog-output-lineout ;;
            *) return ;;
          esac

          [ "$(active_port)" = "$PORT" ] || pactl set-sink-port "$PHYSICAL" "$PORT"
        }

        sync
        pactl subscribe | while read -r event; do
          case "$event" in
            *"on server"*|*"on sink "*) sync ;;
          esac
        done
      '';

      # WirePlumber does not retry a sink that failed with EBUSY during boot.
      audioHdmiFix = pkgs.writeShellScriptBin "audio-hdmi-fix" ''
        export LC_ALL=C

        # Cards with an active HDMI/DP profile and an available HDMI/DP port.
        cards() {
          pactl list cards | awk '
            /^Card / { card = ""; prof = ""; avail = 0 }
            $1 == "Name:" { card = $2 }
            $1 == "Active" && $2 == "Profile:" && $3 ~ /^output:hdmi/ { prof = $3 }
            /^[ \t]*hdmi-output-[0-9]+:/ && /available\)$/ { avail = 1 }
            /^$/ && card && prof && avail { print card, prof; card = "" }
            END { if (card && prof && avail) print card, prof }
          '
        }

        for _ in $(seq 1 10); do
          missing=0
          while read -r card prof; do
            [ -n "$card" ] || continue
            pactl list short sinks | grep -qF "alsa_output.''${card#alsa_card.}" && continue
            echo "rebuilding $card ($prof)"
            pactl set-card-profile "$card" off
            sleep 1
            pactl set-card-profile "$card" "$prof"
            missing=1
          done < <(cards)
          [ "$missing" = 0 ] && exit 0
          sleep 2
        done
      '';
    in
    {
      environment.systemPackages = with pkgs; [
        pavucontrol
        pulseaudio
      ];

      security.rtkit.enable = true;

      services.pipewire = {
        enable = true;
        alsa.enable = true;
        alsa.support32Bit = true;
        pulse.enable = true;
        wireplumber.enable = true;
      };

      systemd.user.services.audio-hdmi-fix = {
        description = "Rebuild HDMI sink missed by WirePlumber at boot";
        wantedBy = [ "graphical-session.target" ];
        after = [
          "graphical-session.target"
          "pipewire-pulse.service"
        ];
        path = with pkgs; [
          coreutils
          gawk
          gnugrep
          pulseaudio
        ];
        serviceConfig = {
          Type = "oneshot";
          ExecStart = "${audioHdmiFix}/bin/audio-hdmi-fix";
        };
      };

      systemd.user.services.audio-split-front-rear = {
        description = "Separate front headphones and rear speakers";
        after = [
          "pipewire-pulse.service"
          "wireplumber.service"
        ];
        wantedBy = [ "default.target" ];

        path = with pkgs; [
          alsa-utils
          coreutils
          gawk
          pulseaudio
        ];

        serviceConfig = {
          ExecStart = "${audioSplit}/bin/audio-split-front-rear";
          Restart = "always";
          RestartSec = 2;
        };
      };
    };
}
