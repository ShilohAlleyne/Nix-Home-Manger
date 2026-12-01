{ config, pkgs, pkgs-unstable, nixvim-config, niri, ... }:
let
    nvim = nixvim-config.packages.${pkgs.system}.default;

    # Shared by swaybg (desktop) and swaylock (lock screen)
    wallpaper = "${config.home.homeDirectory}/org/pillars_of_creation.jpg";

    # DORFic, dark: your doom-nano-dorfic theme inverted onto nano-dark's
    # structure. Emacs keeps the light theme; everything around it uses this.
    c = {
        bg        = "#111A1F";   # dorfic "strong" -> dark background
        highlight = "#1B252B";   # one step up, for hover and panels
        subtle    = "#263238";   # dorfic "foreground" -> borders, selection
        faded     = "#8A98A5";   # industrial silver-grey (unchanged)
        fg        = "#E4E7EB";   # dorfic "highlight" -> text
        strong    = "#FFFFFF";
        salient   = "#FF8000";   # DORFic orange
        popout    = "#FF2A00";
        critical  = "#D50000";
    };
    # Same colours without the "#", for tools that want RRGGBB(AA)
    raw = name: builtins.substring 1 6 c.${name};

    # Lock now; -f returns once the screen is locked (safe before sleep)
    lock = "${pkgs.swaylock}/bin/swaylock -f";

    # Clipboard history picker (Mod+V): pick an entry, it goes back on the clipboard
    clipPicker = pkgs.writeShellScript "clipboard-picker" ''
        ${pkgs.cliphist}/bin/cliphist list \
            | ${pkgs.fuzzel}/bin/fuzzel --dmenu --prompt "Clipboard: " --width 60 \
            | ${pkgs.cliphist}/bin/cliphist decode \
            | ${pkgs.wl-clipboard}/bin/wl-copy
    '';

    # Power menu: fuzzel in dmenu mode (bar button and Mod+Escape)
    powerMenu = pkgs.writeShellScript "power-menu" ''
        choice=$(printf '%s\n' \
            "󰌾  Lock" "󰍃  Log out" "󰤄  Suspend" "󰜉  Reboot" "󰐥  Shut down" \
            | ${pkgs.fuzzel}/bin/fuzzel --dmenu --prompt "Power: " --lines 5 --width 20)
        case "$choice" in
            *Lock)        ${lock} ;;
            *"Log out")   ${pkgs.niri}/bin/niri msg action quit --skip-confirmation ;;
            *Suspend)     systemctl suspend ;;
            *Reboot)      systemctl reboot ;;
            *"Shut down") systemctl poweroff ;;
        esac
    '';
