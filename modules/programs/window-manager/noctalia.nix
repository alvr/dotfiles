{ inputs, ... }:
{
  flake.modules = {
    nixos.noctalia = { pkgs, ... }: {
      imports = [ inputs.noctalia.nixosModules.default ];

      nix.settings = {
        extra-substituters = [ "https://noctalia.cachix.org" ];
        extra-trusted-public-keys = [
          "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
        ];
      };

      programs.noctalia = {
        enable = true;
        recommendedServices.enable = true;
      };

      security.polkit.enable = true;

      # Runtime dependencies for official plugins (see homeManager.noctalia):
      # - screen_recorder → gpu-screen-recorder
      # - video wallpaper (mpvpaper) → mpvpaper (pulls mpv)
      # - wallpaper_depth first-time setup → python3 + uv
      environment.systemPackages = with pkgs; [
        gpu-screen-recorder
        mpvpaper
        python3
        uv
      ];
    };

    homeManager.noctalia = { config, pkgs, ... }: {
      imports = [ inputs.noctalia.homeModules.default ];

      programs.noctalia = {
        enable = true;
        systemd.enable = true;

        settings = {
          backdrop.enabled = true;

          bar = {
            order = [ "Banner" ];

            Banner = {
              start = [
                "bar"
                "workspaces"
                "mail"
              ];

              end = [
                "media"
                "tray"
                "notifications"
                "network"
                "volume"
                "ampere"
                "control-center"
                "session"
              ];
            };
          };

          widget = {
            ampere.type = "crian/ampere:bar";
            bar.type = "noctalia/umbriel-companion:bar";
            mail.type = "mdj2812/thunderbird-companion:mail";
          };

          calendar = {
            enabled = true;
            account.personal_google.type = "google";
          };

          control_center.sidebar = "full";

          dock = {
            active_monitor_only = true;
            enabled = true;
            reserve_space = false;
            show_dots = true;
            smart_auto_hide = true;
          };

          idle = {
            behavior_order = [
              "lock"
              "screen-off"
              "lock-and-suspend"
            ];

            behavior = {
              lock = {
                action = "lock";
                timeout = 300.0;
              };

              screen-off = {
                action = "screen_off";
                timeout = 330.0;
              };

              lock-and-suspend = {
                action = "lock_and_suspend";
                timeout = 600.0;
              };
            };
          };

          location.auto_locate = true;

          lockscreen_widgets = {
            enabled = true;

            widget = {
              "lockscreen-login-box@WL-1" = {
                type = "login_box";
                output = "WL-1";
                cx = 1128.0;
                cy = 1204.0;
                box_width = 810.0;
                box_height = 196.0;
                placement_width = 2256.0;
                placement_height = 1386.0;
              };

              "lockscreen-login-box@HDMI-A-1" = {
                type = "login_box";
                output = "HDMI-A-1";
                cx = 960.0;
                cy = 898.0;
                box_width = 810.0;
                box_height = 196.0;
                placement_width = 1920.0;
                placement_height = 1080.0;
              };

              "lockscreen-login-box@DP-3" = {
                type = "login_box";
                output = "DP-3";
                cx = 1280.0;
                cy = 1258.0;
                box_width = 810.0;
                box_height = 196.0;
                placement_width = 2560.0;
                placement_height = 1440.0;
              };

              widget_order = [
                "lockscreen-login-box@WL-1"
                "lockscreen-login-box@HDMI-A-1"
                "lockscreen-login-box@DP-3"
              ];
            };
          };

          nightlight = {
            enabled = true;
            temperature_night = 4200;
          };

          plugins.enabled = [
            "barrulus/umbriel-shaders"
            "crian/ampere"
            "mdj2812/thunderbird-companion"
            "noctalia/bitwarden"
            "noctalia/mpvpaper"
            "noctalia/screen_recorder"
            "noctalia/timer"
            "noctalia/umbriel-companion"
            "noctalia/wallhaven"
            "noctalia/wallpaper_depth"
          ];

          plugin_settings = {
            "noctalia/umbriel-companion".panel_layer = "overlay";
            "mdj2812/thunderbird-companion".thunderbird_command = "betterbird";
          };

          shell = {
            font_family = config.stylix.fonts.sansSerif.name;

            avatar_path = "${pkgs.fetchurl {
              url = "https://alvr.dev/images/alvr.webp";
              hash = "sha256-9AiJnPFu5Zlu8E1upLHCRGanPmbQJCYnQILIRo0AHi8=";
            }}";

            greeter_sync.auto_sync = true;
            polkit_agent = true;
            screen_time_enabled = true;
            umbriel_overview_type_to_launch_enabled = true;

            launcher = {
              app_grid = true;
              compact = true;
            };

            screenshot = {
              annotate = true;
              confirm_region = true;
            };
          };

          theme = {
            mode = "dark";
            source = "wallpaper";
            wallpaper_scheme = "soft";

            templates = {
              builtin_ids = [
                "btop"
                "gtk3"
                "gtk4"
                "ghostty"
                "kcolorscheme"
                "luciole"
                "qt"
                "umbriel"
              ];

              community_ids = [
                "betterbird"
                "brave-origin"
                "chromium-based"
                "cosmic"
                "discord"
                "eza"
                "fzf"
                "herdr-app"
                "herdr"
                "heroiclauncher"
                "neovim"
                "obsidian"
                "opencode"
                "pi-agent"
                "spotifast"
                "steam"
                "telegram"
                "vicinae"
                "vscode"
                "yazi"
                "zapfast"
                "zed"
                "zen-browser"
              ];
            };
          };

          wallpaper = {
            directory = "${inputs.wallpapers}";
            transition_on_startup = true;
            automation.enabled = true;
          };
        };
      };
    };
  };
}
