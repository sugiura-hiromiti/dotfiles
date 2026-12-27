# treefmt with the settings of the repository, as treefmt-nix builds it:
# `wrapper` runs it, `check` checks a source, and `devShell` holds it with its
# formatters.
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

        # Generated completions are kept as-is; formatter output is not stable.
        settings = {
          global.excludes = [
            # actions.nix is the sole owner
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

          # dprint rewrites TOML schema directives such as #:schema; taplo preserves them.
          # taplo.enable = true;
        };
      };
    in
    (treefmt-nix.lib.evalModule pkgs configuration).config.build;
}
