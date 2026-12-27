# flake の出力（`default.nix` の 3・4.1）。option `outputs` に集め、
# `flake-parts.nix` が flake-parts に渡す。
#
# - `apps`・`checks`・`devShells`（名前ごと）と `formatter`：どれも、
#   `pkgs`（platform の package）を受け取って、中身を返す関数。
# - `flake`：platform を持たない出力。名前ごとに持つ。
#
# 道具の option のうち出力を持つものと、テストは、ここで 1 つずつ
# module になる。名前は、file の path から分かる（`layers.nix`）。
# だから、file の誤りは、その file の出力だけを止める。2 つの file が同じ
# 出力を書いたときも、その出力だけが止まる（4.3）。道具の file は、
# 次のものを渡す。
#
# - `apps/<名前>.nix`・`checks/<名前>.nix`・`devShells/<名前>.nix`・
#   `formatter.nix`：flake の出力の中身。platform ごとに作る。
# - `outputs/<名前>.nix`：出力 `<名前>`。
#
# checks は、テストも持つ（4.5）。テストがあるのは、Linux の checks だけ。
# 評価するだけのテストは、どの platform でも結果が同じで、ほかのテストは、
# Linux の program や VM を動かすから。すべての platform で動かす道具の
# テストは、道具の `checks` に置く。
#
# - `library/tests/<名前>.nix` は、`library.tests.<名前>` に、テストが通れば
#   `true` になる値を書く。check `library-<名前>` になる。
# - 単位の `tests/<名前>.nix` は、`pkgs` を受け取って、テストの derivation を
#   返す関数を書く。check `<層>-<単位>-<名前>` になる。名前が `-vm` で
#   終わるものは、VM のテスト。
# - `loader` は、仕組みのテスト（`tests/`）。
# - `loader-files` は、単位の `.nix` のうちに、単位の option をどれも
#   指さず、仕組みが読まないものがあると止まる（4.1）。
#
# check `non-vm` は、CI のために、VM の要らない check をすべて持つ。
# VM の要る check の名前は、`-vm` で終わる。
#
# `libraryTests` は、library のテストの名前。`items` は、単位の file が
# 書くもので、`unread` は、単位の file のうち、仕組みが読まないものに
# ついての文（`layers.nix`）。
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
          throw "The output `${lib.showOption (lib.remove "<function body>" (lib.tail location))}` is written by ${
            quote (map (definition: toString definition.file) definitions)
          }, but an output has one writer. A tool gives its output a name that no other has, and the configurations of the flake come from the Hosts (nix/loader/default.nix 4.1).";
    };

  # platform ごとの出力 `what` の option。中身の型は `type`。
  ofPlatform =
    what: type:
    lib.mkOption {
      type = lib.types.functionTo (lib.types.lazyAttrsOf (written type));
      default = _: { };
      description = "The ${what} of the flake for `pkgs`, by name.";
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
            description = "The formatter of the flake for `pkgs`.";
          };
          flake = lib.mkOption {
            type = lib.types.lazyAttrsOf (written lib.types.raw);
            default = { };
            description = "The outputs of the flake that are of no platform, or that hold their platforms themselves, by name.";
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
                    throw "`library.tests.${name}` is not `true`, but a test of the library is `true` when it passes (nix/loader/outputs.nix)."
                )
              )
            ) libraryTests
          )
        );
      }
    )
  ];
}
