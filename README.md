# ❄️ Nix dotfiles

Declarative NixOS and Home Manager configuration for my machines, built as a single flake.

## What's inside

- **tack pins** — `.tack/pins.toml` declares inputs and `.tack/pins.lock.json` locks them; `tack look`/`update`/`dedup` manage inputs, and input groups follow one nixpkgs unless a pin opts out.
- **Flake-parts + import-tree** — discovers `modules/`, declaring reusable `flake.modules.<class>.<name>` fragments, host outputs, libraries, and per-system tools; explicit imports decide which run on a host.
- **One file per concept** — co-locates `nixos`, `darwin`, and `homeManager` fragments where applicable.
- **Roles** — `desktop` and `server` bundle baseline modules, features, and programs.
- **`dot.host` options** — host name, network, state version, and user identity declared once in `modules/hosts/options.nix` and consumed system-wide.
- **sops-nix with age** — per-host, shared, and per-user secrets decrypted at activation.
- **disko** — `tmpfs` root with `impermanence` and `mergerfs` on the server; `btrfs` subvolumes with `snapper` on the desktop.
- **deploy-rs** — remote, build-on-target deployments for server hosts.

## Architecture & Topology

```
flake.nix (tack pins + flake-parts)
  └── import-tree ./modules
        ├── modules/hosts/options.nix   ──► defines options.dot.host.{name,system,network,state,user}
        ├── modules/base/               ──► flake.modules.{nixos,darwin,homeManager}.base
        ├── modules/features/           ──► opt-in capabilities (audio, bootvine, oo7, sops, theming, wifi, …)
        ├── modules/programs/<category> ──► co-located NixOS + Darwin + Home Manager program modules
        ├── modules/services/<category> ──► self-hosted server workloads (nginx, cloudflared, jellyfin, …)
        ├── modules/roles/{desktop,server}
        │     ├── imports base + archetype features + core program categories
        │     └── wires both NixOS system modules and Home Manager user modules
        └── modules/hosts/nixos/<host>
              ├── sets dot.host metadata + self.diskoConfigurations.<host>
              ├── imports role (desktop or server) + host-specific features/programs/services
              └── exports flake.nixosConfigurations.<host> (+ flake.deploy.nodes.<host>)
```

Per-system tooling targets `aarch64-darwin`, `aarch64-linux`, and `x86_64-linux`; both host configurations are NixOS on `x86_64-linux`. Local packages are exposed through `pkgs-by-name`, which filters each system's `packages` output by `meta.platforms` while keeping all packages in `legacyPackages`.

### Component relationships

| Layer | Path | Responsibility & Wiring |
| --- | --- | --- |
| **Entrypoint** | `flake.nix`, `.tack/`, `modules/flake-parts.nix`, `modules/flake-options.nix` | Loads pinned inputs from `.tack` (`import ./.tack`) and invokes `flake-parts.lib.mkFlake` with `inputs.import-tree ./modules`; declares flake-level `darwinConfigurations`, `deploy`, `lib`, and `consts` options. |
| **Host Schema (`dot.host`)** | `modules/hosts/options.nix` | Declares `options.dot.host` (`name`, `system`, `role`, `network`, `state`, `user`) across `nixos.base`, `darwin.base`, and `homeManager.base`. Populated once per host and read as `config.dot.host.*` everywhere else. |
| **Base (`base`)** | `modules/base/`, `modules/hosts/users.nix` | Shared system and user foundation (`boot`, `determinate`, `home-manager`, `i18n`, `networking`, `nix`, `nixpkgs`, `security`, `state-version`, `vm`) plus system/user identity wiring. Imported by every role. |
| **Features (`features`)** | `modules/features/` | Opt-in system/user capabilities (`audio`, `bluetooth`, `bootvine`, `deployable`, `fail2ban`, `impermanence`, `nextdns`, `oo7`, `openssh`, `podman`, `printing`, `sops`, `theming`, `wifi`). |
| **Programs (`programs`)** | `modules/programs/<category>/` | One file per application, co-locating `nixos`, `darwin`, and `homeManager` blocks, plus a `<category>/default.nix` aggregator so hosts and roles can import either a full category or a single program. |
| **Services (`services`)** | `modules/services/<category>/` | Self-hosted NixOS modules grouped by domain; wired into server hosts and parameterized via `config.dot.host.network.domain` and `sops-nix` secrets. |
| **Roles (`roles`)** | `modules/roles/{desktop,server}/` | Composes `base`, archetype features, and default program sets for both `flake.modules.nixos.<role>` and `flake.modules.homeManager.<role>`, plus server assertions, activation notifications, and auto-upgrade policies. |
| **Hosts (`hosts`)** | `modules/hosts/nixos/<host>/` | Binds a role, a `disko` layout, `dot.host` settings, hardware/filesystem specifics, and host-only modules into `flake.nixosConfigurations.<host>`. |

