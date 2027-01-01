# editor の Emacs。
{
  config,
  lib,
  pkgs,
  library,
  ...
}:
let
  inherit (pkgs.stdenv.hostPlatform) isLinux;
  directories = library.directories.under config.home.homeDirectory;
  emacsPathsConfig = ''
    ;;; -*- lexical-binding: t; -*-
    ;; Home Managerが作る。

    (defconst my/dotfiles-repository ${builtins.toJSON directories.repository})
    (defconst my/dotfiles-downloads ${builtins.toJSON directories.downloads})
    (defconst my/dotfiles-media-directory ${builtins.toJSON directories.media})
    (defconst my/dotfiles-workspace-root ${builtins.toJSON directories.workspace})
    (defconst my/dotfiles-org-directory ${builtins.toJSON directories.org})
    (defconst my/dotfiles-wallpaper-directory ${builtins.toJSON directories.wallpapers})
    (defconst my/dotfiles-screenshot-directory ${builtins.toJSON directories.screenshots})

    (provide 'init-paths)
  '';
  emacsEditor = lib.getExe (
    pkgs.writeShellApplication {
      name = "emacs-editor";
      text = ''
        exec ${config.programs.emacs.package}/bin/emacsclient "''${@:---create-frame}"
      '';
    }
  );
in
{
  home.sessionVariables = {
    EDITOR = emacsEditor;
    VISUAL = emacsEditor;
  };

  programs.emacs = {
    enable = true;
    package = pkgs.emacs-pgtk;
  };

  services.emacs = lib.mkIf isLinux {
    enable = true;
    socketActivation.enable = true;
    client.enable = true;
  };

  # Emacs の package は、意図して、起動をまたいで残さない。だから、
  # 機器を起動した後、最初に立ち上がる Emacs は、すべて入れ直す
  # （2 分ほど）。systemd が既定の 90 秒で止めると、client が
  # 渡そうとしている URL や file が失われる。
  systemd.user.services.emacs = lib.mkIf config.services.emacs.enable {
    Service.TimeoutStartSec = "10min";
  };

  xdg = {
    # emacsclient がつなぐ server は、`services.emacs` が起動する。
    mimeApps.defaultApplications = {
      "text/plain" = "emacsclient.desktop";
      "x-scheme-handler/org-protocol" = lib.mkIf isLinux "org-protocol.desktop";
    };
    desktopEntries.org-protocol = lib.mkIf isLinux {
      name = "org-protocol";
      comment = "org-protocol の URL を emacsclient で開く";
      exec = "${config.programs.emacs.finalPackage}/bin/emacsclient -n -r -- %u";
      terminal = false;
      type = "Application";
      categories = [ "Utility" ];
      mimeType = [ "x-scheme-handler/org-protocol" ];
    };
    configFile = {
      "emacs/init.el".source = ./config/init.el;
      "emacs/early-init.el".source = ./config/early-init.el;
      "emacs/lisp" = {
        source = ./config/lisp;
        recursive = true;
      };
      "emacs/lisp/init-paths.el".text = emacsPathsConfig;
      "emacs/lib" = {
        source = ./config/lib;
        recursive = true;
      };
    };
  };
}
