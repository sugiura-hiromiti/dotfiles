# flake 側の層（`default.nix` の 3・4.1・4.2・4.3）。
#
# 単位は、`layers/<層>/<名前>/` という directory。その `<option>.nix` と、
# `<option>/` の下のすべての `.nix` は、`layers.<層>.<名前>.<option>` を書く。
#
# - `values`：どの単位にもある。key ごとに merge される。
# - class（`home`・`nixos`・`darwin`・`common`）：道具を除く単位にある。
#   file ごとに 1 つの module を持つ list で、長さは、file を読まなくても
#   分かる。module は、構成の中で、単位の規則を守る（`configuration.nix`）。
# - `interface`：Host・Feature・Program にある。仕組みは、ここから、Feature と
#   Program のスイッチ（`interface.nix`）と、Host の構成（`hosts.nix`）を作る。
# - `formatter`：道具にある。flake の formatter。
# - `tests`（どの単位にもある）と、道具の `apps`・`checks`・`devShells`・
#   `outputs`：`<option>/<項目>.nix` が、自分と同じ名前の項目を 1 つだけ書く。
#
# `outputs.nix` は、最後の 2 つから、flake の出力を作る。項目の名前は、file を
# 読まなくても分かるので、file の誤りは、その file が書く出力だけを止める
# （4.3）。
#
# 仕組みが読まない `.nix` は、黙って捨てずに（4.1）、次のものを止める。
#
# - 単位の option をどれも指さない、単位の `.nix`：その単位と、check
#   `loader-files`（`outputs.nix`）。道具の file は、その道具の出力をだれも
#   使わなければ、check でしか気付かれない。単位の `interface` は止めない。
#   仕組みは、すべての Host の `interface` から構成の一覧を作るので、止めると、
#   ほかの Host の構成まで止まる（4.3）。
# - どの単位にも入らない `.nix`：道具を除くすべての層。devShell と
#   formatter は、道具にあるので、止まらない（4.3）。
#
# 単位の file が受け取るのは、`lib` と、`config` と、`self` を除く input
# （1 つずつ名前で受け取る。4.3）。`config` で読めるのは、library と、自分の
# 単位のすべてと、同じ層のほかの単位と下の層の `values` と class（4.2）。
# 道具は、リポジトリと構成から出力を作るので、flake の source（`source`）と
# 出力（`outputs`）も受け取り、構成（`assembly.nix`）も読める。exception の
# file は、`self` も受け取り、flake 側のすべてを読める（4.4）。
#
# `entries` は、file の項目の list。`load.nix` の形に、`path` を加えてある。
# exception の file の項目は、exception が止まるときに、file が書くものを止める
# 関数 `guard` も持つ（`exception.nix`）。返すのは、層の module と、file が書く
# flake の出力 `items` と、仕組みが読まない単位の file についての文 `unread`。
{ lib }:
{ entries, inputs }:
let
  inherit (import ./file.nix { inherit lib; })
    asked
    call
    returns
    quote
    ;
  restrict = import ./configuration.nix { inherit lib layers requested; };
  hosts = import ./hosts.nix { inherit lib; };

  # 上から下の順（3）。
  layers = [
    "tools"
    "hosts"
    "features"
    "programs"
    "base"
  ];
  classes = [
    "home"
    "nixos"
    "darwin"
    "common"
  ];
  # ほかの単位から要求される単位の層（`interface.nix`）。
  requested = [
    "features"
    "programs"
  ];
  # `layer` の単位の class。道具は、構成に何も渡さない。
  classesOf = layer: lib.optionals (layer != "tools") classes;
  # file が、自分と同じ名前の項目を書く option。
  itemized = [
    "apps"
    "checks"
    "devShells"
    "outputs"
    "tests"
  ];
  # `layer` の単位の option。
  unitOptions =
    layer:
    classesOf layer
    ++ [
      "values"
      "tests"
    ]
    ++ lib.optional (layer == "hosts" || lib.elem layer requested) "interface"
    ++ lib.optionals (layer == "tools") [
      "apps"
      "checks"
      "devShells"
      "formatter"
      "outputs"
    ];
  # 上から数えた、`layer` の位置。
  depth = layer: lib.lists.findFirstIndex (candidate: candidate == layer) null layers;

  # `path` の file が書くもの。`layer` は層、`name` は単位、
  # `option` は単位より下の option の path。単位の option をどれも指さない
  # file では、`option` が null。どの単位にも入らない file では、全体が null。
  place =
    path:
    let
      parts = lib.splitString "/" path;
      layer = lib.elemAt parts 1;
      # 単位より下の path。file の拡張子は除く。
      below = lib.splitString "/" (lib.removeSuffix ".nix" (lib.concatStringsSep "/" (lib.drop 3 parts)));
      option = lib.head below;
    in
    if lib.length parts >= 4 && lib.head parts == "layers" && lib.elem layer layers then
      {
        inherit layer;
        name = lib.elemAt parts 2;
        option =
          if lib.elem option (unitOptions layer) then
            [ option ] ++ lib.optional (lib.elem option itemized) (lib.last below)
          else
            null;
      }
    else
      null;
  # 単位に入る file と、どの単位にも入らない file。
  placed = lib.filter (entry: place entry.path != null) entries;
  outside = lib.filter (entry: place entry.path == null) entries;
  # 単位に入る file のうち、単位の option を指すものと、どれも指さないもの。
  readable = lib.filter (entry: (place entry.path).option != null) placed;
  strays = lib.filter (entry: (place entry.path).option == null) placed;

  # 仕組みが読まない file（`files`）についての文。`instead` は、どこに
  # 置けば読まれるか。
  notRead =
    files: instead:
    "${
      quote (map (entry: entry.file) files)
    } は読まれない。${instead}仕組みに読ませない file（app が読む file など）の名前は、`.nix` で終えない（nix/loader/default.nix 4.1）。";
  # `strays` についての文。層と単位の名前ごとに持つ。
  strayTexts = lib.mapAttrs (
    layer: files:
    lib.mapAttrs (
      _: files:
      notRead files "単位の `.nix` は、path が指す option を書く（`<option>.nix` か `<option>/` の下）。`${layer}` の単位の option は ${quote (unitOptions layer)}。${
        if layer == "tools" then
          "値と関数は `values/` の下に移す。`packages` のような、ほかの出力は、`outputs/packages.nix` に書く。"
        else
          "module は `home/` のような class の下に、値と関数は `values/` の下に移す。"
      }"
    ) (lib.groupBy (entry: (place entry.path).name) files)
  ) (lib.groupBy (entry: (place entry.path).layer) strays);
  # `outside` についての文。
  outsideText = notRead outside "`nix/` の下の `.nix` は、単位（`nix/layers/<層>/<名前>/`。層は ${quote layers} のどれか）か、library（`nix/library/`）か、exception（`nix/exception/<名前>/` の `exception.nix` か、その `layers/` の下の、単位と同じ path）に入る（nix/loader/default.nix 3・4.4）。";

  # 単位の file が、1 つずつ名前で受け取る input。`self` を除くすべて（4.3）。
  # ほかの引数と同じ名前の input は、その引数に隠れてしまう。
  named = removeAttrs inputs [ "self" ];
  clashes = lib.intersectLists [
    "config"
    "lib"
    "outputs"
    "source"
  ] (lib.attrNames named);

  # `layer` の単位 `name` の file が受け取る input の source。
  # これらの input の module が渡す引数を、単位の module も受け取れる
  # （`configuration.nix`）。
  sources =
    layer: name:
    let
      ofUnit = lib.filter (
        entry: !(entry ? guard) && lib.hasPrefix "layers/${layer}/${name}/" entry.path
      ) entries;
      taken = builtins.intersectAttrs (lib.mergeAttrsList (map (entry: asked entry.value) ofUnit)) named;
    in
    lib.concatMap (input: lib.optional (input ? outPath) (toString input.outPath)) (
      lib.attrValues taken
    );

  # `layer` の単位 `name` の file `file` から見た、flake 側。
  # library と、自分の単位のすべてと、同じ層のほかの単位と下の層の `values` と
  # class（4.2）。道具では、構成も。層のうち、読めないものは、名前だけが残り、
  # 読むと止まる。
  view =
    file: layer: name: config:
    let
      refuse =
        path:
        throw "${file} が `config.${lib.showOption path}` を読んでいる。単位が読めるのは、自分の option と、同じ層と下の層の単位の値と module だけ（nix/loader/default.nix 4.2）。";
      ofUnit =
        other: unit: options:
        if other == layer && unit == name then
          options
        else
          lib.mapAttrs (
            option: value:
            if option == "values" || lib.elem option classes then
              value
            else
              refuse [
                "layers"
                other
                unit
                option
              ]
          ) options;
    in
    {
      inherit (config) library;
      layers = lib.mapAttrs (
        other: units:
        if depth other < depth layer then
          refuse [
            "layers"
            other
          ]
        else
          lib.mapAttrs (ofUnit other) units
      ) config.layers;
    }
    // lib.optionalAttrs (layer == "tools") { inherit (config) configurations; };

  # `layer` の file の引数。`lib` と `config` と、1 つずつ名前で渡す input
  # （`available`）。道具では、flake の source と出力も。
  arguments =
    layer: available: config:
    if clashes != [ ] then
      throw "input の ${quote clashes} が、層の file が受け取る引数と同じ名前を持つ。flake.nix で名前を変える（nix/loader/default.nix 4.3）。"
    else
      available
      // {
        inherit lib config;
      }
      // lib.optionalAttrs (layer == "tools") {
        source = inputs.self.outPath;
        inherit (inputs.self) outputs;
      };

  # 単位の file の module。class は、module が 1 つの list にするので、
  # file を読まなくても長さが分かる。構成の中で、本体の module は
  # `configuration.nix` の規則を守る。exception の module には、
  # 規則が掛からない（4.4）。
  unitModule =
    entry:
    let
      inherit (place entry.path) layer name option;
    in
    { config, ... }:
    let
      at = [
        "layers"
        layer
        name
      ]
      ++ option;
      value =
        if entry ? guard then
          entry.guard config (
            returns entry.file at (call entry.file (arguments layer inputs config) entry.value)
          )
        else
          returns entry.file at (
            call entry.file (arguments layer named (view entry.file layer name config)) entry.value
          );
      module =
        if entry ? guard then
          value
        else
          restrict {
            inherit (entry) file;
            inherit layer name;
            sources = sources layer name;
          } value;
    in
    {
      _file = entry.file;
      layers.${layer}.${name} = lib.setAttrByPath option (
        if lib.elem (lib.head option) classes then
          [ (lib.setDefaultModuleLocation entry.file module) ]
        else
          value
      );
    };

  # `layer`（`interface` を持つ層）の単位 `name` の option `interface`。
  # `config` は flake 側。
  interface =
    config: layer: name:
    if layer == "hosts" then
      lib.mkOption {
        type = lib.types.submodule (
          hosts.interface {
            inherit (config) systems;
            inherit (config.layers.base.identity.values) runtime;
          }
        );
        default = throw "Host `${name}` に `interface` がない。仕組みは、すべての Host の `interface` から構成の一覧を作るので、これがないと、どの構成も評価できない。`nix/layers/hosts/${name}/interface.nix` に書く（nix/loader/hosts.nix）。${
          lib.optionalString (strayTexts ? hosts.${name}) strayTexts.hosts.${name}
        }";
        description = "仕組みが Host の構成を作るのに使うもの（nix/loader/hosts.nix）。";
      }
    else
      lib.mkOption {
        type = lib.types.submodule {
          options = {
            gui = lib.mkOption {
              type = lib.types.bool;
              default = false;
              description = "単位に GUI の session が要るかどうか。要る単位は、それがなければ効かない。";
            };
            platforms = lib.mkOption {
              type = lib.types.nullOr (
                lib.types.listOf (
                  lib.types.enum [
                    "linux"
                    "darwin"
                  ]
                )
              );
              default = null;
              description = "Home の構成が単位を有効にしてよい platform（nixpkgs の kernel の名前）。null なら、どれでもよい。NixOS と nix-darwin の構成の platform は、class で決まる。";
            };
          };
        };
        default = { };
        description = "仕組みが単位のスイッチを entry に宣言するのに使うもの（nix/loader/interface.nix）。";
      };

  # `layer` の単位の、`interface` を除く option。
  options =
    layer:
    lib.genAttrs (classesOf layer) (
      class:
      lib.mkOption {
        type = lib.types.listOf lib.types.raw;
        default = [ ];
        description = "単位の、class `${class}` の module。file ごとに 1 つ。";
      }
    )
    // {
      values = lib.mkOption {
        type = lib.types.lazyAttrsOf lib.types.raw;
        default = { };
        description = "単位の、構成によって変わらない値と関数（nix/loader/default.nix 4.1）。file がいくつかあれば、key ごとに合わせる。";
      };
      tests = lib.mkOption {
        type = lib.types.lazyAttrsOf (lib.types.functionTo lib.types.package);
        default = { };
        description = "単位のテスト。名前で引く。Linux の `pkgs` を受け取り、derivation を返す関数で、check になる（nix/loader/outputs.nix）。";
      };
    }
    // lib.optionalAttrs (layer == "tools") {
      apps = lib.mkOption {
        type = lib.types.lazyAttrsOf (lib.types.functionTo lib.types.raw);
        default = { };
        description = "道具が書く、flake の app。名前で引く。flake の platform ごとの `pkgs` を受け取り、app を返す関数。";
      };
      checks = lib.mkOption {
        type = lib.types.lazyAttrsOf (lib.types.functionTo lib.types.package);
        default = { };
        description = "道具が書く、flake の check。名前で引く。flake の platform ごとの `pkgs` を受け取り、derivation を返す関数。どの platform でも動かす、道具のテストも、ここに書く。";
      };
      devShells = lib.mkOption {
        type = lib.types.lazyAttrsOf (lib.types.functionTo lib.types.package);
        default = { };
        description = "道具が書く、flake の devShell。名前で引く。flake の platform ごとの `pkgs` を受け取り、devShell を返す関数。";
      };
      formatter = lib.mkOption {
        type = lib.types.functionTo lib.types.package;
        description = "flake の formatter。flake の platform ごとの `pkgs` を受け取って返す関数。書く道具は 1 つだけ。";
      };
      outputs = lib.mkOption {
        type = lib.types.lazyAttrsOf lib.types.raw;
        default = { };
        description = "道具が書く、flake のほかの出力。名前で引く。";
      };
    };

  # flake 側（`config`）での、`layer` の単位。単位の option をどれも指さない
  # file があると、`interface` を除く option が止まる（4.1・4.3）。
  unit =
    config: layer:
    lib.types.submodule (
      { name, ... }:
      {
        options =
          lib.mapAttrs (
            _: option:
            option
            // {
              apply = lib.throwIf (strayTexts ? ${layer}.${name}) strayTexts.${layer}.${name};
            }
          ) (options layer)
          // lib.optionalAttrs (lib.elem "interface" (unitOptions layer)) {
            interface = interface config layer name;
          };
      }
    );
in
{
  # file が書く flake の出力（`outputs.nix`）。項目と formatter を、
  # `place` が返す形で並べる。exception の file は、本体の file と同じものを
  # 書いてもよいので、重なりを除く。
  items = lib.unique (
    lib.filter ({ option, ... }: lib.elem (lib.head option) (itemized ++ [ "formatter" ])) (
      map (entry: place entry.path) readable
    )
  );

  unread = lib.concatMap lib.attrValues (lib.attrValues strayTexts);

  module.imports = map unitModule readable ++ [
    (
      { config, ... }:
      {
        _file = ./layers.nix;
        options.layers = lib.genAttrs layers (
          layer:
          lib.mkOption {
            type = lib.types.lazyAttrsOf (unit config layer);
            default = { };
            apply = lib.throwIf (outside != [ ] && layer != "tools") outsideText;
            description = "層 `${layer}` の単位。名前で引く（nix/loader/default.nix 3）。";
          }
        );
        # `strays` の単位を並べる。そういう file だけの単位も、読まれて止まる。
        config.layers = lib.mapAttrs (_: lib.mapAttrs (_: _: { })) strayTexts;
      }
    )
  ];
}