Host metadata lives in `configuration.nix`; `homeManager.base` copies `osConfig.dot.host` into the user configuration, and each host attaches its matching Home Manager role. Host files (`boot.nix`, `filesystem.nix`, `hardware.nix`) merge into the same named module via flake-parts. Service modules are selected in `apeiron/default.nix`.

The `deployable` feature adds configurations to `flake.deploy.nodes`, deriving the address and key-only root SSH settings from `dot.host` (`dot.host.network.ssh.port`), with a remote-build `system` profile (`server` group) and a local-build `bootstrap` profile (`bootstrap` group). The server role asserts a domain, SSH keys, and a static IPv4 address.

AI tooling shares one definition across harnesses (`modules/programs/ai/`): `mcp.nix` declares MCP servers once via Home Manager's `programs.mcp` registry — `astro`, `deepwiki`, `kotlinlang`, `context7`, `nixos`, `filesystem`, `markitdown`, `graphify`, `git`, `github`, and `fetch` — consumed by OpenCode, Pi (`pi-mcp-adapter` and generated `~/.config/mcp/mcp.json`), and Zed (`enableMcpIntegration`). `consts.nix` holds flake-wide constants (shared skill sources, harness plugins, caches, identity, locale). `skills.nix` builds the selected `skills-*` inputs with `agent-skills-nix` and installs them under `~/.agents/skills/`, flattened to one symlink per skill, including the Graphify skill from `pkgs.graphify.src`. Graphify is installed by `graphify.nix`, its OpenCode plugin by `opencode.nix`, and its Pi extension by `pi.nix`. Plugins come from the pinned `skills-*` inputs via `programs.pi-coding-agent.settings.packages` in `pi.nix` and `programs.opencode.settings.plugins` in `opencode.nix`; plugin-owned skills stay with their plugins.

## Hosts

| Host | Role | System | Boot & Storage | Description |
| --- | --- | --- | --- | --- |
| `apeiron` | `server` | `x86_64-linux` | `systemd-boot` (`cachyos-server`), `disko` `tmpfs` `/` + `impermanence` + dual-NVMe LVM (`mergerfs` `/data`) | Self-hosted services across automation, networking, databases, development, media, monitoring, productivity, and security. Deployed remotely with `deploy-rs`. |
| `leviathan` | `desktop` | `x86_64-linux` | `limine` (`cachyos-lto-znver4`), `disko` `btrfs` subvolumes + `snapper` snapshots + ext4 `/mnt/Juegos` | Daily driver workstation: Umbriel/Noctalia Wayland desktop, gaming, AI, development tooling, and CLI environment. |

`nix-darwin` module scaffolding exists across `modules/`, and an `installer` ISO configuration lives under `modules/hosts/nixos/installer/`.

### `apeiron` (Server)

Defined in `modules/hosts/nixos/apeiron/` (`default.nix`, `configuration.nix`, `disko-config.nix`, `filesystem.nix`, `boot.nix`, `hardware.nix`, `jellyfin-apeiron.nix`).

- **Inherited from `server` role (`modules/roles/server/`)**:
  - **NixOS**: `base`, `bootvine`, `deployable`, `fail2ban`, `impermanence`, `nextdns`, `openssh`, `sops`, `cli`, plus unattended `auto-upgrade` (reboot allowed in the 03:00–05:00 window), `activation`, and `upgrade-notify` units
  - **Home Manager**: `base`, `impermanence`, `sops`, `cli`, `direnv`, `git`
