# flake の出力（`default.nix` の 3・4.1）。option `outputs` に集め、
# `flake-parts.nix` が flake-parts に渡す。`apps`・`checks`・`devShells`・
# `formatter` は、`pkgs` を受け取って中身を返す関数。`flake` は、ここで
# platform ごとに分けない出力。
#
# 道具は、中身を、`apps/<名前>.nix`・`checks/<名前>.nix`・
# `devShells/<名前>.nix`・`formatter.nix` に書き、ほかの出力を、
# `outputs/<名前>.nix` に書く。名前は、file を読まなくても、path から分かる
# （`layers.nix`）。だから、file の誤りも、2 つの file が同じ出力を書いた
# ことも、その出力だけを止める（4.3）。
#
# checks は、テストも持つ（4.5）。テストがあるのは、Linux の checks だけ。
# 評価するだけのテストは、どの platform でも結果が同じで、ほかのテストは、
# Linux の program や VM を動かすから。すべての platform で動かす道具の
# テストは、道具の `checks` に置く。
#
# - `library-<名前>`：`library/tests/<名前>.nix` が `library.tests.<名前>` に
#   書く値。テストが通れば `true` になる。
# - `<層>-<単位>-<名前>`：単位の `tests/<名前>.nix` が書く、`pkgs` を受け取って
#   derivation を返す関数。VM のテストの名前は、`-vm` で終える。
# - `loader`：仕組みのテスト（`tests/`）。
# - `loader-files`：仕組みが読まない `.nix` が単位にあると、止まる（4.1）。
# - `non-vm`：VM の要らない check のすべて。CI が使う。
#
# `items` は、単位の file が書く出力。`unread` は、仕組みが読まない file に
# ついての文（どちらも `layers.nix` が返す）。`libraryTests` は、library の
# テストの名前。
#
# 届かない所。`flake.nix` に直接書いた出力は、ここを通らない。
{ lib }:
{
  items,
  unread,
  libraryTests,
}:
let
  inherit (import ./file.nix { inherit lib; }) quote;

  onLinux = given: pkgs: lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux (given pkgs);

  # `layer` の単位 `name` の option `option` が持つ出力の module。
  itemModule =
    {
      layer,
      name,
      option,
    }:
    { config, ... }:
    let
      at = [
        "layers"
        layer
        name
      ]
      ++ option;
      value = lib.getAttrFromPath at config;
      output = lib.head option;
      item = lib.last option;
    in
    {
      _file = lib.showOption at;
      outputs =
        if output == "tests" then
          {
            checks = onLinux (pkgs: {
              "${layer}-${name}-${item}" = value pkgs;
            });
          }
        else if output == "outputs" then
          { flake.${item} = value; }
        else if output == "formatter" then
          { formatter = value; }
        else
          { ${output} = pkgs: { ${item} = value pkgs; }; };
    };

  # 出力 1 つの型。`type` と同じで、書き手が 2 つあるときのエラーだけが違う
  # （4.1）。module system のエラーは、それぞれの値を表示する。構成を表示する
  # には、それを丸ごと評価するので、途中の別のエラーが出てしまう。
  written =
    type:
    type
    // {
      merge =
        location: definitions:
        if lib.length definitions == 1 then
          type.merge location definitions
        else
          throw "出力 `${lib.showOption (lib.remove "<function body>" (lib.tail location))}` を ${
            quote (map (definition: toString definition.file) definitions)
          } が書いている。出力の書き手は 1 つだけ。道具は、ほかにない名前を付ける。構成の出力は、Host から作る（nix/loader/default.nix 4.1）。";
    };

  # platform ごとの出力 `what` の option。中身の型は `type`。
  ofPlatform =
    what: type:
    lib.mkOption {
      type = lib.types.functionTo (lib.types.lazyAttrsOf (written type));
      default = _: { };
      description = "flake の ${what}。`pkgs` を受け取り、名前で引くものを返す関数。";
    };
in
{
  imports = map itemModule items ++ [
    (
      { config, ... }:
      {
        _file = ./outputs.nix;
        options.outputs = {
          apps = ofPlatform "apps" lib.types.raw;
          checks = ofPlatform "checks" lib.types.package // {
            # `non-vm` は、merge が済んだ checks を持つので、
            # その後から加える。横に並べて定義すると、checks をもう
            # 一度評価することになる。
            apply =
              checksFor: pkgs:
              let
                checks = checksFor pkgs;
              in
              lib.attrsets.unionOfDisjoint checks {
                non-vm = pkgs.linkFarm "non-vm-checks" (
                  lib.filterAttrs (name: _: !lib.hasSuffix "-vm" name) checks
                );
              };
          };
          devShells = ofPlatform "devShells" lib.types.package;
          formatter = lib.mkOption {
            type = lib.types.functionTo (written lib.types.package);
            description = "flake の formatter。`pkgs` を受け取って返す関数。";
          };
          flake = lib.mkOption {
            type = lib.types.lazyAttrsOf (written lib.types.raw);
            default = { };
            description = "仕組みが platform ごとに分けない、flake の出力。名前で引く。";
          };
        };
        config.outputs.checks = onLinux (
          pkgs:
          {
            loader = import ./tests { inherit lib pkgs; };
            loader-files = lib.throwIf (unread != [ ]) (lib.concatStringsSep "\n" unread) (
              pkgs.runCommandLocal "loader-files" { } ''touch "$out"''
            );
          }
          // lib.listToAttrs (
            map (
              name:
              lib.nameValuePair "library-${name}" (
                pkgs.runCommandLocal "library-${name}" { } (
                  if config.library.tests.${name} == true then
                    ''touch "$out"''
                  else
                    throw "`library.tests.${name}` が `true` でない。library のテストは、通れば `true` になる（nix/loader/outputs.nix）。"
                )
              )
            ) libraryTests
          )
        );
      }
    )
  ];
}
