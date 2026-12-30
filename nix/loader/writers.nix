# 構成の中の値の書き手。ほかの file が書いたものを、黙って消す file が
# ないことを確かめる（`default.nix` の 4.1・4.2）。
#
# - 上流の option：merge されない値（真偽値・文字列など）の書き手は、
#   Program と base の file のうち、1 つだけ。merge される値（list・
#   attribute set など）は、どの file も書けて、どの定義も残る。
# - entry の option：上の層の file だけが、下の層の file の定義を、優先度
#   （`mkDefault`・`mkForce` など）で置き換える。上の層が決めた値は、
#   下の層から変えられない。同じ優先度の定義は、型のとおりに、
#   module system が合わせるか、止める。
#
# `configuration.nix` が、単位の file の定義を `dotfiles.loader.writes` に
# 記録し、下の `module` を import する。`writes` は、option の型に沿って、
# 定義を、merge されない値までたどる。途中の、merge される所も数える。
# module system は、option と、attribute set の key ごとに、いちばん強い
# 優先度の定義だけを残し、ほかを黙って捨てるから。条件が偽の `mkIf` の下は、
# 数えない。だから、選ばれていない Provider は、何も書かない。
#
# ここで知らない型は、1 つの値とみなす。入れ子の構成に渡す module は、
# 外の構成ではたどらない。入れ子の構成は、外の構成の module と記録も持つので、
# その構成の中で、両方を比べる（`configuration.nix`）。
#
# 届かない所。submodule の値に、module の形（関数など）で書いたものは、
# 中をたどらない。その中で、ほかの file の値を消しても、止まらない。
{ lib }:
let
  inherit (import ./file.nix { inherit lib; }) quote;

  # `mkOverride` のない定義の優先度。
  plain = lib.modules.defaultOverridePriority;

  # `mkMerge`・`mkOrder`・`mkOverride` と、条件が真の `mkIf` の、中の値と、
  # その優先度。`priority` は、`value` の外で決まった優先度。
  open =
    priority: value:
    let
      type = value._type or null;
    in
    if type == "merge" then
      lib.concatMap (open priority) value.contents
    else if type == "if" then
      lib.optionals value.condition (open priority value.content)
    else if type == "order" then
      open priority value.content
    else if type == "override" then
      open value.priority value.content
    else
      [ { inherit priority value; } ];

  isSet = value: lib.isAttrs value && !lib.isDerivation value && !lib.isFunction value;

  # どの定義も残る型。
  adding = [
    "listOf"
    "separatedString"
    "deferredModule"
  ];

  # `value` が、`path` の下に書くもの。`tree` は、宣言された option を持つ。
  inTree =
    tree: path:
    let
      freeform = tree._module.freeformType.value or null;
      # `node` は、`tree` の中の、`below` にある部分。
      walk =
        node: below: priority: value:
        lib.concatMap (
          item:
          lib.concatMap (
            name:
            let
              child = node.${name} or null;
              here = below ++ [ name ];
              inner = item.value.${name};
            in
            if name == "_module" then
              [ ]
            else if child == null then
              # 宣言されていない名前は、`tree` に freeform の型があれば、
              # `tree` から見た path で、その型に入る。`path` そのものは、
              # もう数えてある。freeform の型がなければ、module system が
              # 知らせる。
              lib.optionals (freeform != null) (
                lib.filter (write: write.path != path) (
                  inType freeform path plain (lib.setAttrByPath here (lib.mkOverride item.priority inner))
                )
              )
            else if lib.isOption child then
              inType child.type (path ++ here) item.priority inner
            else
              walk child here item.priority inner
          ) (lib.attrNames item.value)
        ) (lib.filter (item: isSet item.value) (open priority value));
    in
    walk tree [ ] plain;

  # `value` が、`path` と、その下に書くもの。`type` は、`value` の型。
  inType =
    type: path: priority: value:
    let
      name = type.name or null;
      nested = type.nestedTypes or { };
      each = f: lib.concatMap f (open priority value);
      # `path` に書く定義 1 つ。
      write = fields: item: [
        (
          {
            inherit path;
            inherit (item) priority;
            # ほかの定義と合わさるか。
            merges = false;
            # 同じ優先度の、ほかの定義を、黙って置き換えるか。
            replaces = false;
          }
          // fields
        )
      ];
      merged = write { merges = true; };
      single = write { };
      # attribute set の定義 1 つ。`child` は、key とその値が書くもの。
      keys =
        child: item:
        if isSet item.value then
          merged item ++ lib.concatLists (lib.mapAttrsToList child item.value)
        else
          single item;
      below = elemType: key: inType elemType (path ++ [ key ]) plain;
    in
    if lib.elem name adding then
      each merged
    else if name == "attrsOf" || name == "lazyAttrsOf" then
      each (keys (below nested.elemType))
    else if name == "submodule" then
      let
        inside = inTree (type.getSubOptions path) path;
      in
      each (item: merged item ++ inside item.value)
    else if name == "nullOr" then
      each (
        item:
        if item.value == null then single item else inType nested.elemType path item.priority item.value
      )
    else if name == "either" then
      each (
        item:
        inType (
          if nested.left.check item.value then nested.left else nested.right
        ) path item.priority item.value
      )
    else if name == "coercedTo" then
      each (
        item:
        if nested.finalType.check item.value then
          inType nested.finalType path item.priority item.value
        else if
          # 変換した後の値は、ここでは分からない。attribute set に変わるなら、
          # 同じ key の衝突は、module system が知らせる。
          lib.elem nested.finalType.name (
            adding
            ++ [
              "attrsOf"
              "lazyAttrsOf"
            ]
          )
        then
          merged item
        else
          single item
      )
    else if name == "anything" then
      each (keys (below type))
    else if
      lib.elem name [
        "attrs"
        # 型を書かなかった option。
        "unspecified"
        # Home Manager の、順番を持つ項目（`home.activation` など）。
        "dagOf"
        # `nixpkgs.config`。
        "nixpkgs-config"
      ]
    then
      # 後の定義が、key ごとに置き換える。
      each (
        keys (
          key: inner:
          map (
            item:
            item
            // {
              path = path ++ [ key ];
              merges = false;
              replaces = true;
            }
          ) (lib.concatMap merged (open plain inner))
        )
      )
    else
      each single;

  # `definitions`（1 つの module の定義）が書くもの。
  writes = options: lib.concatMap (inTree options [ ]);

  # 1 つの path の書き手 `writers` の、食い違い。1 つにつき、メッセージ 1 つ。
  # `writers` は、file ごとに 1 つ。`above` は、層 `upper` が層 `lower` より
  # 上かどうか。
  conflicts =
    above: path: writers:
    let
      files = some: quote (lib.naturalSort (map (writer: writer.file) some));
      strongest = lib.foldl' lib.min (lib.head writers).priority (map (writer: writer.priority) writers);
      kept = lib.filter (writer: writer.priority == strongest) writers;
      others = lib.filter (writer: writer.priority != strongest) writers;
      inEntry = lib.head (lib.head writers).path == "dotfiles";
      # 黙って消えてはいけないのに、消える定義。
      dropped = lib.filter (
        lower: !(inEntry && lib.all (upper: above upper.layer lower.layer) kept)
      ) others;
      single = lib.filter (writer: !writer.merges) writers;
      replacing = lib.filter (writer: writer.replaces) kept;
      written = some: "`${path}` を ${files some} が書いている";
    in
    if !inEntry && lib.length single > 1 then
      [
        "${written writers}。上流の option のうち、merge されない値と、仕組みが型を知らない値は、1 つの file だけが書く。持ち主の file に残す。いくつもの単位が必要とするなら、base の単位が書き、ほかの単位は、その entry の option に書く（nix/loader/default.nix 4.1）。"
      ]
    else if inEntry && lib.length replacing > 1 then
      [
        "${written replacing}。この型は、最後の定義だけを黙って残すので、1 つの file だけが書く。`lib.types.attrsOf` のような merge する型にすれば、どの file も書ける（nix/loader/default.nix 4.1）。"
      ]
    else
      lib.optional (dropped != [ ])
        "`${path}` は、${files kept} の定義（優先度 ${toString strongest}）だけが残り、${files dropped} の定義が消える。${
          if inEntry then
            "entry で、ほかの file の値を置き換えられるのは、上の層だけ。下の層は、置き換えられてよい値を `lib.mkDefault` で書く。同じ層の単位の間では、上の層が決める（nix/loader/default.nix 4.2）"
          else
            "merge される上流の option では、どの file の定義も残す。`lib.mkForce` も `lib.mkDefault` も付けずに書く。ほかの file の値は、その単位の entry の option で変える（nix/loader/default.nix 4.1）"
        }。";
