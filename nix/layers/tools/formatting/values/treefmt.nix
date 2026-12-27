# このリポジトリの設定を渡した treefmt を、treefmt-nix が build したもの。
# `wrapper` は treefmt を動かし、`check` は source を確かめる。
# `devShell` には、treefmt とその formatter が入っている。
{
  lib,
  config,
  treefmt-nix,
}:
{
  layers.tools.formatting.values.treefmt =
    pkgs:
    let
      settings = config.layers.tools.formatting.values.settings pkgs;
      nufmtConfig = pkgs.writeText "nufmt.nuon" (
        builtins.toJSON {
          indent = 3;
          indent_char = "tab";
          line_length = 80;
          margin = 0;
        }
      );
      configuration = {
        projectRootFile = ".git/config";

        settings = {
          global.excludes = [
            # 書くのは actions.nix だけ。
            ".github/workflows/**"
          ];
          formatter = {
            tombi = {
              command = lib.getExe pkgs.tombi;
              options = [
                "format"
                "--offline"
              ];
              includes = [ "*.toml" ];
            };
            nufmt = {
              command = lib.getExe pkgs.nufmt;
              options = [
                "--config"
                "${nufmtConfig}"
              ];
              includes = [ "*.nu" ];
            };
          };
        };

        programs = {
          dprint = {
            enable = true;
            includes = [
              "*.json"
              "*.jsonc"
              "*.md"
              "*.yaml"
              "*.yml"
              "*.ts"
            ];
            settings = settings.dprint;
          };

          nixfmt = {
            enable = true;
            package = pkgs.nixfmt;
          };

          stylua = {
            enable = true;
            settings = settings.stylua;
          };

          # dprint は、#:schema のような、TOML の schema の指定を書き換える。
          # taplo は、それを残す。
          # taplo.enable = true;
        };
      };
    in
    (treefmt-nix.lib.evalModule pkgs configuration).config.build;
}
