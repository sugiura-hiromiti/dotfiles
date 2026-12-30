# login の console。kernel の console は日本語を表示できないので、kmscon に
# 替える。起動中と installer の画面は kernel の console のままなので、そこに
# 出す message は、英語で書く。
{
  layers.base.console.nixos =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.dotfiles.base.console;
      inherit (config.console) colors;
      # kmscon での色の名前。kernel の console の 16 色と、同じ順に並べる。
      names = [
        "black"
        "red"
        "green"
        "yellow"
        "blue"
        "magenta"
        "cyan"
        "light-grey"
        "dark-grey"
        "light-red"
        "light-green"
        "light-yellow"
        "light-blue"
        "light-magenta"
        "light-cyan"
        "white"
      ];
      # `303446` を `48,52,70` にする。
      rgb =
        color:
        lib.concatMapStringsSep "," (start: toString (lib.fromHexString (lib.substring start 2 color))) [
          0
          2
          4
        ];
    in
    {
      options.dotfiles.base.console = {
        enable = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "login の console に kmscon を使うかどうか。使わなければ、kernel の console になる。";
        };

        loginTemplate = lib.mkOption {
          type = lib.types.str;
          readOnly = true;
          description = "login の prompt を出す、systemd の template の名前（`@` の前）。base の単位 `boot` が読む。";
        };
      };

      config = lib.mkMerge [
        {
          # service から求めるので、誰が有効にしても合う。
          dotfiles.base.console.loginTemplate = if config.services.kmscon.enable then "kmsconvt" else "getty";
        }

        (lib.mkIf cfg.enable {
          services.kmscon = {
            enable = true;
            # kernel の console と同じ色にする。文字は 7 番、背景は 0 番の色。
            config = lib.mkIf (colors != [ ]) (
              {
                palette = "custom";
                palette-foreground = rgb (lib.elemAt colors 7);
                palette-background = rgb (lib.elemAt colors 0);
              }
              // lib.listToAttrs (
                lib.zipListsWith (name: color: lib.nameValuePair "palette-${name}" (rgb color)) names colors
              )
            );
          };

          # display manager も tty1 を使う。上流の unit は、getty だけを止める。
          # `systemd.services` には書けない。template と同じ名前の file になり、
          # template の設定を隠す。
          systemd.packages = [
            (pkgs.writeTextDir "lib/systemd/system/kmsconvt@tty1.service.d/display-manager.conf" ''
              [Unit]
              Conflicts=display-manager.service
              Before=display-manager.service
            '')
          ];
        })
      ];
    };
}
