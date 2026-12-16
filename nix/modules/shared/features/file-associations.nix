{ lib, pkgs, ... }:
let
  inherit (import ../../../lib/constructors.nix { inherit lib; }) mkFeature;
  platform = pkgs.stdenv.hostPlatform.parsed.kernel.name;
  # `choices` lists the Programs of each platform. Another Program is a type
  # error, which names only the choices, so the description gives the reason
  # why a platform has fewer of them (`limits`).
  handler =
    {
      opens,
      choices,
      limits ? "",
    }:
    lib.mkOption {
      type = lib.types.nullOr (lib.types.enum (choices.${platform} or [ ]));
      default = null;
      description = ''
        Program that opens ${opens} by default; null leaves them to the
        automatic defaults. The Program chosen here is requested, so it is
        provided, and the automatic defaults then make it the default of its
        other categories too (for mpv, video, audio and, on Linux, image).
        autoDefaults.enable = false stops that.
      ''
      + lib.optionalString (limits != "") "\n${limits}";
    };
in
{
  imports = [
    # The Features that it requests.
    ./terminal.nix
    (mkFeature {
      name = "fileAssociations";
      description = "default applications for file types and URL schemes";
      gui = true;
      options = {
        handlers = {
          video = handler {
            opens = "video files";
            choices = {
              linux = [ "mpv" ];
              darwin = [ "mpv" ];
            };
          };
          audio = handler {
            opens = "audio files";
            choices = {
              linux = [ "mpv" ];
              darwin = [ "mpv" ];
            };
          };
          image = handler {
            opens = "image files";
            choices.linux = [ "mpv" ];
            limits = ''
              Darwin has no choice, because the app of mpv does not declare
              images.
            '';
          };
          browser = handler {
            opens = "web pages and HTTP(S) URLs";
            choices = {
              linux = [
                "firefox"
                "glide"
                "qutebrowser"
              ];
              darwin = [
                "firefox"
                "glide"
              ];
            };
            limits = ''
              Darwin does not have qutebrowser, whose app declares neither
              document types nor URL schemes.
            '';
          };
          directory = handler {
            opens = "directories";
            choices.linux = [ "yazi" ];
            limits = ''
              Darwin has no choice, because Yazi needs xdg-terminal-exec to
              open in a Terminal.
            '';
          };
          textEditor = handler {
            opens = "plain text files";
            choices = {
              linux = [ "emacs" ];
              darwin = [ "emacs" ];
            };
          };
        };
        autoDefaults.enable = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = ''
            Whether the provided Programs become the defaults of their
            categories: mpv for video, audio and image, the Browser that
            desktop integration selects, Yazi for directories while
            xdg-terminal-exec opens it in the Terminal, and Emacs for plain
            text. On Darwin, image and directory have no default, and neither
            does browser while Qutebrowser is selected. A Program that a
            handler requests becomes the automatic default of its other
            categories too. false keeps only the handlers, the Org Protocol
            entry and the MIME types written by the Host.
          '';
        };
      };
      requests =
        { handlers, ... }:
        {
          terminal = lib.mkIf (
            handlers.directory != null
          ) "dotfiles.features.fileAssociations.handlers.directory opens a desktop entry with Terminal=true";
        };
    })
  ];
}
