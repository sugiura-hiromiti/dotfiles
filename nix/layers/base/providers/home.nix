# Provider の表。Provider の Program は、それぞれ自分をここに登録し、
# Feature は、自分の選択が名指す項目を読む。
#
# どの Host も選んでいない Provider を残しているのは、意図どおり。
# Host は、選択を変えるだけで、いつでも切り替えられる。
# 選ばれていないからといって、消さない。
{
  layers.base.providers.home =
    { lib, ... }:
    let
      table =
        description: options:
        lib.mkOption {
          type = lib.types.attrsOf (lib.types.submodule { inherit options; });
          default = { };
          inherit description;
        };

      # Program が、1 つの platform のために登録するもの。
      registration =
        description: options:
        lib.mkOption {
          type = lib.types.nullOr (lib.types.submodule { inherit options; });
          default = null;
          inherit description;
        };

      # Handler が開くものを並べる option。
      byCategory = description: {
        type = lib.types.attrsOf (lib.types.listOf lib.types.str);
        description = ''
          ${description}, by the category of
          dotfiles.features.file-associations.handlers (video, audio, image,
          browser, directory or textEditor).
        '';
      };
    in
    {
      options.dotfiles.base.providers = {
        browser =
          table
            ''
              Browser Providers, named after their dotfiles.programs entry. The
              choices of dotfiles.features.desktop-integration.browser.provider name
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

        handler =
          table
            ''
              Handlers: the Programs that dotfiles.features.file-associations can
              make the default application, named after their dotfiles.programs
              entry. The choices of dotfiles.features.file-associations.handlers
              name them.
            ''
            {
              linux =
                registration
                  ''
                    The desktop entry that becomes the default on Linux. null when
                    the Program does not become a default there.
                  ''
                  {
                    desktopId = lib.mkOption {
                      type = lib.types.str;
                      description = "Desktop file ID of the entry that opens the MIME types below.";
                    };
                    mimeTypes = lib.mkOption (byCategory "MIME types that the entry opens");
                  };
              darwin =
                registration
                  ''
                    The app that becomes the default on macOS. null when the
                    Program does not become a default there.
                  ''
                  {
                    app = lib.mkOption {
                      type = lib.types.pathInStore;
                      description = "The .app that opens the file types and URL schemes below. The Program installs it.";
                    };
                    types = lib.mkOption (
                      byCategory "File types that the app opens, each a file extension with its dot or a uniform type identifier"
                      // {
                        default = { };
                      }
                    );
                    schemes = lib.mkOption (byCategory "URL schemes that the app opens" // { default = { }; });
                  };
            };

        portal =
          table
            ''
              Portal Providers: user portal backends that this Home can register,
              named after their .portal file. The choices of a selection option such
              as dotfiles.features.desktop-integration.fileChooser.provider name them.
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

        terminal =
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
    };
}
