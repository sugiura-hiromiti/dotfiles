{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) mkProgram;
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
    ;; Generated from dotfiles.base.paths by Home Manager.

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
mkProgram {
  inherit config;
  name = "emacs";
  description = "Emacs";
  imports = [ ./darwin-app.nix ];

  options.orgProtocol.enable = lib.mkEnableOption "the desktop entry that opens org-protocol URLs with emacsclient";

  # emacsclient reaches the server, which the service below starts on Linux.
  always.dotfiles.base.providers.handler.emacs.linux = {
    desktopId = "emacsclient.desktop";
    mimeTypes.textEditor = [ "text/plain" ];
  };

  implementation = {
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

    # The packages are not kept across boots, on purpose, so the first start
    # after a boot installs all of them, which took about two minutes. At its
    # default of 90 seconds systemd stops that start, and the URL or the file
    # that a client waits to hand over is lost.
    systemd.user.services.emacs = lib.mkIf config.services.emacs.enable {
      Service.TimeoutStartSec = "10min";
    };

    xdg.desktopEntries.org-protocol = lib.mkIf config.dotfiles.programs.emacs.orgProtocol.enable {
      name = "org-protocol";
      comment = "handle org-protocol:// urls with emacsclient";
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
}