- **Theming**: CLI programs keep terminal ANSI colors.
- **Host-specific features**: `podman`, `wifi`
- **Storage & deployment**: dual-NVMe LVM, an 8 GiB `tmpfs` root, Btrfs `/nix`, ext4 `/nix/persist`, and ext4 storage volumes pooled at `/data` with `mergerfs`. `/etc/nixos` is a read-only bind mount of `/nix/persist/dotfiles`; `dot.host.network.ssh.port` is `1311`. Uses `deploy-rs` (`system` or `bootstrap` profile).
- **Hardware**: AMD CPU and AMD graphics; host-specific Jellyfin acceleration settings live in `jellyfin-apeiron.nix`.
- **Self-hosted services (`modules/services/`)**:
  - **Automation**: `home-assistant`
  - **Core**: `cloudflared`, `duckdns`, `nginx`, `restic`, `tailscale`
  - **Databases**: `couchdb`, `postgresql`
  - **Development**: `forgejo`, `wakapi`
  - **Media**: `bazarr`, `bookorbit`, `flaresolverr`, `jackett`, `jellyfin` (+ `jellyfin-apeiron`), `radarr`, `rtorrent`, `seerr`, `sonarr`
  - **Monitoring**: `grafana`, `prometheus`, `umami`, `uptime-kuma`
  - **Productivity**: `actual-budget`, `miniflux`, `nextcloud`, `papra`, `readeck`
  - **Security**: `pocket-id`, `vaultwarden`

### `leviathan` (Desktop)

Defined in `modules/hosts/nixos/leviathan/` (`default.nix`, `configuration.nix`, `disko-config.nix`, `filesystem.nix`, `boot.nix`, `hardware.nix`, `vm.nix`).

- **Inherited from `desktop` role (`modules/roles/desktop/`)**:
  - **NixOS baseline & features**: `base`, `audio`, `bluetooth`, `bootvine`, `nextdns`, `oo7`, `printing`, `sops`, `theming` (Stylix `autoEnable = false`)
  - **Shared program categories (NixOS + Home Manager)**: `cli`, `gaming`, `productivity`, `window-manager`
  - **System-only program categories**: `hardware`, `vpn`
  - **Home Manager baseline, features & categories**: `base`, `sops`, `theming`, plus `ai`, `development`, `messaging` and the shared categories
- **Host-specific features**: `wifi`; host-specific programs: `archisteamfarm`.
- **NextDNS CA**: the pinned NextDNS root CA from `packages/nextdns-ca/package.nix` is trusted by Brave (`CACertificates`) and Zen (Firefox `Certificates.Install`).
- **Theming**: Noctalia drives desktop theming; `theming` wires Stylix (`autoEnable = false`) to style Home Manager-managed configs (`limine`, `starship`, `lazygit`, `jjui`, `mpv`, `ncspot`) and pushes the Stylix fonts into fontconfig, GTK and `kdeglobals`.
- **Credentials**: `oo7` provides a PAM-unlocked `org.freedesktop.secrets` keyring (`login` and `greetd`) for `bitwarden-desktop`, Noctalia, and `gitFull` (`libsecret`); `rbw` (using `pinentry-qt`) and `bitwarden-desktop` authenticate to `https://vault.alvr.dev` over OIDC SSO (`SSO_ONLY = true`).
- **Mail**: Nimbra (`packages/nimbra/package.nix`) packages the official release binaries (AppImage on Linux, DMG on macOS) and handles `mailto:`, `nimbra:` and `message/rfc822` (`.eml`); Umbriel places `com.riangle.nimbra` on the Messaging workspace.
- **Storage & deployment**: dual-NVMe — Btrfs subvolumes on the system disk, ext4 `/mnt/Juegos` on the games disk — root/home Snapper snapshots, monthly Btrfs scrubbing, additional ext4 data mounts; rebuilt locally with `just apply`.
- **Hardware**: AMD CPU and NVIDIA open driver (`nvidia_cachyos`).
- **Enabled programs (`modules/programs/`, combined system/user inventory)**:
  - **Window Manager (`window-manager`)**: `umbriel`, `noctalia`, `noctalia-greeter`, `vicinae`, `file-manager` (Luciole, PhotoQt)
  - **CLI (`cli`)**: `fish`, `starship`, `yazi`, `zoxide`, `fzf`, `ripgrep`, `fd`, `eza`, `bat`, `delta`, `btop`
  - **Development (`development`)**: `git`, `jujutsu`, `gh`, `direnv`, `nvchad`, `zed`, `vscodium`, `jetbrains-toolbox`, `jadx`, `android-studio`
  - **AI (`ai`)**: `opencode` (system + HM), `pi` and `herdr`, plus the shared `ai-mcp`/`ai-skills` Home Manager modules
  - **Productivity (`productivity`)**: `ghostty`, `zen-browser`, `brave-browser`, `obsidian`, `bitwarden`, `nimbra`, `mpv`, `music`, `transmission`, `nextcloud-client`, `obs-studio`, `x-craft`, `autofirma`
  - **Gaming (`gaming`)**: `steam`, `gaming-clients`, `wine` (WoW64, Wayland), `amethyst`, `azahar`, `ryubing`, `hytale`, `coolercontrol`, `goverlay`, `openrgb`
  - **Messaging (`messaging`)**: `equibop` (Discord client), `telegram`, `whatsapp`
  - **Hardware (`hardware`)**: `fwupd`, `openlogi`
  - **VPN (`vpn`)**: `cloudflare-warp`, `tailscale-client`

