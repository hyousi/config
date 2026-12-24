{
  pkgs,
  lib,
  lazyvim,
  devbox,
  pi,
  hostname,
  config,
  ...
}:
let
  # TUI for a running rclone job, read from its --rc interface. Pure stdlib, so
  # it only needs the interpreter on the shebang — no PATH wrapping.
  rstat = pkgs.writeScriptBin "rstat" ''
    #!${pkgs.python3}/bin/python3
    ${builtins.readFile ./dotfiles/rstat.py}
  '';
  # `rclone copy` preset for pushing media to 189 through OpenList's WebDAV,
  # with the --rc interface on so rstat can read its progress.
  rsync189 = pkgs.writeShellApplication {
    name = "rsync189";
    runtimeInputs = [
      pkgs.rclone
      pkgs.coreutils
    ];
    text = builtins.readFile ./dotfiles/rsync189.sh;
  };
  # Rex only ships the CLI inside its app bundle; expose it on PATH.
  rex = pkgs.writeShellApplication {
    name = "rex";
    text = ''
      exec "$HOME/Library/Application Support/com.superlogical.rex/RexServer/Versions/Current/Rex Server.app/Contents/MacOS/rex" "$@"
    '';
  };
in
{
  imports = [ lazyvim.homeManagerModules.default ];
  # home-manager manages user-level programs and configuration
  # home.homeDirectory 由 nix-darwin 的 users.users.<name>.home 自动提供
  # Don't change this when you change package input. Leave it alone.
  home.stateVersion = "24.11";
  # specify my home-manager configs
  home.packages = with pkgs; [
    ripgrep # for searching files
    fd # for finding files
    hyperfine
    curl # for downloading files
    less # for pager
    devbox.packages."aarch64-darwin".default # for devbox
    pi.packages."aarch64-darwin".default # pi coding agent (replaces Homebrew pi-coding-agent)
    nodejs # current active LTS
    glow # markdown renderer
    caddy # web server / reverse proxy
    rclone # sync local media to cloud storage over WebDAV
    rstat # progress TUI for the rclone job above
    rsync189 # rclone copy preset: local dir -> 189 via OpenList WebDAV
    gh
    nixfmt # https://github.com/NixOS/nixfmt — pkgs.nixfmt, not nixfmt-classic
    just # task runner for the repo's justfile
    lazygit # terminal UI for git
    rtk # CLI proxy that compresses command output for LLM agents
    rex # CLI for the Rex app, wrapped from its app bundle
  ];

  home.sessionVariables = {
    PAGER = "less";
    EDITOR = "nvim";
  };

  programs.lazyvim = {
    enable = true;
    # conform 内置的 oxfmt 会从文件目录向上找 node_modules/.bin/oxfmt，
    # 找不到时才回退到 PATH 里的全局 oxfmt（见下方 extraPackages）。
    # 这里启用的文件类型与 LazyVim 的 lang.typescript.oxc extra 一致。
    plugins = {
      formatting = ''
        return {
          "stevearc/conform.nvim",
          opts = {
            formatters_by_ft = {
              astro = { "oxfmt" },
              css = { "oxfmt" },
              graphql = { "oxfmt" },
              javascript = { "oxfmt" },
              javascriptreact = { "oxfmt" },
              json = { "oxfmt" },
              jsonc = { "oxfmt" },
              scss = { "oxfmt" },
              svelte = { "oxfmt" },
              typescript = { "oxfmt" },
              typescriptreact = { "oxfmt" },
              vue = { "oxfmt" },
            },
          },
        }
      '';
      neo-tree = ''
        return {
          "nvim-neo-tree/neo-tree.nvim",
          opts = {
            filesystem = {
              filtered_items = {
                hide_dotfiles = false,
              },
            },
          },
        }
      '';
    };
    # 格式化统一交给 oxfmt；eslint 只负责诊断
    config.options = ''
      vim.g.lazyvim_eslint_auto_format = false
    '';
    extras = {
      editor.neo-tree.enable = true;
      linting.eslint.enable = true; # 不装全局 eslint，LSP 自动用项目 node_modules 里的版本
      lang.nix = {
        enable = true;
        installDependencies = true;
      };
      lang.rust = {
        enable = true;
        installDependencies = true;
        installRuntimeDependencies = true;
      };
      lang.typescript = {
        enable = true;
        installDependencies = true;
      };
      lang.json = {
        enable = true;
        installDependencies = true;
      };
      lang.yaml = {
        enable = true;
        installDependencies = true;
      };
      lang.docker = {
        enable = true;
        installDependencies = true;
      };
      # lazyvim-nix 对 lang.tailwind 的依赖映射装的是 tailwindcss CLI 而不是
      # language server，所以这里由 extraPackages 显式提供
      lang.tailwind.enable = true;
      lang.svelte.enable = true;
      lang.markdown.enable = true;
    };
    extraPackages = with pkgs; [
      oxfmt # 项目里没有 node_modules/.bin/oxfmt 时的全局回退
      tailwindcss-language-server
    ];
  };

  programs.aerospace = {
    enable = true;
    # launchd agent 从 ${package}/Applications/AeroSpace.app 启动：路径跟着 profile
    # 自动更新，且必须从 .app bundle 内启动才能拿到 TCC 辅助功能授权。
    launchd.enable = true;
    settings = lib.importTOML ./dotfiles/aerospace.toml;
  };

  programs.bat = {
    enable = true;
    config.theme = "TwoDark";
  };
  programs.fzf = {
    enable = true;
    enableZshIntegration = true;
  };
  # A modern alternative to ls
  programs.eza.enable = true;
  programs.git = {
    enable = true;
    maintenance.enable = true;
    includes = [
      {
        condition = "gitdir:~/Developer/work/";
        path = "~/Developer/work/.gitconfig";
      }
      {
        condition = "gitdir:~/Developer/hobby/";
        path = "~/Developer/hobby/.gitconfig";
      }
    ];
    settings = {
      user.name = "hyousi";
      user.email = "t0iiz@outlook.com";
      column.ui = "auto";
      branch = {
        sort = "-committerdate";
        autoSetupMerge = "simple";
      };
      tag.sort = "version:refname";
      init.defaultBranch = "main";
      diff = {
        algorithm = "histogram";
        colorMoved = "plain";
        mnemonicPrefix = true;
        renames = true;
      };
      push = {
        default = "simple";
        autoSetupRemote = true;
        followTags = true;
      };
      fetch = {
        prune = true;
        pruneTags = true;
        all = true;
      };
      # personal repos: the keychain login for github.com belongs to the work account,
      # so reset helpers and fetch the hyousi token from gh instead
      credential."https://github.com/hyousi".helper = [
        ""
        "!f() { test \"$1\" = get && echo username=hyousi && echo \"password=$(${pkgs.gh}/bin/gh auth token --user hyousi)\"; }; f"
      ];
      help.autocorrect = "prompt";
      commit.verbose = true;
      rerere = {
        enabled = true;
        autoUpdate = true;
      };
      core = {
        excludesFile = "~/.gitignore";
        fsmonitor = true;
      };
      grep = {
        lineNumber = true;
        heading = true;
        break = true;
        patternType = "perl";
      };
      rebase = {
        autoSquash = true;
        autoStash = true;
        updateRefs = true;
      };
      merge.conflictStyle = "zdiff3";
      pull.rebase = true;
      format.pretty = "oneline";
      log.abbrevCommit = true;
    };
  };
  programs.git-credential-oauth.enable = true;
  programs.direnv = {
    enable = true;
    enableZshIntegration = true;
    nix-direnv.enable = true;
  };
  programs.zsh = {
    enable = true;
    dotDir = "${config.home.homeDirectory}/.config/zsh";
    initContent = lib.concatStringsSep "\n" [
      (builtins.readFile ./dotfiles/zsh/env.zsh)
      (builtins.readFile ./dotfiles/zsh/sudo-widget.zsh)
      (builtins.readFile ./dotfiles/zsh/kubectl.zsh)
    ];
    enableCompletion = true;
    # enable zsh-autosuggestions-plugin
    autosuggestion.enable = true;
    # enable zsh-syntax-highlighting-plugin
    syntaxHighlighting.enable = true;
    shellAliases = {
      cat = "bat";
      ls = "eza --oneline";
      lsa = "eza --all --oneline";
      lsl = "eza --long --header --total-size --time-style=long-iso";
      lsal = "eza --all --long --header --total-size --time-style=long-iso";
      lss = "eza --long --sort=size";
      lsd = "eza --only-dirs --oneline";
      lsf = "eza --only-files --oneline";
      lsab = "eza --absolute=on --oneline";
      nixswitch = "sudo darwin-rebuild switch --flake ~/config#${hostname}";
      agent = "cursor-agent";
      cc = "claude --dangerously-skip-permissions";
      nixup = "pushd ~/config; nix flake update; nixswitch; popd";
      # git
      gst = "git status";
      gco = "git checkout";
      gp = "git push";
      gl = "git pull";
      gpr = "git pull --rebase";
      gpf = "git push --force-with-lease";
      gcm = "git commit -m";
      gca = "git commit --amend";
      gd = "git diff";
      gb = "git branch";
      glog = "git log --oneline --decorate --graph";
      lg = "lazygit";
      # kubectl
      k = "kubectl";
    };
  };
  programs.starship = {
    enable = true;
    enableZshIntegration = true;
    settings = lib.importTOML ./dotfiles/starship.toml;
  };

  home.file = {
    ".inputrc".source = ./dotfiles/inputrc;
    ".claude/statusline-command.sh".source = ./dotfiles/claude/statusline-command.sh;
    ".pi/agent/extensions/footer.ts".source = ./dotfiles/pi/footer.ts;
    "Library/Application Support/Cursor/User/keybindings.json" = {
      source = ./dotfiles/cursor/keybindings.json;
      force = true;
    };
  };

  # settings.json is copied, not symlinked: pi rewrites it at runtime (theme,
  # model, installed packages) and a read-only store symlink would make those
  # writes fail. Copying on switch makes this repo the source of truth, so
  # TUI changes are reverted by the next `just switch` unless committed here.
  home.activation.piSettings = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run mkdir -p "$HOME/.pi/agent"
    run cp ${./dotfiles/pi/settings.json} "$HOME/.pi/agent/settings.json"
  '';

  # otty manages its own config.toml at runtime (theme/font changes made in
  # the GUI get written back to this file), so we only seed it once instead
  # of symlinking it read-only into the nix store.
  home.activation.seedOttyConfig = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    ottyConfig="$HOME/.config/otty/config.toml"
    if [ ! -e "$ottyConfig" ]; then
      run mkdir -p "$HOME/.config/otty"
      run cp ${./dotfiles/otty/config.toml} "$ottyConfig"
      run chmod u+w "$ottyConfig"
    fi
  '';
}
