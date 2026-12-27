# 単位の module が、構成の中で守る規則（`default.nix` の 4.1・4.2・4.3）。
# `layers.nix` が、単位の file が class に渡す module の 1 つ 1 つに掛ける。
# exception の module には掛からない（4.4）。
#
# 単位の module が option を宣言できるのは、単位の entry
# （`dotfiles.<層>.<名前>`）の中だけ。ほかの場所に宣言すると、構成が止まる。
# entry のない Host は、どこに宣言しても止まる（4.1）。書けるのは、
# 自分の entry と、下の層の entry。Program と base は、上流の option も
# 書ける。上流の option は、`dotfiles` の外の option から、module system
# 自身の `_module` を除いたもの（4.1・4.2）。ほかの場所に書くと、file の名前を
# 挙げた assertion が失敗する。module を読むときのエラーにはしない。
# module が `dotfiles` の下に書くものは、構成によって変わることがあり、
# 構成は、すべての module を読むまでできないから。
# 規則は、`mkIf`・`mkMerge`・`mkOverride` の下の名前を、
# module system がこれらを下へ送るのと同じように読む。条件は評価しないので、
# 条件が偽の書き込みも数える。
#
# Feature と Program の module が、自分の entry の外に書くものには、仕組みが
# 単位の `active`（`interface.nix`）の条件を掛ける。効いていない単位は、
# 構成を変えない。だから、file には、この条件を書かない。自分の entry に
# 書くもの（option の値や要求）には、条件が掛からない。
#
# merge されない上流の値の書き手は、1 つの file だけ（4.1）。
# Program と base の file が書くものを、`writers.nix` が比べる。
#
# ほかの単位から要求される単位の層では、entry のスイッチを仕組みが書く
# （`interface.nix`）。単位を有効にするのは、Host の選択か、効いている単位の
# 要求。要求は、要求する単位が、自分の `requests` に書く（4.2）。
# だから、単位の module は、entry の `requestedBy` と `active` を書けず、
# ほかの単位の `requests` も書けない。Feature と Program の module は、
# `enable` も書けない。書くと、専用の assertion が失敗する。
#
# 単位の module が受け取るのは、名前で挙げた引数だけ（4.3）。
#
# - `lib` と `pkgs`。
# - `config`：読めるのは、同じ層と下の層の entry。Program と base は、
#   上流の option も読める（4.2）。
# - `options`：同じ場所の option の、型だけを見せる。値を見せると、
#   `config` の規則を迂回できる。
# - input の module が `_module.args` で渡すもの：その input を受け取った
#   単位だけ。
#
# `config` と `options` のほかの場所は、名前だけが残る。`osConfig`（Home を
# 包む system）のような、受け取れない引数も同じ。読むと、file の名前を挙げた
# エラーで、構成が止まる。
#
# 規則は、file が渡す module を、どの形でも読む。関数と、attribute set と、
# path。path は、module system が付けるのと同じ key と場所で import する。
# `imports` の中の module には、規則が届かず、引数がそのまま渡る。
# 単位が import する上流の module は、上流の option を宣言し、書き、読む。
# file がそこに直接書いた module とは、見分けられない。だから、
# 上流の option に触れない Host と Feature は、module を import することも、
# 無効にすることもできない（4.2）。
#
# file が渡す module の場所は、その file。module system が file から読む
# module と同じように、`_file` と `key` を、その file にする。
{
  lib,
  layers,
  requested,
}:
let
  inherit (import ./file.nix { inherit lib; }) quote;
  writers = import ./writers.nix { inherit lib; };

  # `options`（module の宣言）が、`path` の下に宣言する option の path。
  declared =
    path: options:
    if lib.isOption options then
      [ path ]
    else
      lib.concatLists (lib.mapAttrsToList (name: declared (path ++ [ name ])) options);

  # `module`（attribute set）を、それが書く定義（`definitions`）と、
  # ほかのもの（`rest`）に分けたもの。module system が読むのと同じように
  # 分ける（nixpkgs の `lib/modules.nix` の `unifyModuleSyntax`）。
  # `config` か `options` の横に書けないものは、`rest` に残し、
  # module system に知らせてもらう。
  split =
    module:
    let
      freeform = lib.optional (module ? freeformType) { _module.freeformType = module.freeformType; };
    in
    if module ? config || module ? options then
      {
        definitions = [
          (module.config or { })
        ]
        ++ lib.optional (module ? meta) { inherit (module) meta; }
        ++ freeform;
        rest = removeAttrs module [
          "config"
          "meta"
          "freeformType"
        ];
      }
    else
      {
        definitions = [
          (removeAttrs module [
            "_class"
            "_file"
            "key"
            "disabledModules"
            "require"
            "imports"
            "freeformType"
          ])
        ]
        ++ freeform;
        rest =
          builtins.intersectAttrs {
            _class = null;
            disabledModules = null;
          } module
          // {
            imports = module.require or [ ] ++ module.imports or [ ];
          };
      };
  # `value`（attribute set の定義）が、`mkIf`・`mkMerge`・`mkOverride` の下に
  # 持つ値。条件は問わない。この 3 つは、module system が attribute set の中へ
  # 送るもの（`pushDownProperties`）。
  open =
    value:
    let
      type = value._type or null;
    in
    if type == "merge" then
      lib.concatMap open value.contents
    else if type == "if" || type == "override" then
      open value.content
    else
      [ value ];
  # `value`（attribute set の定義）の、`mkIf`・`mkMerge`・`mkOverride` の下の
  # attribute set に、`f` を掛けたもの。この 3 つは、元の場所に残る。
  through =
    f: value:
    let
      type = value._type or null;
    in
    if type == "merge" then
      value // { contents = map (through f) value.contents; }
    else if type == "if" || type == "override" then
      value // { content = through f value.content; }
    else if lib.isAttrs value then
      f value
    else
      value;
  # `value` のうち、`path` に書くものだけを残したもの。
  within =
    path:
    if path == [ ] then
      lib.id
    else
      through (
        set:
        lib.mapAttrs (_: within (lib.tail path)) (builtins.intersectAttrs { ${lib.head path} = null; } set)
      );
  # `value` から、`path` に書くものを除いたもの。
  without =
    path:
    through (
      set:
      if lib.tail path == [ ] then
        removeAttrs set path
      else
        set
        // lib.mapAttrs (_: without (lib.tail path)) (
          builtins.intersectAttrs { ${lib.head path} = null; } set
        )
    );
  # `definitions` が書く名前と、その名前に渡す定義。attribute set のはずの
  # 所にほかのものを書いた定義は、module system が自分で止めるので、
  # ここでは除く。
  names = definitions: lib.zipAttrs (lib.filter lib.isAttrs (lib.concatMap open definitions));

  # `path` にある option の木 `options` に、option の型だけを残したもの。
  # 型のほかの属性を読むと、`file` の名前を挙げたエラーで止まる。
  types =
    file: path: options:
    if lib.isOption options then
      lib.mapAttrs (
        attribute: value:
        if
          lib.elem attribute [
            "_type"
            "type"
          ]
        then
          value
        else
          throw "${file} reads `${
            lib.showOption (path ++ [ attribute ])
          }`, but `options` shows a module of a unit only the types of the options. It reads their values in `config` (nix/loader/default.nix 4.3)."
      ) options
    else
      lib.mapAttrs (name: types file (path ++ [ name ])) options;
in
# `layer` の単位 `name` の file `file` が class に渡す module `module` に、
# 規則を掛けたもの。`sources` は、単位の file が受け取る input の source。
{
  file,
  layer,
  name,
  sources,
}:
let
  # 単位の entry。Host にはない。Host が書くのは、下の層の entry。
  entry =
    if layer == "hosts" then
      null
    else
      [
        "dotfiles"
        layer
        name
      ];
  # 単位の層より下の層。
  below = lib.drop (lib.lists.findFirstIndex (other: other == layer) null layers + 1) layers;
  # 単位が上流の option に触れてよいか。よければ、単位の module は、
  # 上流の option を読み書きし、それを宣言する module を import できる
  # （4.1・4.2）。
  upstream = lib.elem layer [
    "programs"
    "base"
  ];
  # 単位の module が、`option`（`dotfiles` の外の option）を
  # 読み書きしてよいか。
  reaches = option: upstream && option != "_module";
  # 単位の module から見た、引数 `argument`（`config` か `options`）の値。
  # 同じ層と下の層の entry が読める。Program と base では、上流の option も。
  # ほかの場所は、名前だけが残り、読むと止まる。
  view =
    argument:
    lib.mapAttrs (
      option: value:
      if option == "dotfiles" then
        lib.mapAttrs (
          other: units:
          if other == layer || lib.elem other below then
            units
          else
            refuse [
              argument
              "dotfiles"
              other
            ]
        ) value
      else if reaches option then
        value
      else
        refuse [
          argument
          option
        ]
    );
  # 単位が読めない場所 `path` を、読んだときの値。file の名前を挙げたエラー。
  refuse =
    path:
    throw "${file} reads `${lib.showOption path}`, but a module of a unit reads only the entries of its own layer and the layers below, and, in a Program or base, the upstream options (nix/loader/default.nix 4.2).";
  # 単位の module が受け取る引数。module system が用意した引数
  # （`arguments`）から選ぶ。`asked` は、module が名前で挙げた引数。
  give =
    asked: arguments:
    lib.mapAttrs (
      argument: _:
      if argument == "lib" || argument == "pkgs" then
        arguments.${argument}
      else if argument == "config" then
        view "config" arguments.config
      else if argument == "options" then
        types file [ "options" ] (view "options" arguments.options)
      else if lib.any (gives argument) arguments.options._module.args.definitionsWithLocations then
        arguments.config._module.args.${argument}
      else
        throw "${file} asks for `${argument}`, which it does not get. A module of a unit gets `config`, `lib`, `options` and `pkgs`, and, in a unit that takes an input, what the modules of the input give with `_module.args` (nix/loader/default.nix 4.3)."
    ) asked;
  # `definition`（`_module.args` の定義の 1 つ）が、単位が受け取った input の
  # module のもので、`argument` を渡しているか。module の場所は、
  # input の source の中。自分の場所を持たない module なら、それを import した
  # 単位の file。
  gives =
    argument: definition:
    definition.value ? ${argument}
    && lib.any (directory: lib.hasPrefix "${directory}/" (toString definition.file)) (
      sources ++ [ "nix/layers/${layer}/${name}" ]
    );
  # `definitions`（`dotfiles.<other>` の定義）が、単位の書ける場所の外に書く
  # path。同じ層と上の層では、自分のものを除く entry。`dotfiles` の、
  # 層でない部分では、そのすべて。
  inDotfiles =
    other: definitions:
    if lib.elem other below then
      [ ]
    else if lib.elem other layers then
      lib.remove entry (
        map (unit: [
          "dotfiles"
          other
          unit
        ]) (lib.attrNames (names definitions))
      )
    else
      [
        [
          "dotfiles"
          other
        ]
      ];
  # `definitions`（単位の module の定義）が、単位の書ける場所の外に書く path。
  strays =
    definitions:
    lib.concatLists (
      lib.mapAttrsToList (
        option: values:
        if option == "dotfiles" then
          lib.concatLists (lib.mapAttrsToList inDotfiles (names values))
        else
          lib.optional (!reaches option) [ option ]
      ) (names definitions)
    );
  # `other`（ほかの単位から要求される単位の層）の単位 `unit` の entry の
  # スイッチのうち、この単位の module が書けないもの（`interface.nix`）。
  # 仕組みが書く `requestedBy` と `active`、ほかの単位の `requests`。
  # 相手を要求で有効にする Feature と Program では、Host が書く `enable` も。
  mechanisms =
    other: unit:
    [
      "active"
      "requestedBy"
    ]
    ++ lib.optional (lib.elem layer requested) "enable"
    ++ lib.optional (other != layer || unit != name) "requests";
  # `definitions`（単位の module の定義）が、自分の entry と下の層の entry に
  # 書く、書けないスイッチ。同じ層のほかの単位の entry は、もともと単位の
  # 書ける場所ではない。
  switches =
    definitions:
    lib.concatLists (
      lib.mapAttrsToList
        (
          other: entries:
          lib.concatLists (
            lib.mapAttrsToList (
              unit: values:
              map (option: [
                "dotfiles"
                other
                unit
                option
              ]) (lib.intersectLists (mechanisms other unit) (lib.attrNames (names values)))
            ) (lib.filterAttrs (unit: _: other != layer || unit == name) (names entries))
          )
        )
        (
          lib.filterAttrs (other: _: lib.elem other requested && (other == layer || lib.elem other below)) (
            names ((names definitions).dotfiles or [ ])
          )
        )
    );
  # `module`（attribute set）を止めるもの。1 つにつき、メッセージ 1 つ。
  # entry の外の option の宣言と、Host と Feature では、
  # import する module と、無効にする module。
  stops =
    module:
    let
      outside = lib.filter (path: entry == null || !lib.lists.hasPrefix entry path) (
        declared [ ] (module.options or { })
      );
      modules = lib.filter (key: module.${key} or [ ] != [ ]) [
        "disabledModules"
        "imports"
        "require"
      ];
    in
    lib.optional (outside != [ ])
      "${file} declares ${quote (map lib.showOption outside)}, but ${
        if entry == null then
          "a Host declares no option: it chooses what the machine uses, and passes its facts, in the entries of the layers below"
        else
          "a module of a unit declares options only in the entry of its unit, `${lib.showOption entry}`. An upstream module, which declares its own, goes in the `imports` of a Program or base"
      } (nix/loader/default.nix 4.1)."
    ++
      lib.optional (!upstream && modules != [ ])
        "${file} has ${quote modules}, but a Host and a Feature do not reach the upstream options, or the modules that declare them. They write the entries of the layers below, and a Program or base imports an upstream module (nix/loader/default.nix 4.2).";
  # `definitions`（単位の module の定義）のうち、自分の entry の外に書くものに、
  # 単位の `active` の条件を掛けたもの。`config` は構成。スイッチのない
  # Host と base では、元のまま。
  whileActive =
    config: definitions:
    if lib.elem layer requested then
      map (within entry) definitions
      ++ [
        (lib.mkIf config.dotfiles.${layer}.${name}.active (lib.mkMerge (map (without entry) definitions)))
      ]
    else
      definitions;
  # `config` を構成とする `module`（attribute set）に、`active` の条件を掛け、
  # assertion を加えたもの。単位の書ける場所の外に書くか、スイッチを書くと、
  # assertion が失敗する。Program と base の module が書くものは、記録して、
  # 書き手が 2 つ以上ある値を見つけるのに使う。
  keep =
    config: module:
    let
      stopped = stops module;
      inherit (split module) rest;
      given = (split module).definitions;
      writes = strays given;
      switched = switches given;
      definitions = whileActive config given;
    in
    lib.throwIf (stopped != [ ]) (lib.concatStringsSep "\n" stopped) (
      {
        imports = [
          (
            rest
            // {
              _file = file;
              key = file;
              config = lib.mkMerge definitions;
            }
          )
        ]
        ++ lib.optional upstream writers.module;
        assertions = [
          {
            assertion = writes == [ ];
            message = "${file} writes ${quote (map lib.showOption writes)}, but a module of a unit writes only ${
              lib.optionalString (entry != null) "its own entry, `${lib.showOption entry}`, "
            }the entries of the layers below its own, and, in a Program or base, the upstream options (nix/loader/default.nix 4.1 and 4.2).";
          }
          {
            assertion = switched == [ ];
            message = "${file} writes ${quote (map lib.showOption switched)}, which the mechanism writes: a Host selects a unit, and a unit requests another in its own `requests` (nix/loader/default.nix 4.2).";
          }
        ];
      }
      // lib.optionalAttrs upstream {
        dotfiles.loader.writes = [ { inherit file definitions; } ];
      }
    );
  restrict =
    module:
    if lib.isFunction module then
      lib.mirrorFunctionArgs module (
        arguments: keep arguments.config (module (give (lib.functionArgs module) arguments))
      )
    else if lib.isAttrs module then
      { config, ... }: keep config module
    else
      {
        _file = toString module;
        key = toString module;
        imports = [ (restrict (import module)) ];
      };
in
restrict
