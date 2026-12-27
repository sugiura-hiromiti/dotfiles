# editor が file に対して動かす formatter。`dprint` と `stylua` に、
# treefmt が渡すのと同じ設定を渡す。
{ lib, config }:
{
  layers.tools.formatting.values.editorTools =
    pkgs:
    let
      settings = config.layers.tools.formatting.values.settings pkgs;
      dprintConfig = (pkgs.formats.json { }).generate "dprint.json" settings.dprint;
      styluaConfig = (pkgs.formats.toml { }).generate "stylua.toml" settings.stylua;
    in
    pkgs.symlinkJoin {
      name = "dotfiles-formatter-tools";
      paths = [
        (pkgs.writeShellApplication {
          name = "dprint";
          text = ''
            exec ${lib.getExe pkgs.dprint} --config ${dprintConfig} "$@"
          '';
        })
        (pkgs.writeShellApplication {
          name = "stylua";
          text = ''
            exec ${lib.getExe pkgs.stylua} --config-path ${styluaConfig} "$@"
          '';
        })
      ];
    };
}
