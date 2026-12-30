# 仕組み（`default.nix` の 3）の中心。`.nix` の file を値として受け取り
# （だから、テストは偽の file を渡せる）、flake 側の module を返す。
#
# `entries` は、`nix/` より下の path を名前にして、file ごとに
# { file, value } を持つ。`file` はメッセージに出す名前、`value` は file を
# 評価した値。file の行き先は、path で決まる。
#
# - `layers/` の下：単位（`layers.nix`）。
# - `exception/` の下：exception（`exception.nix`）。単位の file に加わる。
# - `library/<名前>.nix` と `library/<名前>/` の下：`library.<名前>` を書く。
#   受け取るのは、`lib` と、`library` だけを持つ `config`（4.2）。
# - `library/tests/<名前>.nix`：library のテスト。`library.tests.<名前>` を
#   書く。
# - ほかの所：`layers.nix` が、どの単位にも入らない file として止める（4.1）。
#
# file は、それが書く option が使われるときに読む。だから、評価できない file や
# 規則を破る file は、それを使う評価だけを止める（4.3）。
#
# `reports` は、今ある deployment の報告の path（`assembly.nix`）。
{ lib }:
{
  entries,
  inputs,
  reports,
}:
let
  inherit (import ./file.nix { inherit lib; }) call returns;

  # `directory/` の下の file の項目。
  below = directory: lib.filterAttrs (path: _: lib.hasPrefix "${directory}/" path) entries;

  exception = import ./exception.nix { inherit lib; } {
    entries = below "exception";
    inherit inputs;
  };

  layers = import ./layers.nix { inherit lib; } {
    entries =
      lib.mapAttrsToList (path: entry: entry // { inherit path; }) (
        removeAttrs entries (lib.attrNames (below "library" // below "exception"))
      )
      ++ exception.layers;
    inherit inputs;
  };

  # `path` にある library の file が書く option の path。
  libraryOption =
    path:
    let
      parts = lib.splitString "/" (lib.removeSuffix ".nix" path);
      entry = lib.take 2 parts;
    in
    entry ++ lib.optional (isTest entry) (lib.last parts);
  isTest = option: lib.elemAt option 1 == "tests";

  # `path` にある library の file の module。
  libraryModule =
    path: entry:
    let
      option = libraryOption path;
    in
    { config, ... }:
    lib.setAttrByPath option (
      returns entry.file option (
        call entry.file {
          inherit lib;
          config = { inherit (config) library; };
        } entry.value
      )
    )
    // {
      _file = entry.file;
    };
in
{
  imports = lib.mapAttrsToList libraryModule (below "library") ++ [
    layers.module
    exception.module
    (import ./assembly.nix { inherit lib; } { inherit inputs reports; })
    (import ./outputs.nix { inherit lib; } {
      inherit (layers) items unread;
      libraryTests = map lib.last (
        lib.filter isTest (map libraryOption (lib.attrNames (below "library")))
      );
    })
    {
      _file = ./load.nix;
      options.library = lib.mkOption {
        type = lib.types.lazyAttrsOf (lib.types.lazyAttrsOf lib.types.raw);
        default = { };
        description = "どの単位の知識でもなく、構成によって変わらない関数と値。名前で引く（nix/loader/default.nix 3）。1 つの名前に file がいくつかあれば、key ごとに合わせる。";
      };
    }
  ];
}
