args@{
  lib,
  pkgs,
  config,
  ...
}:
let
  cfg = config.dotfiles.features.desktopIntegration;
  chooser = cfg.termfilechooser;
  fileManager = chooser.fileManager.package;
  terminal = config.dotfiles.features.terminal;
  selected = lib.elem "termfilechooser" cfg.portal.selectedProviders;
  # A Home embedded in NixOS relies on the system portal service.
  system = if (args.osClass or null) == "nixos" then args.osConfig else null;
  selection = ''dotfiles.features.desktopIntegration.fileChooser.provider = "termfilechooser"'';
  provider = terminal.selected;
  termCommand = provider.mkCommand {
    wait = true;
    withCommand = true;
  };
  termfilechooserRuntimePath = lib.makeBinPath [
    fileManager
    provider.package
    pkgs.bash
    pkgs.coreutils
  ];
  termfilechooserWrapper = pkgs.writeShellScript "termfilechooser-yazi-wrapper" ''
    export PATH=${lib.escapeShellArg termfilechooserRuntimePath}
    # The daemon appends its own terminal argv after these six inputs. Replace
    # that tail with the selected provider's waiting command; setting TERMCMD
    # here would be too late for the daemon's expansion.
    exec ${chooser.package}/share/xdg-desktop-portal-termfilechooser/yazi-wrapper.sh \
      "$1" "$2" "$3" "$4" "$5" "$6" ${termCommand}
  '';
in
{
  options = {
    dotfiles = {
      features = {
        desktopIntegration = {
          # Adds termfilechooser to the FileChooser choices declared by desktopIntegration.
          fileChooser.provider = lib.mkOption {
            type = lib.types.nullOr (lib.types.enum [ "termfilechooser" ]);
          };
          termfilechooser = {
            package = lib.mkOption {
              type = lib.types.package;
              default = pkgs.xdg-desktop-portal-termfilechooser;
              defaultText = lib.literalExpression "pkgs.xdg-desktop-portal-termfilechooser";
              description = "xdg-desktop-portal-termfilechooser package.";
            };
            fileManager.package = lib.mkOption {
              type = lib.types.nullOr lib.types.package;
              default = config.programs.yazi.package;
              defaultText = lib.literalExpression "config.programs.yazi.package";
              description = ''
                Yazi-compatible package providing bin/yazi with --chooser-file
                and --cwd-file support. Selecting termfilechooser requires a
                non-null package.
              '';
            };
          };
        };
      };
    };
  };
  config = lib.mkMerge [
    {
      # Registered whether or not it is selected; only a selection reads the package.
      dotfiles.portalProviders.termfilechooser.package = chooser.package;
    }
    (lib.mkIf selected {
      assertions = [
        {
          assertion = terminal.enable;
          message = "${selection} requires dotfiles.features.terminal.enable, whose Terminal opens the file manager.";
        }
        {
          assertion = fileManager != null;
          message = "${selection} requires dotfiles.features.desktopIntegration.termfilechooser.fileManager.package, a Yazi-compatible package (default programs.yazi.package).";
        }
      ]
      ++ lib.optional (system != null) {
        assertion = system.xdg.portal.enable;
        message = "${selection} requires the system portal service (osConfig.xdg.portal.enable = true).";
      };
      dotfiles.programs.yazi.requestedBy.desktopIntegration = "${selection} chooses files with Yazi";
      xdg.configFile."xdg-desktop-portal-termfilechooser/config" =
        lib.mkIf (terminal.enable && fileManager != null)
          {
            text = ''
              [filechooser]
              cmd=${termfilechooserWrapper}
              default_dir=$HOME
              open_mode=suggested
              save_mode=suggested
            '';
          };
    })
  ];
}