in
{
    # niri itself is installed by the NixOS config (programs.niri.enable);
    # this module only writes ~/.config/niri/config.kdl.
    imports = [ niri.homeModules.config ];

    xdg.enable = true;

    # Enable Flakes
    nix = {
        package = pkgs.nix;
        settings.experimental-features = [ "nix-command" "flakes" ];
    };

    # Home Manager needs a bit of information about you and the paths it should
    # manage.
    home.username              = "shiloh";
    home.homeDirectory         = "/home/shiloh";
    home.extraOutputsToInstall = [ "share" ];

    # This value determines the Home Manager release that your configuration is
    # compatible with. This helps avoid breakage when a new Home Manager release
    # introduces backwards incompatible changes.
    #
    # You should not change this value, even if you update Home Manager. If you do
    # want to update the value, then make sure to first check the Home Manager
    # release notes.
    home.stateVersion       = "24.11"; # Please read the comment before changing.
    fonts.fontconfig.enable = true;
    nix.settings.download-buffer-size = 536870912; # 512 MiB

    home.packages = [
        # General
        pkgs.starship
        pkgs.zsh
        pkgs.zsh-autosuggestions
        pkgs.zsh-syntax-highlighting
        pkgs.ripgrep
        pkgs.fd
        pkgs.yazi
        pkgs.cairo
        pkgs.glib
        pkgs.zlib
        pkgs.libpng
        pkgs.xclip
        pkgs.ghostty

        # Emacs Support
        pkgs.texliveFull
        (pkgs.hunspell.withDicts (ps: [ pkgs.hunspellDicts.en-gb-ise ]))
        pkgs.vips
        pkgs.poppler-utils
        pkgs.pandoc

        # Claude
        pkgs.claude-code
        pkgs.claude-agent-acp

        # Git
        pkgs.git
        pkgs.lazygit

        # Some globals lazyvim depends on
        pkgs.zig
        pkgs.fzf
        pkgs.unzip
        pkgs.nodejs_24

        # Nix language server
        pkgs.nil

        # Text Editors
        nvim
        pkgs.tmux

        # fonts
        pkgs.fontconfig
        pkgs.nerd-fonts.terminess-ttf
        pkgs.nerd-fonts.iosevka
        pkgs.source-sans-pro
        pkgs.nerd-fonts.iosevka-term
        (pkgs.iosevka-bin.override { variant = "Aile"; })
        pkgs.nerd-fonts.symbols-only
        pkgs.symbola

        # Email
        pkgs.mu
        pkgs.isync

        # Docker
        pkgs.dive # image inspector
        pkgs-unstable.dtop

        # Wayland / niri
        pkgs.wl-clipboard          # replaces xclip under Wayland
        pkgs.xwayland-satellite    # X11 app support
        pkgs.swaybg                # wallpaper / background
        pkgs.pavucontrol           # sound settings
        pkgs.networkmanagerapplet  # nm-connection-editor (Wi-Fi settings)
        pkgs.brightnessctl         # screen brightness keys
        pkgs.playerctl             # media keys
    ];

    home.sessionVariables = {
        DICPATH = "${config.home.profileDirectory}/share/hunspell";
    };

    # Git
    programs.git = {
        enable   = true;
        settings = {
            user.name  = "ShilohAlleyne";
            user.email = "ShilohAlleyne@gmail.com";
        };
    };

    # Let Home Manager install and manage itself.
    programs.home-manager.enable = true;
    programs.starship.enable     = true;

    programs.zsh = {
        enable                    = true;
        autosuggestion.enable     = true;
        syntaxHighlighting.enable = true;
    };

    # Replaces the manual `direnv hook zsh` (hooks zsh automatically)
    programs.direnv = {
        enable            = true;
        nix-direnv.enable = true;
        config.global.hide_env_diff = true;
    };

    # Emacs daemon; sets EDITOR and VISUAL to emacsclient
    services.emacs = {
        enable        = true;
        defaultEditor = true;
        client.enable = true;   # adds an "Emacs Client" desktop entry
        startWithUserSession = "graphical";   # wait for the desktop so frames can open
    };

    # Jujutsu
    programs.jujutsu = {
        enable   = true;
        package  = pkgs-unstable.jujutsu;
        settings = {
            # Work identity by default…
            user.name  = "Shiloh";
            user.email = "shiloh.alleyne@obsidian.systems";
            ui.editor  = [ "emacsclient" "-c" ];

            # …and the personal one inside personal repos. Add more paths here.
            "--scope" = [
                {
                    "--when".repositories = [ "~/.config/home-manager" ];
                    user = {
                        name  = "ShilohAlleyne";
                        email = "ShilohAlleyne@gmail.com";
                    };
                }
            ];
        };
    };

    # Two GitHub accounts, one SSH key each. Work repos use plain
    # `git@github.com:…`; personal repos use the alias `git@github.com-personal:…`.
    programs.ssh = {
        enable              = true;
        enableDefaultConfig = false;
        matchBlocks = {
            "github.com" = {                      # work
                hostname       = "github.com";
                user           = "git";
                identityFile   = "~/.ssh/id_ed25519";      # was id_ed25519_work
                identitiesOnly = true;
            };
            "github.com-personal" = {             # ShilohAlleyne
                hostname       = "github.com";
                user           = "git";
                identityFile   = "~/.ssh/personal";        # was id_ed25519_personal
                identitiesOnly = true;
            };
        };
    };

    # GitHub CLI for PRs and issues; `gh auth switch` flips between accounts
    programs.gh.enable = true;

    programs.emacs = {
        enable        = true;
        package       = pkgs.emacs-pgtk;   # native Wayland build
        extraPackages = epkgs: [
            epkgs.vterm
            epkgs.pdf-tools
            epkgs.typst-ts-mode
            epkgs.mu4e
        ];
    };

    # ── Desktop basics: bar, notifications, lock and idle ──────────────────

    # Status bar, started with the graphical session
    programs.waybar = {
        enable         = true;
        systemd.enable = true;
        settings.main  = {
            layer    = "top";
            position = "top";
            height   = 28;

            modules-left   = [ "niri/workspaces" "niri/window" ];
            modules-center = [ "clock" ];
            modules-right  = [ "tray" "group/brightness" "group/volume" "bluetooth" "network" "battery" "custom/power" ];

            "niri/window".max-length = 60;
            clock = {
                format         = "{:%a %d %b  %H:%M}";
                tooltip-format = "<tt>{calendar}</tt>";
            };
            wireplumber = {
                format       = "{icon} {volume}%";
                format-muted = "󰝟 muted";
                format-icons = [ "󰕿" "󰖀" "󰕾" ];
                # Left-click opens the slider (see group/volume below)
                on-click-right  = "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle";
                on-click-middle = "pavucontrol";
                tooltip-format  = "{node_name}: {volume}%  (right-click: mute, middle-click: mixer)";
            };
            "pulseaudio/slider" = {
                min         = 0;
                max         = 100;
                orientation = "horizontal";
            };

            # Each icon hides its slider until clicked; click again to tuck it away
            "group/brightness" = {
                orientation = "inherit";
                drawer = {
                    click-to-reveal     = true;
                    transition-duration = 200;
                    children-class      = "slider-drawer";
                };
                modules = [ "backlight" "backlight/slider" ];
            };
            "group/volume" = {
                orientation = "inherit";
                drawer = {
                    click-to-reveal     = true;
                    transition-duration = 200;
                    children-class      = "slider-drawer";
                };
                modules = [ "wireplumber" "pulseaudio/slider" ];
            };
            # Screen brightness: icon (scroll to adjust) plus a draggable slider
            backlight = {
                format         = "{icon}";
                format-icons   = [ "󰃞" "󰃟" "󰃠" ];
                tooltip-format = "Brightness {percent}%";
                on-scroll-up   = "brightnessctl set 5%+";
                on-scroll-down = "brightnessctl set 5%-";
            };
            "backlight/slider" = {
                min         = 5;     # never fully black
                max         = 100;
                orientation = "horizontal";
            };
            bluetooth = {
                format               = "󰂯";
                format-connected     = "󰂱 {device_alias}";
                format-off           = "󰂲";
                format-disabled      = "";   # hidden when there's no adapter
                format-no-controller = "";
                tooltip-format       = "{controller_alias}: {status}";
                on-click             = "blueman-manager";
            };
            network = {
                format-wifi         = "󰖩 {essid}";
                format-ethernet     = "󰈀 wired";
                format-disconnected = "󰖪 offline";
                tooltip-format      = "{ifname}: {ipaddr}";
                on-click            = "nm-connection-editor";
            };
            battery = {
                format          = "{icon} {capacity}%";
                format-charging = "󰂄 {capacity}%";
                format-icons    = [ "󰁺" "󰁼" "󰁾" "󰂀" "󰁹" ];
                states          = { warning = 25; critical = 10; };
            };
            "custom/power" = {
                format   = "⏻";
                tooltip  = false;
                on-click = "${powerMenu}";
            };
            tray = {
                icon-size = 16;
                spacing   = 10;
            };
        };
        style = ''
            * {
                font-family: "Iosevka Nerd Font", monospace;
                font-size: 13px;
                border: none;
                border-radius: 0;
                min-height: 0;
            }
            window#waybar {
                background: alpha(${c.bg}, 0.92);
                color: ${c.fg};
                border-bottom: 1px solid ${c.subtle};
            }
            #workspaces button {
                padding: 0 8px;
                color: ${c.faded};
                background: transparent;
            }
            #workspaces button.active,
            #workspaces button.focused { color: ${c.salient}; }
            #workspaces button.urgent  { color: ${c.popout}; }
            #workspaces button:hover   { background: ${c.highlight}; }
            #window { padding: 0 12px; color: ${c.faded}; }
            #clock  { color: ${c.strong}; font-weight: bold; }
            #clock, #wireplumber, #bluetooth, #network, #battery { padding: 0 10px; }
            #bluetooth.off { color: ${c.faded}; }

            /* Sliders (brightness and volume): hidden in a drawer until the
               icon is clicked; a thin bar with an orange fill and no knob */
            #backlight { padding: 0 6px 0 10px; }
            #backlight-slider,
            #pulseaudio-slider { padding: 0 10px 0 2px; }

            #backlight-slider slider,
            #pulseaudio-slider slider,
            #backlight-slider slider:hover,
            #pulseaudio-slider slider:hover,
            #backlight-slider slider:active,
            #pulseaudio-slider slider:active {
                min-height: 0;
                min-width: 0;
                opacity: 0;
                background: none;
                border: none;
                box-shadow: none;
            }
            #backlight-slider scale,
            #pulseaudio-slider scale,
            #backlight-slider scale:focus,
            #pulseaudio-slider scale:focus,
            #backlight-slider scale:focus-visible,
            #pulseaudio-slider scale:focus-visible {
                outline: none;
                box-shadow: none;
            }
            #backlight-slider trough,
            #pulseaudio-slider trough {
                min-height: 3px;
                min-width: 80px;
                border-radius: 2px;
                background: ${c.subtle};
                transition: min-height 120ms ease, background 120ms ease;
            }
            #backlight-slider highlight,
            #pulseaudio-slider highlight {
                min-height: 3px;
                min-width: 3px;
                border-radius: 2px;
                background: ${c.salient};
                transition: min-height 120ms ease, background 120ms ease;
            }
            #backlight-slider:hover trough,
            #pulseaudio-slider:hover trough {
                min-height: 5px;
                background: ${c.highlight};
                box-shadow: inset 0 0 0 1px ${c.subtle};
            }
            #backlight-slider:hover highlight,
            #pulseaudio-slider:hover highlight { min-height: 5px; }
            #backlight-slider trough:active highlight,
            #pulseaudio-slider trough:active highlight {
                background: ${c.popout};
            }
            #custom-power { padding: 0 14px 0 10px; color: ${c.salient}; }
            #custom-power:hover { background: ${c.highlight}; }
            #wireplumber.muted, #network.disconnected { color: ${c.faded}; }
            #battery.warning  { color: ${c.popout}; }
            #battery.critical { color: ${c.critical}; }

            /* Tray: icons on a rounded panel */
            #tray {
                background: ${c.highlight};
                border-radius: 4px;
                margin: 3px 6px;
                padding: 0 10px;
            }
            #tray > .passive         { -gtk-icon-effect: dim; }
            #tray > .needs-attention {
                -gtk-icon-effect: highlight;
                background: ${c.popout};
                border-radius: 4px;
            }

            /* Right-click menus from tray icons */
            menu {
                background: ${c.bg};
                color: ${c.fg};
                border: 1px solid ${c.subtle};
                border-radius: 4px;
                padding: 4px;
            }
            menuitem {
                padding: 4px 10px;
                border-radius: 2px;
            }
            menuitem:hover {
                background: ${c.subtle};
                color: ${c.salient};
            }
            menu separator {
                background: ${c.subtle};
                min-height: 1px;
                margin: 4px 0;
            }
        '';
    };

    # Notifications (started on demand over D-Bus)
    services.mako = {
        enable   = true;
        settings = {
            font             = "Iosevka Nerd Font 11";
            background-color = "${c.bg}f0";
            text-color       = c.fg;
            border-color     = c.salient;
            border-size      = 2;
            border-radius    = 4;
            padding          = "10";
            margin           = "10";
            default-timeout  = 6000;   # ms
            "urgency=critical" = {
                border-color    = c.critical;
                default-timeout = 0;   # stay until dismissed
            };
        };
    };

    # Password prompts for apps that need admin rights (mounting, system Wi-Fi…)
    services.polkit-gnome.enable = true;

    # Clipboard history, browsed with Mod+V
    services.cliphist = {
        enable      = true;
        allowImages = true;
    };

    # Night light: warmer screen in the evening
    services.wlsunset = {
        enable      = true;
        sunrise     = "06:30";
        sunset      = "19:30";
        temperature = { day = 6500; night = 4000; };
    };

    # Launcher
    programs.fuzzel = {
        enable   = true;
        settings = {
            main = {
                font     = "Iosevka Nerd Font:size=12";
                terminal = "ghostty";
                width    = 40;
            };
            border = { width = 2; radius = 4; };
            colors = {
                background      = "${raw "bg"}f0";
                text            = "${raw "fg"}ff";
                prompt          = "${raw "faded"}ff";
                placeholder     = "${raw "faded"}ff";
                input           = "${raw "strong"}ff";
                match           = "${raw "salient"}ff";
                selection       = "${raw "subtle"}ff";
                selection-text  = "${raw "strong"}ff";
                selection-match = "${raw "salient"}ff";
                counter         = "${raw "faded"}ff";
                border          = "${raw "salient"}ff";
            };
        };
    };

    # Ask apps for dark mode (GTK/libadwaita apps, file pickers, portals).
    # Emacs keeps its own light theme regardless.
    dconf.settings."org/gnome/desktop/interface".color-scheme = "prefer-dark";

    # Lock screen (needs security.pam.services.swaylock in the NixOS config)
    programs.swaylock = {
        enable   = true;
        settings = {
            image                = wallpaper;
            scaling              = "fill";
            color                = raw "bg";
            indicator-radius     = 80;
            show-failed-attempts = true;
            ignore-empty-password = true;
            inside-color         = "${raw "bg"}cc";
            ring-color           = raw "subtle";
            key-hl-color         = raw "salient";
            bs-hl-color          = raw "popout";
            text-color           = raw "fg";
            line-color           = "00000000";
            separator-color      = "00000000";
            inside-ver-color     = "${raw "bg"}cc";
            ring-ver-color       = raw "faded";
            text-ver-color       = raw "fg";
            inside-wrong-color   = "${raw "bg"}cc";
            ring-wrong-color     = raw "critical";
            text-wrong-color     = raw "critical";
        };
    };

    # Idle: lock after 5 min, screens off after 10, and lock before sleep
    services.swayidle = {
        enable   = true;
        timeouts = [
            { timeout = 300; command = lock; }
            { timeout = 600; command = "${pkgs.niri}/bin/niri msg action power-off-monitors"; }
        ];
        events = {
            before-sleep = lock;
            lock         = lock;   # `loginctl lock-session`
        };
    };

    # Validate the config against the same niri the system runs (nixpkgs 26.05)
    programs.niri.package = pkgs.niri;

    programs.niri.settings = let
        volume     = args: {
            allow-when-locked = true;
            action.spawn      = [ "wpctl" ] ++ args;
        };
        # Wallpaper, with a dark colour behind it in case the image is missing
        background = [
            "swaybg" "-c" c.bg "-m" "fill"
            "-i" wallpaper
        ];
    in {
        spawn-at-startup = [ { command = background; } ];

        input.keyboard.xkb.layout      = "gb";
        input.touchpad = {
            tap            = true;   # tap to click
            natural-scroll = true;   # content follows your fingers
            dwt            = true;   # ignore the touchpad while typing
        };
        prefer-no-csd                  = true;
        hotkey-overlay.skip-at-startup = true;

        layout = {
            gaps                  = 8;
            focus-ring = {
                width           = 2;
                active.color    = c.salient;
                inactive.color  = c.subtle;
            };
            border.enable = false;
            center-focused-column = "never";
            # Let each app pick its own opening width (height always fills)
            default-column-width = { };
            preset-column-widths  = [
                { proportion = 1.0 / 3.0; }
                { proportion = 1.0 / 2.0; }
                { proportion = 2.0 / 3.0; }
            ];
        };

        window-rules = [
            {
                # Small settings tools and pickers: float instead of a full column
                matches = [
                    { app-id = "^org\\.pulseaudio\\.pavucontrol$"; }
                    { app-id = "^blueman-manager$"; }
                    { app-id = "^nm-connection-editor$"; }
                    { app-id = "^xdg-desktop-portal-(gtk|gnome)$"; }
                    { app-id = "^firefox$"; title = "^Picture-in-Picture$"; }
                ];
                open-floating = true;
            }
            {
                # Emacs frames from emacsclient (e.g. jj describe) can ask for
                # a tiny width; open them at half the screen instead.
                matches = [ { app-id = "(?i)^emacs$"; } ];   # app ID is "Emacs" or "emacs"
                default-column-width.proportion = 0.5;
            }
            {
                # Apps that ask for the full screen width in pixels, which ignores
                # the gaps; a proportion of 1.0 is full width *with* the gaps.
                matches = [
                    { app-id = "^firefox$"; }
                    { app-id = "(?i)^slack$"; }
                ];
                default-column-width.proportion = 1.0;
            }
        ];

        binds = {
            # Apps
            "Mod+Return".action.spawn                                 = [ "emacsclient" "-c" ];
            "Mod+T".action.spawn                                      = "ghostty";
            "Mod+D".action.spawn                                      = "fuzzel";

            # Windows and columns
            "Mod+Q".action.close-window                               = [ ];
            "Mod+Shift+V".action.toggle-window-floating               = [ ];
            "Mod+F".action.maximize-column                            = [ ];
            "Mod+Shift+F".action.fullscreen-window                    = [ ];
            "Mod+M".action.maximize-window-to-edges                   = [ ];   # true maximize, no gaps (toggle)
            "Mod+C".action.center-column                              = [ ];
            "Mod+Shift+C".action.center-visible-columns                = [ ];   # line up the windows on screen
            "Mod+R".action.switch-preset-column-width                 = [ ];
            "Mod+Minus".action.set-column-width                       = "-10%";
            "Mod+Equal".action.set-column-width                       = "+10%";
            "Mod+BracketLeft".action.consume-or-expel-window-left     = [ ];
            "Mod+BracketRight".action.consume-or-expel-window-right   = [ ];

            # Focus
            "Mod+H".action.focus-column-left                          = [ ];
            "Mod+L".action.focus-column-right                         = [ ];
            "Mod+J".action.focus-window-or-workspace-down             = [ ];
            "Mod+K".action.focus-window-or-workspace-up               = [ ];

            # Move
            "Mod+Shift+H".action.move-column-left                      = [ ];
            "Mod+Shift+L".action.move-column-right                     = [ ];
            "Mod+Shift+J".action.move-window-down-or-to-workspace-down = [ ];
            "Mod+Shift+K".action.move-window-up-or-to-workspace-up     = [ ];

            # Workspaces
            "Mod+1".action.focus-workspace                            = 1;
            "Mod+2".action.focus-workspace                            = 2;
            "Mod+3".action.focus-workspace                            = 3;
            "Mod+4".action.focus-workspace                            = 4;
            "Mod+5".action.focus-workspace                            = 5;
            "Mod+Shift+1".action.move-column-to-workspace              = 1;
            "Mod+Shift+2".action.move-column-to-workspace              = 2;
            "Mod+Shift+3".action.move-column-to-workspace              = 3;
            "Mod+Shift+4".action.move-column-to-workspace              = 4;
            "Mod+Shift+5".action.move-column-to-workspace              = 5;
            "Mod+O".action.toggle-overview                            = [ ];

            # System
            "Print".action.screenshot                                 = [ ];
            "Mod+Shift+Slash".action.show-hotkey-overlay              = [ ];
            "Mod+Shift+E".action.quit                                 = [ ];
            "Mod+V".action.spawn                                      = "${clipPicker}";
            "Mod+Escape".action.spawn                                 = "${powerMenu}";
            "Mod+Alt+L".action.spawn                                  = [ "swaylock" "-f" ];
            "XF86AudioRaiseVolume"                                    = volume [ "set-volume" "@DEFAULT_AUDIO_SINK@" "0.05+" ];
            "XF86AudioLowerVolume"                                    = volume [ "set-volume" "@DEFAULT_AUDIO_SINK@" "0.05-" ];
            "XF86MonBrightnessUp"                                     = { allow-when-locked = true; action.spawn = [ "brightnessctl" "set" "5%+" ]; };
            "XF86MonBrightnessDown"                                   = { allow-when-locked = true; action.spawn = [ "brightnessctl" "set" "5%-" ]; };
            "XF86AudioPlay"                                           = { allow-when-locked = true; action.spawn = [ "playerctl" "play-pause" ]; };
            "XF86AudioPause"                                          = { allow-when-locked = true; action.spawn = [ "playerctl" "play-pause" ]; };
            "XF86AudioNext"                                           = { allow-when-locked = true; action.spawn = [ "playerctl" "next" ]; };
            "XF86AudioPrev"                                           = { allow-when-locked = true; action.spawn = [ "playerctl" "previous" ]; };
            "XF86AudioMute"                                           = volume [ "set-mute" "@DEFAULT_AUDIO_SINK@" "toggle" ];
        };
    };
}
