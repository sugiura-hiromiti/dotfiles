# The Provider tables. Each Provider's Program registers itself here, and a
# Feature reads the entry that its selection names.
{ lib, ... }:
let
  table =
    description: options:
    lib.mkOption {
      type = lib.types.attrsOf (lib.types.submodule { inherit options; });
      default = { };
      inherit description;
    };
in
{
  options.dotfiles = {
    browserProviders =
      table
        ''
          Browser Providers, named after their dotfiles.programs entry. The
          choices of dotfiles.features.desktopIntegration.browser.provider name
          them.
        ''
        {
          command = lib.mkOption {
            type = lib.types.str;
            description = ''
              Shell-escaped command that starts the Browser, derived from its
              Program's final package.
            '';
          };
        };

    handlerProviders =
      table
        ''
          Handlers: the Programs that dotfiles.features.fileAssociations can
          make the default application, named after their dotfiles.programs
          entry. The choices of dotfiles.features.fileAssociations.handlers
          name them.
        ''
        {
          desktopId = lib.mkOption {
            type = lib.types.str;
            description = "Desktop file ID of the entry that opens the MIME types below.";
          };
          mimeTypes = lib.mkOption {
            type = lib.types.attrsOf (lib.types.listOf lib.types.str);
            description = ''
              MIME types that the entry opens, by the category of
              dotfiles.features.fileAssociations.handlers (video, audio, image,
              browser, directory or textEditor).
            '';
          };
        };

    portalProviders =
      table
        ''
          Portal Providers: user portal backends that this Home can register,
          named after their .portal file. The choices of a selection option such
          as dotfiles.features.desktopIntegration.fileChooser.provider name them.
        ''
        {
          package = lib.mkOption {
            type = lib.types.package;
            description = ''
              Package providing share/xdg-desktop-portal/portals/<name>.portal,
              the D-Bus service named by its DBusName, and the systemd user
              unit named by that service's SystemdService.
            '';
          };
        };

    terminalProviders =
      table
        ''
          Terminal Providers, named after their dotfiles.programs entry. The
          choices of dotfiles.features.terminal.provider name them.
        ''
        {
          package = lib.mkOption {
            type = lib.types.package;
            description = ''
              Terminal package that the terminal Feature installs. mkCommand
              must derive its executable from this provider's final package
              value.
            '';
          };
          appId = lib.mkOption { type = lib.types.str; };
          desktopId = lib.mkOption {
            type = lib.types.str;
            description = ''
              Desktop file ID of the entry that the Terminal's package
              installs. xdg-terminal-exec starts it for desktop entries with
              Terminal=true.
            '';
          };
          mkCommand = lib.mkOption {
            type = lib.types.functionTo lib.types.str;
            description = ''
              Build a shell-escaped command using this provider's final package.
              Accepts appId (window identity, default null), wait (default false),
              and withCommand (default false). When wait is true, the launcher
              must not exit before the terminal's child command finishes; false
              does not require detaching. When withCommand is true, the command
              must accept child program argv appended by the caller. Ordinary
              interactive launches omit child-command-only flags.
              The function type checks the return value, not these semantics;
              providers must satisfy the same command contract.
            '';
          };
        };
  };
}
