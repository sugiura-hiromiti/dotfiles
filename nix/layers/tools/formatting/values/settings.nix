# The settings of the formatters that both treefmt and the editors run.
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
        semiColons = "always";
      };
      markdown = {
        textWrap = "maintain";
        emphasisKind = "asterisks";
      };
      yaml = {
        quotes = "preferSingle";
        formatComments = true;
        indentWidth = 2;
      };
      plugins = pkgs.dprint-plugins.getPluginList (
        plugins: with plugins; [
          dprint-plugin-json
          dprint-plugin-markdown
          dprint-plugin-typescript
          g-plane-pretty_yaml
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
