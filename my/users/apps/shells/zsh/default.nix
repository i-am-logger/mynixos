{ lib, ... }@args:

(import ../../../../../lib/mk-app.nix).mkApp args {
  path = "terminal.shells.zsh";
  option = {
    name = "Zsh";
    default = false;
    description = "Zsh shell (the default login shell)";
    persistedFiles = [ ".zsh_history" ];
    extraOptions = {
      historySize = lib.mkOption {
        type = lib.types.int;
        default = 50000;
        description = "Number of commands to keep in history";
      };
    };
  };
  home = { cfg, lib, config, name, ... }:
    {
      programs.zsh = {
        enable = true;
        # Stated, so home-manager's coming default (~/.config/zsh with xdg on
        # stateVersion 26.05) doesn't move the files: home, as today.
        dotDir = lib.mkDefault config.users.users.${name}.home;

        autosuggestion.enable = lib.mkDefault true;
        syntaxHighlighting.enable = lib.mkDefault true;

        history = {
          size = lib.mkDefault cfg.historySize;
          save = lib.mkDefault cfg.historySize;
          ignoreDups = lib.mkDefault true;
          ignoreSpace = lib.mkDefault true;
          expireDuplicatesFirst = lib.mkDefault true;
          share = lib.mkDefault true;
        };

        # One completion dump per zsh version. compinit rebuilds the dump whenever
        # its `#files: N version: V` header disagrees with the running shell, so
        # two zsh builds sharing one dump rebuild it after each other on every
        # alternation -- on darwin Apple's /bin/zsh (the account shell launchd
        # hands GUI launches) and nix's zsh both start interactively, costing
        # 0.4-2.4 s per prompt. compinit does not create the dump's directory,
        # and a failed write would rebuild every time, hence the mkdir (which
        # only forks the first time).
        completionInit = lib.mkDefault ''
          autoload -U compinit
          _zcd="''${XDG_CACHE_HOME:-$HOME/.cache}/zsh"
          [[ -d $_zcd ]] || mkdir -p "$_zcd"
          compinit -d "$_zcd/zcompdump-$ZSH_VERSION"
          unset _zcd
        '';

        # Aliases live in my/users/terminal/aliases.nix via home.shellAliases,
        # so they are identical in bash, zsh and fish rather than per-shell.

        sessionVariables = {
          # follows the terminal's own light/dark theme
          BAT_THEME = lib.mkDefault "ansi";
          # Colorized man pages
          MANPAGER = lib.mkDefault "sh -c 'sed -e s/.\\x08//g | bat -p -l man'";
          MANROFFOPT = lib.mkDefault "-c";
        };

        initContent = lib.mkOrder 1000 ''
          # yazi: `y` opens the file manager and cd's to wherever you quit
          y() {
            local tmp cwd
            tmp="$(mktemp -t yazi-cwd.XXXXXX)"
            yazi "$@" --cwd-file="$tmp"
            cwd="$(command cat -- "$tmp")"
            [ -n "$cwd" ] && [ "$cwd" != "$PWD" ] && builtin cd -- "$cwd"
            rm -f -- "$tmp"
          }
        '';
      };

      # `cat` is deliberately left as the real coreutils cat — bat's paging and
      # decorations break pipelines and heredocs in surprising ways. Use `b`.
    };
}
