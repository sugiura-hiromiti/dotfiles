# home directory の中の、どの target にも共通の場所。`~/dotfiles` や
# `~/.config` や `~/Downloads` の下の path は、直接書かずに、
# これらの option を読む。
{
  layers.base.paths.common =
    { config, lib, ... }:
    let
      cfg = config.dotfiles.base.paths;
      inherit (config.dotfiles.base) identity users;
    in
    {
      options.dotfiles.base.paths = {
        homeDirectory = lib.mkOption {
          type = lib.types.str;
          default = users.accounts.${identity.account}.homeDirectory;
          defaultText = lib.literalMD "`dotfiles.base.users.accounts` にある、構成の account の home directory";
          readOnly = true;
          description = "構成の account（system では primary account）の home directory。";
        };

        repository = lib.mkOption {
          type = lib.types.str;
          default = "${cfg.homeDirectory}/dotfiles";
          description = "このリポジトリを置く directory の、絶対 path。";
        };

        downloads = lib.mkOption {
          type = lib.types.str;
          default = "${cfg.homeDirectory}/Downloads";
          description = "download した file を置く directory。";
        };

        # 値は、XDG Base Directory Specification の既定のとおり。
        # `binHome` は仕様になく、Home Manager が一緒に export する。
        configHome = lib.mkOption {
          type = lib.types.str;
          default = "${cfg.homeDirectory}/.config";
          description = "設定の base directory（`XDG_CONFIG_HOME`）。";
        };

        dataHome = lib.mkOption {
          type = lib.types.str;
          default = "${cfg.homeDirectory}/.local/share";
          description = "data の base directory（`XDG_DATA_HOME`）。";
        };

        stateHome = lib.mkOption {
          type = lib.types.str;
          default = "${cfg.homeDirectory}/.local/state";
          description = "state の base directory（`XDG_STATE_HOME`）。";
        };

        cacheHome = lib.mkOption {
          type = lib.types.str;
          default = "${cfg.homeDirectory}/.cache";
          description = "cache の base directory（`XDG_CACHE_HOME`）。";
        };

        binHome = lib.mkOption {
          type = lib.types.str;
          default = "${cfg.homeDirectory}/.local/bin";
          description = "実行 file の directory（`XDG_BIN_HOME`）。";
        };

        mediaDirectory = lib.mkOption {
          type = lib.types.str;
          default = "${cfg.downloads}/media";
          description = "画像や動画を置く directory。";
        };

        workspaceRoot = lib.mkOption {
          type = lib.types.str;
          default = "${cfg.downloads}/awa";
          description = "作業用の directory と、clone したリポジトリを置く directory。";
        };
      };
    };
}
