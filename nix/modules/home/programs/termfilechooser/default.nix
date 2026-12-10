{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) mkProgram;
  cfg = config.dotfiles.programs.termfilechooser;
  termfilechooserRuntimePath = lib.makeBinPath [
    cfg.fileManager.package
    cfg.terminal.package
    pkgs.bash
    pkgs.coreutils
  ];
  termfilechooserWrapper = pkgs.writeShellScript "termfilechooser-yazi-wrapper" ''
    export PATH=${lib.escapeShellArg termfilechooserRuntimePath}
    # The daemon appends its own terminal argv after these six inputs. Replace
    # that tail with the selected provider's waiting command; setting TERMCMD
    # here would be too late for the daemon's expansion.
    exec ${cfg.package}/share/xdg-desktop-portal-termfilechooser/yazi-wrapper.sh \
      "$1" "$2" "$3" "$4" "$5" "$6" ${cfg.terminal.command}
  '';
in
mkProgram {
  inherit config;
  name = "termfilechooser";
  description = "xdg-desktop-portal-termfilechooser, which chooses files with Yazi in a Terminal";

  options = {
    package = lib.mkOption {
      type = lib.types.package;
      default = pkgs.xdg-desktop-portal-termfilechooser;
      defaultText = lib.literalExpression "pkgs.xdg-desktop-portal-termfilechooser";
      description = "xdg-desktop-portal-termfilechooser package.";
    };
    fileManager.package = lib.mkOption {
      type = lib.types.package;
      description = "Yazi-compatible package providing bin/yazi with --chooser-file and --cwd-file support.";
    };
    terminal = {
      package = lib.mkOption {
        type = lib.types.package;
        description = "Package of the Terminal, which is added to the wrapper's PATH.";
      };
      command = lib.mkOption {
        type = lib.types.str;
        description = ''
          Shell-escaped command that runs the argv appended to it in the
          Terminal, and exits after it.
        '';
      };
    };
  };

  # Registered whether or not it is selected; only a selection reads the package.
  always.dotfiles.portalProviders.termfilechooser.package = cfg.package;

  implementation.xdg.configFile."xdg-desktop-portal-termfilechooser/config".text = ''
    [filechooser]
    cmd=${termfilechooserWrapper}
    default_dir=$HOME
    open_mode=suggested
    save_mode=suggested
  '';
}
