# このリポジトリの file を手入れする道具。`nix fmt` が直し、check が、直す所の
# 残っていないことを確かめる。`nix develop` の shell には、formatter と、editor が
# ここの file に対して動かすものが入っている。
{ self, treefmt-nix, ... }:
{
  imports = [ treefmt-nix.flakeModule ];
  perSystem =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      # treefmt と editor の両方が動かす formatter の、設定。
      dprint = {
        lineWidth = 100;
        useTabs = true;
        typescript = {
          quoteStyle = "alwaysSingle";
          quoteProps = "asNeeded";
          useBraces = "always";
          bracePosition = "sameLineUnlessHanging";
          singleBodyPosition = "sameLine";
          trailingCommas = "always";
          operatorPosition = "nextLine";
          "binaryExpression.linePerExpression" = true;
          "memberExpression.linePerExpression" = true;
          "enumDeclaration.memberSpacing" = "newLine";
          semicolons = "always";
        };
        markdown = {
          textWrap = "maintain";
          emphasisKind = "asterisks";
        };
        plugins = pkgs.dprint-plugins.getPluginList (
          plugins: with plugins; [
            dprint-plugin-json
            dprint-plugin-markdown
            dprint-plugin-typescript
          ]
        );
      };
      stylua = {
        indent_width = 3;
        quote_style = "AutoPreferSingle";
        call_parentheses = "None";
        collapse_simple_statement = "Always";
        sort_requires.enabled = true;
      };
      nufmt = {
        indent = 3;
        indent_char = "tab";
        line_length = 80;
        margin = 0;
      };
      # `name` を、`flag` で `settings` を渡して動かす。
      editorTool =
        name: flag: settings:
        pkgs.writeShellApplication {
          inherit name;
          text = ''
            exec ${lib.getExe pkgs.${name}} ${flag} ${settings} "$@"
          '';
        };
    in
    {
      treefmt = {
        projectRootFile = ".git/config";
        # treefmt-nix の check は、新しい Git のリポジトリに source を commit し、
        # treefmt を動かし、変わった所を `git diff` で見つける。`path:` の flake は
        # `.git` も写すので、check は、そのリポジトリをそのまま使う。すると、
        # working copy に変更がないときに、commit するものがなく、check が失敗する。
        projectRoot = builtins.path {
          name = "source";
          path = self.outPath;
          filter = path: _type: baseNameOf path != ".git";
        };
        programs = {
          deadnix.enable = true;
          statix.enable = true;
          nixfmt = {
            enable = true;
            # 上の 2 つが直した後の file を整える。
            priority = 1;
          };
          dprint = {
            enable = true;
            includes = [
              "*.json"
              "*.jsonc"
              "*.md"
              "*.ts"
            ];
            settings = dprint;
          };
          stylua = {
            enable = true;
            settings = stylua;
          };
          tombi.enable = true;
        };
        # treefmt-nix には、nufmt の module がない。
        settings.formatter.nufmt = {
          command = lib.getExe pkgs.nufmt;
          options = [
            "--config"
            "${pkgs.writeText "nufmt.nuon" (builtins.toJSON nufmt)}"
          ];
          includes = [ "*.nu" ];
        };
      };

      checks =
        lib.mapAttrs
          (
            name: command:
            pkgs.runCommandLocal "${name}-check"
              {
                nativeBuildInputs = [ pkgs.${name} ];
                src = self.outPath;
              }
              ''
                cd "$src"
                ${command}
                touch "$out"
              ''
          )
          {
            # `nix/layers/` の書き方のうち、option の形では止められないもの
            # （`lint/`）。
            ast-grep = "ast-grep scan";
            # `nix fmt` では直せない指摘もある。
            statix = "statix check .";
          };

      devShells.default = pkgs.mkShell {
        name = "dotfiles-maintenance";
        inputsFrom = [ config.treefmt.build.devShell ];
        packages = [
          (pkgs.symlinkJoin {
            name = "dotfiles-formatter-tools";
            paths = [
              (editorTool "dprint" "--config" ((pkgs.formats.json { }).generate "dprint.json" dprint))
              (editorTool "stylua" "--config-path" ((pkgs.formats.toml { }).generate "stylua.toml" stylua))
            ];
          })
          pkgs.nixd
          pkgs.typescript-language-server
          pkgs.lua-language-server
          pkgs.vscode-langservers-extracted
        ];
      };
    };
}
