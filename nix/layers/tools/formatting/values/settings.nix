# treefmt と editor の両方が動かす formatter の、設定。
{
  layers.tools.formatting.values.settings = pkgs: {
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
  };
}
