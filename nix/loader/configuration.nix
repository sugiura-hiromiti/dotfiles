# 単位の module が、構成の中で守る規則（`default.nix` の 4.1・4.2・4.3）。
# `layers.nix` が、module の 1 つ 1 つに掛ける。exception の module には
# 掛からない（4.4）。
#
# 単位の module が option を宣言できるのは、単位の entry
# （`dotfiles.<層>.<名前>`）の中だけ。ほかの場所に宣言すると、構成が止まる。
# entry のない Host は、どこに宣言しても止まる（4.1）。
#
# 書けるのは、自分の entry と、下の層の entry。Program と base は、
# 上流の option も書ける（4.1・4.2）。上流の option は、`dotfiles` の外の
# option から、次のものを除いたもの。
#
# - `_module`：module system 自身のもの。
# - `home-manager`：system の中の Home。Home の module は、仕組みが渡す。
# - `nixpkgs` のうち、package を取り替えるもの（`overlays` など）。どの単位の
#   `pkgs` も変わるのに、どの file の引数にも現れない（4.3）。
#   `nixpkgs.config` の関数も、何を書くかが見えないので、書けない。Program は、
#   `nixpkgs` に何も書けない。`pkgs` は、どの Program が効くかより先に決まる。
#
# ほかの場所に書くと、assertion が失敗する。module を読むときのエラーに
# しないのは、書くものが構成によって変わることがあり、構成は、すべての module を
# 読むまでできないから。断った書き込みは、構成に渡さない。渡すと、assertion より
# 先に、値の衝突や評価の循環のエラーが出る。`mkIf`・`mkMerge`・`mkOverride`・
# `mkOrder` の下の名前も読むが、条件は評価しないので、条件が偽の書き込みも
# 数える。
#
# Feature と Program の module が、自分の entry の外に書くものには、仕組みが
# 単位の `active`（`interface.nix`）の条件を掛ける。だから、file には、
# この条件を書かない。自分の entry に書くもの（option の値や要求）には、
# 条件が掛からない。
#
# 単位の file が書くものは、どれも記録する。ほかの file が書いたものを
# 消していないかを、`writers.nix` が比べる（4.1・4.2）。
#
# 仕組みが Feature と Program の entry に宣言するスイッチ（`interface.nix`）の
# うち、単位の module が書けるのは、Host では `enable`、Feature と Program では
# 自分の `requests` だけ。単位を有効にするのは、Host の選択か、効いている単位の
# 要求（4.2）。
#
# 単位の module が受け取るのは、名前で挙げた引数だけ（4.3）。
#
# - `lib` と `pkgs`。
# - `config`：読めるのは、同じ層と下の層の entry。Program と base は、
#   上流の option も読める（4.2）。system の中の Home
#   （`home-manager.users`）からは、entry だけ。
# - `options`：同じ場所の option の、型だけを見せる。値を見せると、
#   `config` の規則を迂回できる。
# - input の module が `_module.args` で渡すもの：その input を受け取った
#   単位だけ。
#
# `config` と `options` のほかの場所は、名前だけが残り、読むと構成が止まる。
# 受け取れない引数（Home を包む system の `osConfig` など）も同じ。
#
# 上流の option には、構成をもう 1 つ持つものがある（`specialisation` など。
# 下の `nested`）。この入れ子の構成は、外の構成の module をすべて持ち、
# そこに書いた module が加わる。だから、単位がそこに書く module にも、
# そこから読む値にも、同じ規則を掛ける。
#
# 上流の option に触れない Host と Feature は、module を import することも、
# 無効にすることもできない（4.2）。
#
# file が渡す module は、関数でも、attribute set でも、path でもよい。`_file` と
# `key` は、module system が file から読むときと同じように、その file にする。
#
# 届かない所。次のものは、規則に反していても止まらない。
#
# - Program と base の `imports` の中の module。規則も、`active` の条件も
#   掛からず、引数がそのまま渡る。上流の module は、上流の option を宣言し、
#   書き、読むので、それでよい。file がそこに直接書いた module とは、
#   見分けられない。だから、`imports` には、上流の module だけを書く。
# - ほかの Program の app を、上流の option で有効にすること。上流の option
#   には、持ち主の印がない。要求が残らず、持ち主の設定もないまま、app が
#   入る。app は、持ち主の Program を要求して有効にする（4.2）。持ち主が同じ
#   option を書いていれば、両方が効く構成では、書き手が 2 つになって止まる
#   （`writers.nix`）。
# - 下の `nested` にない option を通る、入れ子の構成。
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
  # `value`（attribute set の定義）が、`mkIf`・`mkMerge`・`mkOverride`・
  # `mkOrder` の下に持つ値。条件は問わない。前の 3 つは、module system が
  # attribute set の中へ送るもの（`pushDownProperties`）。`mkOrder` は、option の
  # 値に付く。
  open =
    value:
    let
      type = value._type or null;
    in
    if type == "merge" then
      lib.concatMap open value.contents
    else if type == "if" || type == "override" || type == "order" then
      open value.content
    else
      [ value ];
  # `value`（定義）の、同じ 4 つの下の値に、`f` を掛けたもの。4 つは、元の
  # 場所に残る。
  through =
    f: value:
    let
      type = value._type or null;
    in
    if type == "merge" then
      value // { contents = map (through f) value.contents; }
    else if type == "if" || type == "override" || type == "order" then
      value // { content = through f value.content; }
    else
      f value;
  # `through` と同じ。ただし、attribute set でない値は、元のまま。
  # module system が自分で止めるから。
  inSets = f: through (value: if lib.isAttrs value then f value else value);
  # `value` の、`path` にある値に、`f` を掛けたもの。`path` の "*" は、
  # どの名前も指す。
  at =
    path: f:
    if path == [ ] then
      through f
    else
      inSets (
        set:
        set
        // lib.mapAttrs (_: at (lib.tail path) f) (
          if lib.head path == "*" then set else builtins.intersectAttrs { ${lib.head path} = null; } set
        )
      );
  # `value` のうち、`path` に書くものだけを残したもの。
  within =
    path:
    if path == [ ] then
      lib.id
    else
      inSets (
        set:
        lib.mapAttrs (_: within (lib.tail path)) (builtins.intersectAttrs { ${lib.head path} = null; } set)
      );
  # `value` から、`path` に書くものを除いたもの。
  without = path: at (lib.init path) (inSets (set: removeAttrs set [ (lib.last path) ]));
  # `value` が書く名前が見えるか。module system や nixpkgs が呼び出す関数は、
  # 呼び出すまで、名前が見えない。
  named = value: lib.isAttrs value && !lib.isFunction value;
  # `definitions` が書く名前と、その名前に渡す定義。attribute set でない定義は
  # 除く。いちばん外の定義なら、module system が止め、その下では、`refused` が
  # 断る。
  names = definitions: lib.zipAttrs (lib.filter lib.isAttrs (lib.concatMap open definitions));

  # 書いてよいかを、名前ごとに答える関数 `permits` が断る、`definitions` の
  # 書き込み。それぞれの path と理由。`permits` の答えは、書ければ `true`、
  # 断るなら理由の文字列、その下の名前によるなら、下の名前ごとに答える関数。
  # `{ each = 関数; }` は、断って、下の名前を 1 つずつ挙げる。関数は、
  # それぞれの理由を答える。下の名前を見る 2 つでは、名前の見えない値も断る。
  refused =
    permits: path: definitions:
    lib.concatLists (
      lib.mapAttrsToList (
        name: values:
        let
          answer = permits name;
          here = path ++ [ name ];
        in
        if lib.isFunction answer || answer ? each then
          lib.optional (!lib.all named (lib.concatMap open values)) {
            path = here;
            reason = "書く名前が見えない。関数ではなく、attribute set で書く（nix/loader/default.nix 4.3）";
          }
          ++ refused (answer.each or answer) here values
        else
          lib.optional (answer != true) {
            path = here;
            reason = answer;
          }
      ) (names definitions)
    );
  # `value`（定義）から、`permits` が断る書き込みを除いたもの。
  permitted =
    permits:
    inSets (
      lib.concatMapAttrs (
        name: value:
        let
          answer = permits name;
        in
        if lib.isFunction answer then
          { ${name} = permitted answer (through (inner: if named inner then inner else { }) value); }
        else
          lib.optionalAttrs (answer == true) { ${name} = value; }
      )
    );

  # 入れ子の構成を持つ、上流の option。
  nested = [
    [
      "specialisation"
      "*"
      "configuration"
    ]
    [
      "virtualisation"
      "vmVariant"
    ]
    [
      "virtualisation"
      "vmVariantWithBootLoader"
    ]
    [
      "image"
      "modules"
      "*"
    ]
  ];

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
          throw "${file} が `${
            lib.showOption (path ++ [ attribute ])
          }` を読んでいる。単位の module に `options` が見せるのは、option の型だけ。値は `config` で読む（nix/loader/default.nix 4.3）。"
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

  # 単位の module から見た、`path` にある構成 `config`。
  seen =
    path: config:
    lib.foldl' (outer: place: at place (seen (path ++ place)) outer) (at [ "home-manager" ] (homes (
      path ++ [ "home-manager" ]
    )) (view path config)) nested;
  # 単位の module から見た、`path` にある `config` か `options` の値。
  # 同じ層と下の層の entry が読める。Program と base では、上流の option も。
  # ほかの場所は、名前だけが残り、読むと止まる。
  view =
    path:
    lib.mapAttrs (
      option: value:
      let
        here = path ++ [ option ];
      in
      if option == "dotfiles" then
        entries here value
      else if option == "_module" then
        refuse here "module は、引数を名前で挙げて受け取る（nix/loader/default.nix 4.3）"
      else if upstream then
        value
      else
        refuse here "上流の option を読めるのは、Program と base だけ。Host と Feature に要ることは、それを書く単位が、自分の entry の option で示す（nix/loader/default.nix 4.2）"
    );
  # `path` にある `dotfiles` の値のうち、単位の module が読めるもの。
  entries =
    path:
    lib.mapAttrs (
      other: units:
      if other == layer || lib.elem other below then
        units
      else
        refuse (path ++ [ other ]) (
          if lib.elem other layers then
            "単位が読めるのは、同じ層と下の層だけ。${decided}（nix/loader/default.nix 4.2）"
          else
            unowned
        )
    );
  # `path` にある `home-manager` の値のうち、単位の module が読めるもの。
  # system の中の Home の entry。
  homes =
    path:
    lib.mapAttrs (
      part: value:
      if part == "users" then
        lib.mapAttrs (
          account:
          lib.mapAttrs (
            option: value:
            let
              here = path ++ [
                part
                account
                option
              ];
            in
            if option == "dotfiles" then entries here value else refuse here hiddenHome
          )
        ) value
      else
        refuse (path ++ [ part ]) hiddenHome
    );
  # 単位が読めない場所 `path` を、読んだときのエラー。
  refuse = path: reason: throw "${file} が `${lib.showOption path}` を読んでいる。${reason}。";
  hiddenHome = "system の中の Home のうち、単位が読めるのは entry だけ。ほかに要ることは、それを Home に書く単位が、自分の entry の option で示す（nix/loader/default.nix 4.2）";

  # 単位の module が受け取る引数。module system が用意した引数
  # （`arguments`）から選ぶ。`asked` は、module が名前で挙げた引数。
  give =
    asked: arguments:
    lib.mapAttrs (
      argument: _:
      if argument == "lib" || argument == "pkgs" then
        arguments.${argument}
      else if argument == "config" then
        seen [ "config" ] arguments.config
      else if argument == "options" then
        types file [ "options" ] (view [ "options" ] arguments.options)
      else if argument == "modulesPath" then
        # `imports` が使う引数なので、下のように、渡した module を探すと循環する。
        throw
          "${file} は `modulesPath` を受け取れない。上流の module は、Program か base が、file の引数で受け取った input の path で import する：`nixpkgs + \"/nixos/modules/<module>.nix\"`（nix/loader/default.nix 4.3）。"
      else if lib.any (gives argument) arguments.options._module.args.definitionsWithLocations then
        arguments.config._module.args.${argument}
      else
        throw "${file} は `${argument}` を受け取れない。単位の module が受け取れるのは、`config`・`lib`・`options`・`pkgs` と、単位が受け取った input の module が `_module.args` で渡すもの。input そのものは、module ではなく、file の引数で受け取る（nix/loader/default.nix 4.3）。"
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

  # 単位の module が書けるもの（`refused` の `permits`）。
  permits =
    option:
    if option == "dotfiles" then
      permitsLayer
    else if option == "_module" then
      "それは module system 自身のもの。ほかの file が読むものは、entry の option に書く。構成によって変わらないものは、単位の `values` に置く（nix/loader/default.nix 4.1）"
    else if !upstream then
      "上流の option を書けるのは、Program と base だけ。Host と Feature は、それを書く単位の entry に書く。決めることの option は、その単位が宣言する（nix/loader/default.nix 4.1・4.2）"
    else if option == "home-manager" then
      "system の中の Home に module を渡すのは、仕組み。Home に書くことは、単位の `home.nix` に置く（nix/loader/default.nix 4.2）"
    else if option == "nixpkgs" then
      if layer == "base" then
        permitsPackages
      else
        "それは、どの Program が効くかが分かる前に、すべての単位の package を決める。書けるのは base だけ（nix/loader/default.nix 4.2）"
    else
      true;
  # `dotfiles` の、層 `other` の単位 `unit` の entry のうち。
  permitsLayer =
    other:
    if !lib.elem other layers then
      unowned
    else if !lib.elem other below && (other != layer || entry == null) then
      {
        each = _: "単位が書けるのは、下の層だけ。${decided}（nix/loader/default.nix 4.2）";
      }
    else
      unit:
      let
        isSwitch = option: lib.elem other requested && lib.elem option (mechanisms other unit);
      in
      if other == layer && unit != name then
        {
          each =
            option:
            if isSwitch option then
              switched
            else
              "同じ層のほかの単位には書けない。知っていることは、自分の entry `${lib.showOption entry}` の option で示し、相手がそれを読む（nix/loader/default.nix 4.2）";
        }
      else
        option: if isSwitch option then switched else true;
  # `nixpkgs` のうち。
  permitsPackages =
    option:
    if
      lib.elem option [
        "overlays"
        "pkgs"
      ]
    then
      replaced
    else if option == "config" then
      key:
      if
        lib.elem key [
          "packageOverrides"
          "perlPackageOverrides"
        ]
      then
        replaced
      else
        true
    else
      true;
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
  switched =
    if entry == null then
      "単位のスイッチのうち、Host が書けるのは、単位を選ぶ `enable` だけ（nix/loader/default.nix 4.2）"
    else
      "単位を選ぶのは Host。単位は、ほかの単位を、自分の entry で、理由を添えて要求する：`${
        lib.showOption (entry ++ [ "requests" ])
      }.<名前> = \"<理由>\"`（nix/loader/default.nix 4.2）";
  replaced = "それは、すべての単位の package を変えるのに、どの file の引数にも現れない（nix/loader/default.nix 4.3）。変えた package が要る file は、使う所で、`override` か `overrideAttrs` で変える。上流が直せば要らなくなる修理は、exception に置く（4.4）";

  # 上の層が決めることを、単位の側で受け取る形。
  decided =
    if entry == null then
      "Host に entry はない。使うものを選ぶのも、事実を渡すのも、下の層の entry に書く"
    else
      "上の層が決めることは、この単位が entry `${lib.showOption entry}` に宣言する option に、上の層が書く";
  unowned = "`dotfiles` にあるのは、単位の entry `dotfiles.<層>.<名前>` だけ（nix/loader/default.nix 4.1）";

  # `module`（attribute set）を止めるもの。1 つにつき、メッセージ 1 つ。
  # entry の外の option の宣言と、Host と Feature では、
  # import する module と、無効にする module。
  stops =
    module:
    let
      elsewhere = lib.filter (path: entry == null || !lib.lists.hasPrefix entry path) (
        declared [ ] (module.options or { })
      );
      modules = lib.filter (key: module.${key} or [ ] != [ ]) [
        "disabledModules"
        "imports"
        "require"
      ];
    in
    lib.optional (elsewhere != [ ])
      "${file} が ${quote (map lib.showOption elsewhere)} を宣言している。${
        if entry == null then
          "Host は option を宣言しない。使うものを選ぶのも、事実を渡すのも、下の層の entry に書く"
        else
          "単位の module が option を宣言できるのは、自分の entry `${lib.showOption entry}` の中だけ。自分の option を宣言する上流の module は、Program か base の `imports` に書く"
      }（nix/loader/default.nix 4.1）。"
    ++
      lib.optional (!upstream && modules != [ ])
        "${file} に ${quote modules} がある。Host と Feature は、上流の option にも、それを宣言する module にも触れない。下の層の entry に書き、上流の module は、Program か base が import する（nix/loader/default.nix 4.2）。";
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
  # `config` を構成とする `module`（attribute set）に、規則を掛けたもの。
  # 断った書き込みを除き、assertion を失敗させる。残りは、記録して、書き手を
  # 比べるのに使う。`inner` は、入れ子の構成の module かどうか。1 つの file が
  # いくつも持てるので、key を付けない。
  keep =
    inner: config: module:
    let
      stopped = stops module;
      inherit (split module) definitions rest;
      kept = map (
        definition:
        lib.foldl' (outer: place: at place (restrict true) outer) (permitted permits definition) nested
      ) definitions;
      written = whileActive config kept;
    in
    lib.throwIf (stopped != [ ]) (lib.concatStringsSep "\n" stopped) {
      imports = [
        (
          rest
          // {
            _file = file;
            config = lib.mkMerge written;
          }
          // lib.optionalAttrs (!inner) { key = file; }
        )
        (writers.module layers)
      ];
      dotfiles.loader.writes = [
        {
          inherit file layer;
          definitions = written;
        }
      ];
      assertions = lib.mapAttrsToList (reason: writes: {
        assertion = false;
        message = "${file} が ${quote (map (write: lib.showOption write.path) writes)} を書いている。${reason}。";
      }) (lib.groupBy (write: write.reason) (refused permits [ ] definitions));
    };
  restrict =
    inner: module:
    if lib.isFunction module then
      lib.mirrorFunctionArgs module (
        arguments: keep inner arguments.config (module (give (lib.functionArgs module) arguments))
      )
    else if lib.isAttrs module then
      { config, ... }: keep inner config module
    else
      {
        _file = toString module;
        key = toString module;
        imports = [ (restrict inner (import module)) ];
      };
in
restrict false
