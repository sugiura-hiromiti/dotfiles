{ lib, ... }:
let
  inherit (import ../../../lib/constructors.nix { inherit lib; }) mkFeature;
  handler =
    category: programs:
    lib.mkOption {
      type = lib.types.nullOr (lib.types.enum programs);
      default = null;
      description = ''
        Program that opens ${category} by default; null leaves them to the
        automatic defaults. The Program chosen here is requested, so it is
        provided, and the automatic defaults then make it the default of its
        other categories too (for mpv, video, audio and image).
        autoDefaults.enable = false stops that.
      '';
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
      platforms = [ "linux" ];
      options = {
        handlers = {
          video = handler "video files" [ "mpv" ];
          audio = handler "audio files" [ "mpv" ];
          image = handler "image files" [ "mpv" ];
          browser = handler "web pages and HTTP(S) URLs" [
            "firefox"
            "glide"
            "qutebrowser"
          ];
          directory = handler "directories" [ "yazi" ];
          textEditor = handler "plain text files" [ "emacs" ];
        };
        autoDefaults.enable = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = ''
            Whether the provided Programs become the defaults of their
            categories: mpv for video, audio and image, the Browser that
            desktop integration selects, Yazi for directories while
            xdg-terminal-exec opens it in the Terminal, and Emacs for plain
            text. A Program that a handler requests becomes the automatic
            default of its other categories too. false keeps only the
            handlers, the Org Protocol entry and the MIME types written by the
            Host.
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