## Repository layout

```
.
├── flake.nix            # tack pins + flake-parts entry point
├── .tack/
│   ├── pins.toml        # declared inputs
│   ├── pins.lock.json   # locked inputs
│   └── default.nix      # tack resolver, `import ./.tack`
├── modules/
│   ├── flake-parts.nix  # flake-parts modules, systems, and perSystem pkgs
│   ├── flake-options.nix # flake-level darwinConfigurations, deploy, and lib options
│   ├── consts.nix       # flake-wide constants (identity, locale, caches, AI sources)
│   ├── base/            # shared NixOS, nix-darwin, and Home Manager baseline
│   ├── features/        # opt-in system features (audio, bluetooth, wifi, sops, …)
│   ├── hosts/
│   │   ├── checks.nix   # host evaluation checks and vm-config assertions
│   │   ├── options.nix  # shared dot.host schema
│   │   ├── users.nix    # system/user identity wiring
│   │   └── nixos/
│   │       ├── apeiron/ # server composition, disks, hardware, Jellyfin overrides
│   │       ├── leviathan/ # desktop composition, disks, hardware, VM overrides
│   │       └── installer/ # ISO, install-host script, and verification script
│   ├── lib/             # helper functions (cloudflare, git, impermanence, networking, roles, servarr)
│   ├── programs/        # program configuration, one file per program
│   │   ├── ai/          # OpenCode, Pi, Herdr + shared MCP servers and agent skills
│   │   ├── cli/         # Fish, Starship, Yazi, Zoxide, Fzf, Ripgrep, Bat, Btop, …
│   │   ├── development/ # Git, Jujutsu, NvChad, Zed, VSCodium, JetBrains Toolbox, …
│   │   ├── gaming/      # Steam, emulators, CoolerControl, OpenRGB
│   │   ├── hardware/    # fwupd and Logitech device tooling
│   │   ├── messaging/   # Equibop, Telegram, and WhatsApp
│   │   ├── productivity/ # desktop applications and user integrations
│   │   ├── vpn/         # Cloudflare WARP and Tailscale client
│   │   └── window-manager/ # Umbriel, Noctalia, Vicinae, file-manager
│   ├── roles/
│   │   ├── desktop/     # shared and system-only desktop bundles
│   │   └── server/      # server baseline, assertions, upgrades, notifications
│   ├── services/
│   │   ├── automation/
│   │   ├── core/
│   │   ├── databases/
│   │   ├── development/
│   │   ├── media/
│   │   ├── monitoring/
│   │   ├── productivity/
│   │   └── security/
│   └── tools/           # disko, pkgs-by-name, schemas, treefmt
│       └── shells/      # dev-nix, dev-android, dev-rust, dev-python and dev-js shells
├── packages/            # pkgs-by-name input: local packages (audio-sink-cycle, caupain, graphify-mcp, graphify-opencode-plugin, nextdns-ca, nimbra)
├── secrets/             # sops-encrypted secrets (tack `fetch` pin)
│   ├── apeiron/
│   │   └── services/    # service-specific encrypted files
│   ├── common/
│   ├── leviathan/
│   └── users/
│       └── alvr/
├── wallpapers/          # desktop wallpapers (tack `fetch` pin)
├── .sops.yaml           # sops age key recipients and creation rules
└── .justfile            # day-to-day commands
```

