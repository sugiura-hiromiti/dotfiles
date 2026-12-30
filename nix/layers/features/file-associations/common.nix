# file の種類と URL scheme を開く、既定の app。Host が handler を選んで
# いない分類には、自動の既定（`values.nix`）を使う。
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
      # `choices` は、platform ごとの、選べる Program。型のエラーに出るのは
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
            ${opens} を既定で開く Program。null なら、自動の既定に任せる。

            選んだ Program は要求もするので、自動の既定によって、その Program の
            ほかの分類でも既定になる（mpv なら、`video` と `audio` と、Linux の
            `image`）。`autoDefaults.enable = false` で止められる。
          ''
          + lib.optionalString (limits != "") "\n${limits}";
        };
    in
    {
      options.dotfiles.features.file-associations = {
        handlers = {
          video = handler {
            opens = "動画の file";
            choices = {
              linux = [ "mpv" ];
              darwin = [ "mpv" ];
            };
          };
          audio = handler {
            opens = "音声の file";
            choices = {
              linux = [ "mpv" ];
              darwin = [ "mpv" ];
            };
          };
          image = handler {
            opens = "画像の file";
            choices.linux = [ "mpv" ];
            limits = "Darwin では選べない。mpv の app が、画像を宣言していないため。";
          };
          browser = handler {
            opens = "web page と HTTP(S) の URL";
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
            limits = "Darwin では、qutebrowser を選べない。その app が、document type も URL scheme も宣言していないため。";
          };
          directory = handler {
            opens = "directory";
            choices.linux = [ "yazi" ];
            limits = "Darwin では選べない。Yazi を terminal の中で開くには、xdg-terminal-exec が要るため。";
          };
          textEditor = handler {
            opens = "plain text の file";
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
            handler を選んでいない分類で、効いている Program を既定にするかどうか。
            どの分類で何が既定になるかは、
            `nix/layers/features/file-associations/values.nix` にある。false なら、
            handler と、Org Protocol と、Host が書いた MIME type だけを使う。
          '';
        };
      };

      config.dotfiles.features.file-associations.requests.terminal = lib.mkIf (
        cfg.handlers.directory != null
      ) "dotfiles.features.file-associations.handlers.directory が、Terminal=true の desktop entry を開く";
    };
}
