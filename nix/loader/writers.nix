# 構成の中の、上流の option の書き手。merge されない値（真偽値・文字列など）の
# 書き手は、Program と base の file のうち、1 つだけ（`default.nix` の 4.1）。
#
# `configuration.nix` が、Program と base の file が渡す module の定義を
# `dotfiles.loader.writes` に記録し、下の `module` を、その module と並べて
# import する。`writes` は、宣言された option とその型に沿って、定義を、
# merge されない値までたどる。list と、行を連ねる文字列と、module は、
# 定義を合わせるので、書き手を数えない。attribute set は、key ごとに 1 つの
# 値とみなす。条件が偽の `mkIf` の下の定義は、数えない。だから、選ばれていない
# Provider は、何も書かない。定義は、どの優先度でも数える。ほかの file が
# 上書きする `mkDefault` も、2 つ目の書き手になる。ここで知らない型は、
# 1 つの値とみなす。attribute set でない定義（submodule の中の関数など）は、
# たどらない。
{ lib }:
let
  inherit (import ./file.nix { inherit lib; }) quote;

  # `mkMerge`・`mkOrder`・`mkOverride` と、条件が真の `mkIf` の、中の値。
  open =
    value:
    let
      type = value._type or null;
    in
    if type == "merge" then
      lib.concatMap open value.contents
    else if type == "if" then
      lib.optionals value.condition (open value.content)
    else if type == "order" || type == "override" then
      open value.content
    else
      [ value ];

  isSet = value: lib.isAttrs value && !lib.isDerivation value;
  sets = value: lib.filter isSet (open value);

  # どの定義も残る型。
  adding = [
    "listOf"
    "separatedString"
    "deferredModule"
  ];

  # `value` が、`path` の下に書く path。`tree` は、宣言された option を持つ。
  inTree =
    tree: path:
    let
      freeform = tree._module.freeformType.value or null;
      # `node` は、`tree` の中の、`below` にある部分。
      walk =
        node: below: value:
        lib.concatMap (
          set:
          lib.concatMap (
            name:
            let
              child = node.${name} or null;
              here = below ++ [ name ];
            in
            if name == "_module" then
              [ ]
            else if child == null then
              # 宣言されていない名前は、`tree` に freeform の型があれば、
              # `tree` から見た path で、その型に入る。なければ、
              # module system が知らせる。
              lib.optionals (freeform != null) (inType freeform path (lib.setAttrByPath here set.${name}))
            else if lib.isOption child then
              inType child.type (path ++ here) set.${name}
            else
              walk child here set.${name}
          ) (lib.attrNames set)
        ) (sets value);
    in
    walk tree [ ];

  # `value` が、`path` の下に書く path。`type` は、`value` の型。
  inType =
    type: path: value:
    let
      name = type.name or null;
      nested = type.nestedTypes or { };
      each = f: lib.concatMap f (open value);
      keys =
        elemType: set:
        lib.concatMap (key: inType elemType (path ++ [ key ]) set.${key}) (lib.attrNames set);
    in
    if lib.elem name adding then
      [ ]
    else if name == "attrsOf" || name == "lazyAttrsOf" then
      each (set: if isSet set then keys nested.elemType set else [ path ])
    else if name == "submodule" then
      inTree (type.getSubOptions path) path value
    else if name == "nullOr" then
      each (set: if set == null then [ path ] else inType nested.elemType path set)
    else if name == "either" then
      each (set: inType (if nested.left.check set then nested.left else nested.right) path set)
    else if name == "coercedTo" then
      each (
        set:
        if nested.finalType.check set then
          inType nested.finalType path set
        else
          # 変換した後の値は、ここでは分からない。attribute set に変わるなら、
          # 同じ key の衝突は、module system が知らせる。
          lib.optional (
            !lib.elem nested.finalType.name (
              adding
              ++ [
                "attrsOf"
                "lazyAttrsOf"
              ]
            )
          ) path
      )
    else if name == "anything" then
      each (set: if isSet set then keys type set else [ path ])
    else if
      lib.elem name [
        # 後の定義が、key ごとに置き換える。
        "attrs"
        # Home Manager の、順番を持つ項目（`home.activation` など）。
        "dagOf"
        # `nixpkgs.config`。
        "nixpkgs-config"
      ]
    then
      each (set: if isSet set then map (key: path ++ [ key ]) (lib.attrNames set) else [ path ])
    else
      each (_: [ path ]);

  # `definitions`（1 つの module の定義）が、`dotfiles` の外に書く path。
  writes =
    options: definitions:
    lib.unique (
      lib.concatMap (set: inTree options [ ] (removeAttrs set [ "dotfiles" ])) (
        lib.concatMap sets definitions
      )
    );
in
{
  inherit writes;

  # 記録を宣言し、2 つ以上の file が書く値ごとに、assertion を失敗させる。
  # key があるので、module system は、これを 1 回だけ読み込む。
  module =
    { options, config, ... }:
    let
      # path ごとの、それを書く file。
      writers = lib.zipAttrs (
        map (
          { file, definitions }:
          lib.listToAttrs (
            map (path: lib.nameValuePair (lib.showOption path) file) (writes options definitions)
          )
        ) config.dotfiles.loader.writes
      );
    in
    {
      _file = "the writers of the upstream options (nix/loader/writers.nix)";
      key = "nix/loader/writers.nix";
      options.dotfiles.loader.writes = lib.mkOption {
        type = lib.types.listOf lib.types.raw;
        default = [ ];
        internal = true;
        description = "What each file of a Program or a base unit writes, as { file, definitions }, which the mechanism records.";
      };
      config.assertions = lib.mapAttrsToList (path: files: {
        assertion = lib.length files == 1;
        message = "`${path}` is written by ${quote (lib.naturalSort files)}, but a value of an upstream option that does not merge has one writer: one file of the Programs and base (nix/loader/default.nix 4.1).";
      }) writers;
    };
}
