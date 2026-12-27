# flake 側の層（`default.nix` の 3・4.1・4.2・4.3）。flake の input と、
# `.nix` の file の項目の list（`entries`）を受け取る。項目は、`load.nix` の
# 形に `path` を加えたもの。library と exception を除く file（`path` は `nix/`
# より下の path）と、exception の file（`exception.nix`）がある。返すのは、
# 層の module と、file が書く flake の出力を path から読み取った `items` と、
# 単位の option をどれも指さない file についての文 `unread`。
#
# 単位は、`layers/<層>/<名前>/` という directory。その `<option>.nix` と、
# `<option>/` の下のすべての `.nix` は、`layers.<層>.<名前>.<option>` を書く。
#
# - `values`：どの層の単位にもある。key ごとに merge される。
# - class（`home`・`nixos`・`darwin`・`common`）：道具を除く、
#   どの層の単位にもある。file ごとに 1 つの module を、list で持つ。
#   module の場所は、その file。list の長さは、file を読まなくても分かる。
#   module は、構成の中で、単位の規則を守る（`configuration.nix`）。
# - `interface`：Host・Feature・Program にある。仕組みは、ここから、
#   Feature と Program のスイッチを entry に宣言し（`interface.nix`）、
#   Host の構成を作る（`hosts.nix`）。
# - `formatter`：道具にある。flake の formatter。
#
# file が、自分と同じ名前の項目を 1 つだけ書く option もある。
# `<option>/<項目>.nix` は、`layers.<層>.<名前>.<option>.<項目>` を書く。
# どの層の単位にもある `tests` と、道具にある `apps`・`checks`・`devShells`・
# `outputs` が、これに当たる。`outputs.nix` は、これと `formatter` から、
# flake の出力を作る。file を読まなくても名前が分かるので、file の誤りは、
# その file が書く出力だけを止める（4.3）。
#
# 黙って捨てられる file を作らないように（4.1）、仕組みが読まない `.nix` は、
# 次のものを止める。
#
# - 単位の `.nix` のうち、単位の option をどれも指さないものは、その単位を
#   止める。ただし、`interface` は止めない。仕組みは、すべての Host の
#   `interface` から、構成の一覧を作る。だから、止めると、ほかの Host の
#   構成まで止まる（4.3）。check `loader-files`（`outputs.nix`）も止める。
#   道具の file は、その道具の出力をだれも使わなければ、ほかの所では
#   気付かれないから。
# - どの単位にも入らない `.nix` は、道具を除くすべての層を止める。
#   道具を除くのは、devShell と formatter が道具にあるから（4.3）。
#
# 単位の file が受け取るのは、`lib` と `config` と、`self` を除く input。
# input は、1 つずつ名前で受け取る（4.3）。`config` は、library と層を持つ。
# 単位が読めるのは、自分の単位のすべてと、同じ層のほかの単位と下の層の、
# `values` と class（4.2）。道具は、リポジトリと構成から出力を作るので、
# flake の source（`source`）と、flake のすべての出力（`outputs`）も受け取り、
# `config` は構成（`assembly.nix`）も持つ。exception の file は `guard` を
# 持つ。exception が止まるときに、file が書くものを止める関数。exception の
# file が書く option は、単位の file と同じく path で決まる。
# 中身には、本体のほかの規則が掛からないので、`self` も受け取り、
# `config` は flake 側のすべてを持つ（4.4）。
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
  # ほかの単位から要求される単位の層。仕組みは、その単位のスイッチを、
  # `interface` をもとに、entry に宣言する（`interface.nix`）。
  requested = [
    "features"
    "programs"
  ];
  # `layer` の単位の class。道具にはない。道具は、Host と構成から出力を作り、
  # 構成には何も渡さない。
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
    "${quote (map (entry: entry.file) files)} ${
      if lib.length files == 1 then "is" else "are"
    } not read. ${instead} A file that the mechanism is not to read, such as one that an app reads, does not end in `.nix` (nix/loader/default.nix 4.1).";
  # `strays` についての文。層と単位の名前ごとに持つ。
  strayTexts = lib.mapAttrs (
    layer: files:
    lib.mapAttrs (
      _: files:
      notRead files "A `.nix` file of a unit writes the option that its path names, as `<option>.nix` or below `<option>/`, and a unit of `${layer}` has ${quote (unitOptions layer)}. ${
        if layer == "tools" then
          "Move a value or a function below `values/`; an output of the flake by another name, such as `packages`, is `outputs/packages.nix`."
        else
          "Move a module below its class, such as `home/`, and a value or a function below `values/`."
      }"
    ) (lib.groupBy (entry: (place entry.path).name) files)
  ) (lib.groupBy (entry: (place entry.path).layer) strays);
  # `outside` についての文。
  outsideText = notRead outside "A `.nix` file below `nix/` belongs to a unit, `nix/layers/<layer>/<name>/`, where <layer> is one of ${quote layers}; to the library, `nix/library/`; or to an exception, `nix/exception/<name>/`, as its `exception.nix`, or below its `layers/`, at the path that the unit has below `nix/` (nix/loader/default.nix 3 and 4.4).";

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
        throw "${file} reads `config.${lib.showOption path}`, but a unit reads only its own options, and the values and the modules of the units of its own layer and the layers below (nix/loader/default.nix 4.2).";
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
      let
        one = lib.length clashes == 1;
      in
      throw "The ${if one then "input" else "inputs"} ${quote clashes} ${
        if one then "has the name of an argument" else "have the names of arguments"
      } that a file of the layers gets. Rename ${if one then "it" else "them"} in flake.nix (nix/loader/default.nix 4.3)."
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
        default = throw "The Host `${name}` has no `interface`. The mechanism makes the list of all configurations from the `interface` of every Host, so without it no configuration evaluates. Write it in `nix/layers/hosts/${name}/interface.nix` (nix/loader/hosts.nix).${
          lib.optionalString (strayTexts ? hosts.${name}) " ${strayTexts.hosts.${name}}"
        }";
        description = "What the mechanism needs to make the configurations of the Host (`hosts.nix` of the mechanism).";
      }
    else
      lib.mkOption {
        type = lib.types.submodule {
          options = {
            gui = lib.mkOption {
              type = lib.types.bool;
              default = false;
              description = "Whether the unit needs a graphical session. Without one, it is not active.";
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
              description = "The platforms, by the kernel names of nixpkgs, on which a Home configuration may enable the unit; null for every platform. A NixOS or nix-darwin configuration runs on the platform of its class.";
            };
          };
        };
        default = { };
        description = "What the mechanism needs to declare the switches of the unit in its entry: `enable`, `requestedBy`, `active` and `requests` (`interface.nix` of the mechanism).";
      };

  # `layer` の単位の、`interface` を除く option。
  options =
    layer:
    lib.genAttrs (classesOf layer) (
      class:
      lib.mkOption {
        type = lib.types.listOf lib.types.raw;
        default = [ ];
        description = "The ${class} modules of the unit, one for each file, located at it.";
      }
    )
    // {
      values = lib.mkOption {
        type = lib.types.lazyAttrsOf lib.types.raw;
        default = { };
        description = "The values and functions of the unit that do not change with the configuration (nix/loader/default.nix 4.1). The files of the option merge key by key.";
      };
      tests = lib.mkOption {
        type = lib.types.lazyAttrsOf (lib.types.functionTo lib.types.package);
        default = { };
        description = "The tests of the unit, by name: each a function that gives the derivation of the test for `pkgs`, of a Linux platform. It becomes a check (`outputs.nix` of the mechanism).";
      };
    }
    // lib.optionalAttrs (layer == "tools") {
      apps = lib.mkOption {
        type = lib.types.lazyAttrsOf (lib.types.functionTo lib.types.raw);
        default = { };
        description = "The apps of the flake that the tool writes, by name: each a function that gives the app for `pkgs`, of every platform of the flake.";
      };
      checks = lib.mkOption {
        type = lib.types.lazyAttrsOf (lib.types.functionTo lib.types.package);
        default = { };
        description = "The checks of the flake that the tool writes, by name: each a function that gives the derivation of the check for `pkgs`, of every platform of the flake. A test of the tool that is to run on every platform is one too.";
      };
      devShells = lib.mkOption {
        type = lib.types.lazyAttrsOf (lib.types.functionTo lib.types.package);
        default = { };
        description = "The devShells of the flake that the tool writes, by name: each a function that gives the devShell for `pkgs`, of every platform of the flake.";
      };
      formatter = lib.mkOption {
        type = lib.types.functionTo lib.types.package;
        description = "The formatter of the flake, a function that gives it for `pkgs`, of every platform of the flake. One tool writes it.";
      };
      outputs = lib.mkOption {
        type = lib.types.lazyAttrsOf lib.types.raw;
        default = { };
        description = "The other outputs of the flake that the tool writes, by name.";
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
            description = "The units of the ${layer} layer, by name (nix/loader/default.nix 3).";
          }
        );
        # `strays` の単位を並べる。そういう file だけの単位も、読まれて止まる。
        config.layers = lib.mapAttrs (_: lib.mapAttrs (_: _: { })) strayTexts;
      }
    )
  ];
}