in
{
  inherit writes;

  # `layers`（上から下の順）の単位の file の記録を宣言し、書き手の
  # 食い違いごとに、assertion を失敗させる。
  # key があるので、module system は、これを 1 回だけ読み込む。
  module =
    layers:
    { options, config, ... }:
    let
      depth = layer: lib.lists.findFirstIndex (other: other == layer) null layers;
      # path ごとの、それを書く file。1 つの file が何度も書くと、
      # いちばん強い優先度の定義が残る。入れ子の構成では、1 つの file の
      # 記録が、いくつもある。
      writers = lib.zipAttrs (
        lib.mapAttrsToList (
          file: records:
          lib.mapAttrs
            (_: some: {
              inherit file;
              inherit (lib.head records) layer;
              inherit (lib.head some) path;
              priority = lib.foldl' lib.min (lib.head some).priority (map (write: write.priority) some);
              merges = lib.all (write: write.merges) some;
              replaces = lib.any (write: write.replaces) some;
            })
            (
              lib.groupBy (write: lib.showOption write.path) (
                writes options (lib.concatMap (record: record.definitions) records)
              )
            )
        ) (lib.groupBy (record: record.file) config.dotfiles.loader.writes)
      );
    in
    {
      _file = "option の書き手（nix/loader/writers.nix）";
      key = "nix/loader/writers.nix";
      options.dotfiles.loader.writes = lib.mkOption {
        type = lib.types.listOf lib.types.raw;
        default = [ ];
        internal = true;
        description = "単位の file が書くもの。仕組みが、file ごとに { file, layer, definitions } の形で記録する。";
      };
      config.assertions =
        map
          (message: {
            assertion = false;
            inherit message;
          })
          (
            lib.concatLists (lib.mapAttrsToList (conflicts (upper: lower: depth upper < depth lower)) writers)
          );
    };
}
