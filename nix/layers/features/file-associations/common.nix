# Feature の file-associations。file の種類と URL scheme を開く、既定の app。
# Host は、分類ごとの handler を、どの構成にも共通に選ぶ。
# 選んでいない分類には、自動の既定（`values.nix`）を使う。`home/` の file は、
# handler を要求し、既定を base に渡す。渡す file は、Linux と Darwin に
# 1 つずつある。
{
  layers.features.file-associations.common =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.dotfiles.features.file-associations;
      platform = pkgs.stdenv.hostPlatform.parsed.kernel.name;
      # `choices` は、platform ごとに、選べる Program を並べる。
      # ほかの Program は、型のエラーになる。エラーに出るのは
      # 選べるものだけなので、ある platform で選べるものが少ない理由は、
      # description に書く（`limits`）。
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
      options.dotfiles.features.file-associations = {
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

      config.dotfiles.features.file-associations.requests.terminal = lib.mkIf (
        cfg.handlers.directory != null
      ) "dotfiles.features.file-associations.handlers.directory opens a desktop entry with Terminal=true";
    };
}
