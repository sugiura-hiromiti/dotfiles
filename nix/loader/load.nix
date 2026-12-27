# 仕組み（`default.nix` の 3）の中心。仕組みが読み込む `.nix` の file を
# 値として受け取るので、テストは偽の file を渡せる。ほかに、
# flake の input と、今ある deployment の報告の path（`reports`）を受け取り、
# flake 側の module を返す。単位から構成を作るのは `assembly.nix`、
# flake の出力を集めるのは `outputs.nix`。
#
# `entries` は、`.nix` の file ごとに 1 つの項目 { file, value } を、
# `nix/` より下の path を名前にして持つ。`file` はメッセージに出す名前、
# `value` は file を評価した値。`layers/` の下の file は単位（`layers.nix`）、
# `exception/` の下の file は exception（`exception.nix`）で、exception の
# file は単位の file に加わる。`library/<名前>.nix` と、`library/<名前>/` の
# 下のすべての `.nix` は、どの単位の知識でもない関数と値を、
# `library.<名前>` に書く。library はどの単位にも依存しないので（4.2）、
# 受け取るのは `lib` と、`library` だけを持つ `config`。`library/tests/` の
# file は、自分と同じ名前のテスト `library.tests.<テスト>` を書く。
# 単位のテスト（`layers.nix`）と同じく、file を読まなくても、テストの名前が
# 分かる。ほかの所にある file は、どこにも属さない。`layers.nix` が、単位の
# どれにも入らない file として止める（4.1）。
#
# file の読み方は、`file.nix` にある。file が受け取る引数（4.3）と、
# path が指す、file が書く option（4.1）。file は、その option が
# 使われるときに読む。だから、評価できない file や規則を破る file は、
# それを使う評価だけを止める（4.3）。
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
        description = "Functions and values that are no unit's knowledge and do not change with the configuration, by entry (nix/loader/default.nix 3). The files of an entry merge key by key.";
      };
    }
  ];
}