## Requirements

- Nix with flakes enabled
- `just`
- An age private key that can decrypt `secrets/` (for switching or deploying)
- [direnv](https://direnv.net/) (optional; `.envrc` provided)

The repository provides five independent devenv shells:

| Shell | Provides |
| --- | --- |
| `dev-nix` | `just`, `sops`, `statix`, `deploy-rs`, `tack`, `nixd` LSP, and `deadnix`/`flake-checker`/`nixfmt`/`statix` git hooks |
| `dev-android` | Android SDK/build tools, Android emulator and API 37.2 `google_apis_ps16k` x86_64 system image, Gradle 9, Kotlin, Zulu JDK 25, Caupain, Java/Kotlin LSPs |
| `dev-rust` | Rust (`rustc`, `cargo`, `clippy`, `rustfmt`, `rust-analyzer`) |
| `dev-python` | Python 3, `uv`, pyright |
| `dev-js` | JavaScript/TypeScript with `bun`, `tsc`, the TypeScript language server, `oxfmt`, and `oxlint` |

```sh
direnv allow          # or: nix develop .#dev-nix
nix develop .#dev-android
nix develop .#dev-rust
nix develop .#dev-python
nix develop .#dev-js
```

AVDs for `dev-android` are created manually under `~/.android/avd`:

```sh
avdmanager create avd -n pixel_10_pro_xl -k "system-images;android-37.2;google_apis_ps16k;x86_64" -d pixel_10_pro_xl
avdmanager create avd -n pixel_10_pro_fold -k "system-images;android-37.2;google_apis_ps16k;x86_64" -d pixel_10_pro_fold
```

## Usage

| Command | Description |
| --- | --- |
| `just` / `just default` | List available recipes (`just --list`) |
| `just apply` | Apply configuration on current host |
| `just apply-boot` | Apply configuration on current host, activated on boot |
| `just apply-dry` | Dry test configuration on current host |
| `just apply-rollback` | Rollback to previous configuration on current host |
| `just deploy groups='server'` | Deploy configuration to {{ groups }} (built on remote host) |
| `just deploy-boot groups='server'` | Deploy configuration to {{ groups }} (built on remote host, activated on boot) |
| `just deploy-bootstrap groups='bootstrap'` | Deploy configuration to {{ groups }} (built on current host) |
| `just deploy-dry groups='server'` | Dry test {{ groups }} configuration (built on remote host) |
| `just build-installer` | Build the NixOS installer ISO image |
| `just build-vm host` | Build {{ host }} as a VM (run it with result-vm-{{ host }}/bin/run-{{ host }}-vm) |
| `just generations` | List generations of the system profile |
| `just generations-switch version` | Switch to a specific generation of the system profile |
| `just gc` | Run garbage collection on the Nix store |
| `just repair` | Repair the Nix store |
| `just up [group]` | Update pinned inputs (all, or one tack group) |
| `just up-pkgs` | Update local packages in `packages/` by running their update scripts |
| `just pins [group]` | Show pinned inputs, revisions and follows (all, or one tack group) |
| `just sops-rotate` | Rotate Sops keys |
| `just sops-update` | Update Sops keys |
| `just sops-check` | Verify that all encrypted files can be decrypted |
| `just fetch branch='main'` | Fetch the latest changes from the remote repository |
| `just fmt` | Format the Nix code |

Arguments are positional (`just deploy bootstrap`, `just build-vm leviathan`, `just generations-switch 42`). `just fmt` also runs `nix flake check --no-build` and `statix check`; `generations-switch` selects the next-boot generation; deployment recipes pass `--skip-checks`.

Targets can also be referenced directly as `.#leviathan` or `.#apeiron` (e.g. `nixos-rebuild switch --flake .#leviathan`).

> [!CAUTION]
> `just fetch` runs `git reset --hard` and recreates the selected branch from `origin`, discarding tracked local changes. `just gc` deletes old generations and store paths, reducing rollback options.

> [!WARNING]
> Deployment and activation require the host's age key. On a machine without it, `just apply` will fail when sops tries to decrypt secrets.

## Installing a new host

See [INSTALL.md](INSTALL.md) for the full guide (host creation, age keys, secrets, disk verification, install, post-boot checks). Quick version — build and boot the installer ISO, then run the interactive `install-host` tool from inside the installer:

```sh
just build-installer
# Write result-iso/*.iso to a USB and boot the target

# On the installer:
sudo install-host
```

`install-host` will:

1. Prompt for the host to install (from `flake.nixosConfigurations`, excluding `installer`)
2. Prompt for and verify the user age key (`&user-<user>`) and host age key (`&host-<host>`) against `.sops.yaml`, and verify decryption of `secrets/users/<user>`, `secrets/common`, and `secrets/<host>`
3. Verify that the configured disks exist and that the host configuration evaluates, display those disks, and require the host name as explicit erase confirmation
4. Wipe and partition the disks declared in the host's disko layout
5. Install the verified host/user keys (using persistent storage where required), copy the flake to the target's configured location, and run `nixos-install` from that copy

For a non-destructive key/decryption check, run `install-host --verify-only <host>` in the installer. The ISO has wireless disabled and password-enabled root SSH access; use a trusted installation network.

> [!CAUTION]
> The installer **erases every disk declared in the selected host's disko configuration**. These are machine-specific `/dev/disk/by-id/` paths; update and verify them before confirming. Additional filesystem mounts are separate from the disko layout.
>
> Add the age public keys to `.sops.yaml` and re-encrypt secrets with `just sops-update` before installing if they are new.

## Secrets

Secrets live in `secrets/` and are encrypted with [sops-nix](https://github.com/Mic92/sops-nix) and age:

- Host secrets: `secrets/<host>/`
- Shared secrets: `secrets/common/`
- User secrets: `secrets/users/<user>/` (Home Manager)

NixOS host keys are read from `/nix/secret/age-keys.txt` at activation; the user key is read from `~/.config/sops/age/keys.txt`. The installer verifies and places both keys, and impermanence preserves the user key on the server.

`.sops.yaml` grants shared secrets to both host recipients, host-specific secrets only to that host, and `secrets/users/alvr/` only to the user recipient. Service-specific files live under `secrets/apeiron/services/`; files include encrypted YAML, environment, and tunnel files.

> [!IMPORTANT]
> Never commit private age keys or plaintext secrets. Commit only encrypted secret files; `.sops.yaml` contains public recipients and creation rules.

## Development

```sh
nix fmt # nixfmt via treefmt
nix flake check --no-build
statix check
```

The `dev-nix` shell installs a [prek](https://github.com/j178/prek) pre-commit hook with the `deadnix`, `flake-checker`, `nixfmt`, and `statix` hooks. Flake checks evaluate both machine configurations on every declared development platform (`modules/hosts/checks.nix`), run deploy-rs checks, and (on `x86_64-linux`) verify the installer script and assert that VM variants disable auto-upgrades. `--no-build` skips build-time tests; run `nix flake check` on a Linux builder for those.

VM variants disable disko and auto-upgrades, use the standard kernel, default to 4 GiB RAM and an 8 GiB disk, and use the user alias as the initial login password.

`.forgejo/workflows/update-pins.yml` updates flake inputs at 01:00 Europe/Madrid on `*/3` of each month (`0 1 */3 * *`), or manually with `just up`; local packages in `packages/` update via `packages/<name>/update.sh` with `just up-pkgs` or the same workflow. Both `.forgejo/workflows/pr-checks.yml` and `update-pins.yml` cache `/nix` and pre-resolve evaluation-time IFD dependencies with `allow-import-from-derivation true` before `nix flake check --no-build`.
