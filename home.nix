{ config, lib, pkgs, pkgs-unstable, nixvim-config, ... }:
let
    nvim = nixvim-config.packages.${pkgs.stdenv.hostPlatform.system}.default;
in
{
    xdg.enable = true;

    # Enable Flakes
    nix = {
        package = pkgs.nix;
        settings.experimental-features = [ "nix-command" "flakes" ];
        settings.download-buffer-size  = 536870912; # 512 MiB
    };

    home.username              = "shiloh";          # must match `whoami` on the Mac
    home.homeDirectory         = "/Users/${config.home.username}";
    home.extraOutputsToInstall = [ "share" ];

    # The release this machine was first set up with. Don't change it later.
    home.stateVersion       = "26.05";
    fonts.fontconfig.enable = true;   # also copies the fonts below into ~/Library/Fonts

    home.packages = [
        # General
        pkgs.ripgrep
        pkgs.fd
        pkgs.yazi
        pkgs.ghostty-bin   # pkgs.ghostty is Linux-only
        pkgs.ouch

        # Emacs Support
        pkgs.texliveFull
        (pkgs.hunspell.withDicts (ps: [ pkgs.hunspellDicts.en-gb-ise ]))
        pkgs.vips
        pkgs.poppler-utils
        pkgs.pandoc
        pkgs.coreutils-prefixed   # GNU ls as `gls`, for Dirvish

        # Claude
        pkgs.claude-code
        pkgs.claude-agent-acp

        # Git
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
        pkgs.nerd-fonts.terminess-ttf
        pkgs.nerd-fonts.iosevka
        pkgs.source-sans-pro
        pkgs.nerd-fonts.iosevka-term
        (pkgs.iosevka-bin.override { variant = "Aile"; })
        pkgs.nerd-fonts.symbols-only

        # Email
        pkgs.mu
        pkgs.isync

        # Docker
        pkgs.dive # image inspector
        pkgs-unstable.dtop
    ];

    home.sessionVariables = {
        DICPATH = "${config.home.profileDirectory}/share/hunspell";
        # Use the running Emacs if there is one, otherwise open it
        EDITOR  = "emacsclient -c -a emacs";
        VISUAL  = "emacsclient -c -a emacs";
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

    programs.emacs = {
        enable        = true;
        package       = pkgs.emacs;   # native macOS build (pgtk is for Wayland)
        extraPackages = epkgs: [
            epkgs.vterm
            epkgs.pdf-tools
            epkgs.typst-ts-mode
            epkgs.mu4e
        ];
    };

    # Doom Emacs: cloned once if missing, then left to manage itself
    home.sessionPath = [ "${config.xdg.configHome}/emacs/bin" ];
    home.activation.cloneDoom = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        if [ ! -e "${config.xdg.configHome}/emacs" ]; then
            run ${pkgs.git}/bin/git clone --depth 1 \
                https://github.com/doomemacs/doomemacs "${config.xdg.configHome}/emacs"
        fi
    '';

    # Jujutsu
    programs.jujutsu = {
        enable   = true;
        package  = pkgs-unstable.jujutsu;
        settings = {
            user.name  = "ShilohAlleyne";
            user.email = "ShilohAlleyne@gmail.com";
            ui.editor  = [ "emacsclient" "-c" "-a" "emacs" ];
        };
    };

    # One personal GitHub key, with its passphrase remembered in the Keychain
    programs.ssh = {
        enable              = true;
        enableDefaultConfig = false;
        settings = {
            "github.com" = {
                User           = "git";
                IdentityFile   = "~/.ssh/id_ed25519";
                IdentitiesOnly = true;
            };
            "*" = {
                AddKeysToAgent = "yes";
                IgnoreUnknown  = "UseKeychain";   # only Apple's ssh knows this option
                UseKeychain    = "yes";
            };
        };
    };

    # GitHub CLI for PRs and issues; `gh auth switch` flips between accounts
    programs.gh.enable = true;
}
