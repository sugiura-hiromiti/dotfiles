# editor の Emacs。
{
  layers.programs.emacs.home =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      paths = config.dotfiles.base.paths;
      emacsLispFiles = lib.attrNames (
        lib.filterAttrs (
          name: type:
          !builtins.elem name [
            "init-paths.el"
          ]
          && type == "regular"
          && lib.hasSuffix ".el" name
        ) (builtins.readDir ./config/lisp)
      );
      emacsLispConfigFiles = lib.listToAttrs (
        map (name: {
          name = "emacs/lisp/${name}";
          value.source = ./config/lisp + "/${name}";
        }) emacsLispFiles
      );
      emacsLibFiles = lib.attrNames (
        lib.filterAttrs (name: type: type == "regular" && lib.hasSuffix ".el" name) (
          builtins.readDir ./config/lib
        )
      );
      emacsLispLibFiles = lib.listToAttrs (
        map (name: {
          name = "emacs/lib/${name}";
          value = {
            source = ./config/lib + "/${name}";
          };
        }) emacsLibFiles
      );
      emacsPathsConfig = ''
        ;;; -*- lexical-binding: t; -*-
        ;; Home Managerがdotfiles.base.pathsから作る。

        (defconst my/dotfiles-repository ${builtins.toJSON paths.repository})
        (defconst my/dotfiles-downloads ${builtins.toJSON paths.downloads})
        (defconst my/dotfiles-media-directory ${builtins.toJSON paths.mediaDirectory})
        (defconst my/dotfiles-workspace-root ${builtins.toJSON paths.workspaceRoot})
        (defconst my/dotfiles-org-directory ${builtins.toJSON paths.orgDirectory})
        (defconst my/dotfiles-wallpaper-directory ${builtins.toJSON paths.wallpaperDirectory})
        (defconst my/dotfiles-screenshot-directory ${builtins.toJSON paths.screenshotDirectory})

        (provide 'init-paths)
      '';
      emacsPackage = pkgs.emacs-pgtk;
      configuredEmacsPackage = config.programs.emacs.package;
      emacsEditor = lib.getExe (
        pkgs.writeShellApplication {
          name = "emacs-editor";
          text = ''
            exec ${configuredEmacsPackage}/bin/emacsclient "''${@:---create-frame}"
          '';
        }
      );
    in
    {
      options.dotfiles.programs.emacs.orgProtocol.enable = lib.mkOption {
        type = lib.types.bool;
        default = false;
        description = "`org-protocol` の URL を emacsclient で開く desktop entry を、入れるかどうか。";
      };

      config = {
        # emacsclient がつなぐ server は、下の service が起動する。
        dotfiles.base.providers.handler.emacs.linux = {
          desktopId = "emacsclient.desktop";
          mimeTypes.textEditor = [ "text/plain" ];
        };

        dotfiles.programs.emacs.requests.cc =
          "`config/lisp/init-ts.el` が入れる grammar を、treesit が C compiler で build する";

        home.sessionVariables = {
          EDITOR = lib.mkDefault emacsEditor;
          VISUAL = lib.mkDefault emacsEditor;
        };

        programs.emacs = {
          enable = lib.mkDefault true;
          package = lib.mkDefault emacsPackage;
        };

        services.emacs = lib.mkIf (!pkgs.stdenv.hostPlatform.isDarwin) {
          enable = lib.mkDefault true;
          startWithUserSession = lib.mkDefault false;
          socketActivation.enable = lib.mkDefault true;
          client.enable = lib.mkDefault true;
        };

        # Emacs の package は、意図して、起動をまたいで残さない。だから、
        # 機器を起動した後、最初に立ち上がる Emacs は、すべて入れ直す
        # （2 分ほど）。systemd が既定の 90 秒で止めると、client が
        # 渡そうとしている URL や file が失われる。
        systemd.user.services.emacs = lib.mkIf config.services.emacs.enable {
          Service.TimeoutStartSec = "10min";
        };

        xdg.desktopEntries.org-protocol = lib.mkIf config.dotfiles.programs.emacs.orgProtocol.enable {
          name = "org-protocol";
          comment = "org-protocol の URL を emacsclient で開く";
          exec = "${config.programs.emacs.finalPackage}/bin/emacsclient -n -r -- %u";
          terminal = false;
          type = "Application";
          categories = [ "Utility" ];
          mimeType = [ "x-scheme-handler/org-protocol" ];
        };

        xdg.configFile = {
          "emacs/init.el".source = ./config/init.el;
          "emacs/early-init.el".source = ./config/early-init.el;
          "emacs/lisp/init-paths.el".text = emacsPathsConfig;
        }
        // emacsLispConfigFiles
        // emacsLispLibFiles;
      };
    };
}
