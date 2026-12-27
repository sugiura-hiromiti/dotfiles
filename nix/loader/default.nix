# dotfiles の構造の目的と、そこから導いた役割と規則。
# 構造で決められないものだけを、言葉にする。規則から決められる細部は書かず、
# 実装で決める。
#
# コメントとエラーは、「4.1」のような番号で、ここの規則を指す。
# 1 は移行前の構造の問題だったので、もうない。仕組みが規則をどう守らせるかは、
# `nix/loader/` のそれぞれの file の冒頭に、規則を直すときの手順は、
# AGENTS.md に書く。
#
# ## 2. 目的
#
# 1. 1 つの単位のコードが、target をまたいで 1 つの directory にまとまる。
# 2. 仕組みが読み込む `.nix` が、すべて flake module という 1 つの形の
#    file になり、「この file は何か」を問わずに読める。
# 3. 層の規則（値ごとに所有者は 1 つ、層の間の依存は一方向）が、
#    評価で強制される。破っている自覚なしに書ける経路を残さない。
# 4. 一時的な措置と試みが、本体と分かれた 1 か所（exception）に集まり、
#    置き場所だけで「規則ではない」と分かる。本体は、exception 以外のすべてを
#    指す。
# 5. 文脈を知らない第三者が、directory の path と option の path だけを
#    手がかりに、何がどこにあるかを読み取れる。
#
# ## 3. 役割
#
# 何をどこに置くかは、役割で決める。1 つの単位を 1 つの directory にする。
# 単位は、次の 5 つの層のどれかに入る。上から下へ並べてある。
#
# - 道具（`tools`）：Host や構成を材料にして、flake の出力を作る
#   （installer・ci・update・formatting など）
# - Host（`hosts`）：何を使うかを選び、その機器に固有の事実を渡す。
#   deployment（同じ Host を動かす、実機や仮想機械の違い）も含む
# - Feature（`features`）：目的と振る舞いを公開し、実現の手段を隠す。
#   どの Program を使い、どう組み合わせるかを決める
# - Program（`programs`）：1 つの app を受け持つ。その app を入れ、
#   上流の option で設定する
# - base（`base`）：どの app にも属さない土台（boot・networking・theme など）
#   と、上の層が読み、下の層が満たす約束（Provider の欄の形など）を受け持つ
#
# - library（`nix/library/`）は、単位ではなく、どの層にも入らない。
#   どの単位の知識でもない、構成によって変わらない関数と値を持つ。
#   `nix/library/settings.nix`・`nix/library/tables.nix` のような、
#   単位の書き方を助ける関数がこれに当たる。
# - 構成は、仕組みが Host から組み立てる、Home Manager・NixOS・nix-darwin の
#   設定。道具やテストが自分で作る評価（installer の ISO など）は含まない。
#   上流の option は、この 3 つと外部の module が宣言する option。
# - 仕組みは、file を読み込み、規則を掛け、構成と出力を組み立てるコードで、
#   単位の外（`nix/loader/`）に置く。構成を見分ける値（どの
#   Host・deployment・target・account・runtime の構成か）は、仕組みが base の
#   entry に、読み取り専用で書く。
#
# ## 4. 規則
#
# ### 4.1 値ごとに所有者は 1 つで、path が所有者を決める（目的 1・2・5）
#
# - `.nix` は directory から自動で読み込む。読み込みから外す印は作らない。
# - file が書けるのは、自分の path が指す option だけ。
#   `nix/layers/programs/mpv/home.nix` は `layers.programs.mpv.home` を、
#   `nix/library/settings.nix` は `library.settings` を書く。1 つの option を
#   複数の file に分けるときは、option の名前の directory に置く
#   （`home/browser.nix` も `home` に書く）。
# - 構成の中では、Feature・Program・base の単位が
#   `dotfiles.<層>.<名前>` という entry を所有し、その中だけに option を
#   宣言する。上流の option を書けるのは Program と base だけで、
#   package を入れるのも、この 2 つだけ。merge されない上流の値
#   （真偽値・文字列など）を書けるのは、1 つの file だけ。
# - 値と関数は、何についての知識かで持ち主を決め、その単位に置く。
#   ほかの単位と共有しても、持ち主は変わらない。構成ごとに変わる値は entry の
#   option に、変わらない値と関数は flake 側の `layers.<層>.<名前>.values` に
#   書く。library に置くのは、どの単位の知識でもないものだけ。
# - 出力（`checks`・`apps`・構成など）と、単位をまたぐ集計は、それぞれが自分の
#   option に書いたものを、仕組みが集める。
# - 名前はコードの識別子に合わせ、独自の用語を増やさない。単位の名前は
#   directory の名前で、entry でも同じ綴りで書く。file の中で、
#   名前を別の値として書かない。
#
# ### 4.2 影響は上の層から下の層へ、所有者の entry を通す（目的 3）
#
# - 設定するのは、下の層だけ。相手の entry にある option に書く。
#   同じ層には設定できないので、同じ層の知識は、使う側が読む。
# - 読むのと要求するのは、同じ層と下の層だけ。読む向きは、構成の中の値にも、
#   flake 側の値にも、同じように掛かる。flake 側でほかの単位から読めるのは、
#   `values` と、自分で組み立てる評価（道具の出力やテスト）に入れる class の
#   module。構成を組み立てるのは、仕組みだけ。要求は、相手の `enable` を
#   書かずに、自分の entry に相手の名前と理由を書く。誰が何のために
#   有効にしたかが残る。
# - Host と Feature は、上流の option に触れず、下の層の entry を通す。
#   直接触れると、持ち主を通らない近道ができる。
# - library は、層の下に置く。どの層からも使えるが、library はどの単位にも
#   依存しない。
#
# ### 4.3 禁じたものを外すのではなく、許したものだけを渡す（目的 3）
#
# - 引数・構成の値・directory の、どれも同じ。file が受け取るのは、
#   名前で挙げた引数、4.2 で許された範囲の値、自分の単位の directory だけ。
#   ほかの単位の file を path で読むと、評価が止まる。
#   道具だけは、リポジトリ全体の source と、集めた出力も受け取る。
# - input は 1 つずつ名前で受け取り、specialArgs や overlay では配らない。
#   どの file が何を使うかが、引数で分かる。
# - 上流の module が注入する引数（`reaperActions` など）は、その input を
#   受け取った単位の中でだけ、名前で挙げて受け取れる。
# - `options` は型だけを見せる。値を見せると、読む向きの規則を迂回できる。
# - 1 つの単位の誤り（規則の違反や構文エラー）は、その単位を使う評価だけを
#   止める。devShell と formatter まで止まると、直す道具が使えなくなる。
# - 違反が止まることと、誤りが広がらないことは、偽の file で確かめる。
#   典型は、`self` や `../` でほかの単位を読む file、構文エラーのある file
#   （`imports` に並べると、全部が止まる）、誤りのある Host（`systems` を
#   Host から作ると、devShell まで止まる）など。
#
# ### 4.4 収まらないものは、すべて exception に置く（目的 4）
#
# - exception は、規則として置くものではないもの（一時的な措置、試み、
#   規則に収まらないもの）を引き受けるバッファ。特権を持つ flake module で、
#   書く option は本体と同じく path で決まり（本体の option に書く file は、
#   `nix/exception/<名前>/` の下に本体と同じ path で置く）、
#   中身には 4.1〜4.3 が掛からない（本体と同じ値に書いても、
#   書き手に数えない）。こうすると、exception の誤りも、それを使う評価だけを
#   止める。穴は、この 1 か所に限る。規則を破らない一時的な措置も、
#   本体に TODO のコメントで残さず、ここに置く。
# - 機械的に守るのは境界だけ。本体は exception を読まない（4.3 で渡さない）。
#   exception を外しても評価が通る。
# - `nix/exception/<名前>/` に 1 つの entry を置き、`reason`（理由）と
#   `reviewBy`（見直しの期限）を必ず書く。
# - `reviewBy` を過ぎた exception は、誤りと同じように、それを使う評価だけを
#   止める。止まった理由と次にすることを、エラーに出す。期限は 8 桁の日付で
#   書き、flake の更新時刻（`self.lastModifiedDate`）と比べる。pure な評価には
#   現在時刻がないので、flake の読み方で時刻がずれることは許す。
# - target や Host の欄は持たない。欄を持たせると、バッファがアーキテクチャの
#   軸を背負い、2 つ目のアーキテクチャになる。時間だけは前提にする。
#   時間を稼ぐことが、バッファの役割だから。
# - 追加と延命（期限の延長、作り直し）は、利用者が判断する。正当化のコストは
#   文章の長さではなく、偽りにくいもの（承認、上流のバグならそれを再現する
#   check）で払う。
#
# ### 4.5 規則からは決まらず、決めたこと
#
# - Feature と、それが要求する Program は、同じ directory にまとめない。
#   複数の Feature が要求する Program（emacs・yazi・gh など）の
#   置き場所がなくなる。
# - 層の file は `<class>.nix` に分ける。class は
#   `home`・`nixos`・`darwin` と、全 class に届ける `common`。混ざると、
#   「この行はどの評価に入るか」を毎回読み解くことになる。
# - flake 側で層の単位をまとめる option は、`layers` と呼ぶ。構成の中の名前
#   （`dotfiles`・`programs`・`home`）とも、flake-parts の名前
#   （`modules`）とも重ならないので、`config` を受け取り忘れても、
#   評価がすぐに止まる。
# - 同じ層の要求が循環することは、禁じず、見つける仕組みも作らない。
#   評価が止まるか、要求のとおりになるかのどちらかで、黙って間違うことはない。
# - テストは、試すもの（単位か仕組み）と同じ directory に置く。
#   どの種類のテストを書くかは、AGENTS.md のとおり。
# - AGENTS.md に書くのは、構造で決められない判断の手順だけ。一時的な措置は
#   exception に置くこと、期限の来た exception で止まったら、
#   延命せずに利用者に報告すること、など。

# Reads the `.nix` files of `nix/library/`, `nix/layers/` and `nix/exception/`
# below `root`, the repository, and returns the module of the flake side that
# `load.nix` makes of them and of `inputs`, the inputs of the flake.
#
# Each entry of the library, a file or a directory, and each unit, the
# directory `nix/layers/<layer>/<name>/`, is copied to the store on its own,
# and its files are read from the copy, so that a path in them reaches
# nothing outside it (4.3). So is each exception,
# `nix/exception/<name>/`: it reads the body through `config`.
#
# Of the other files, it only finds the reports of the deployments of the
# Hosts, `nix/layers/hosts/<host>/deployments/<deployment>/facter.json`: a
# NixOS system has no configuration before its report is there
# (`assembly.nix`).
{ lib }:
{
  root,
  inputs ? { },
}:
let
  load = import ./load.nix { inherit lib; };

  # The files below `nix/<directory>/`, if it is there, by their paths relative
  # to it.
  files =
    directory:
    let
      path = root + "/nix/${directory}";
    in
    lib.optionals (builtins.pathExists path) (
      lib.concatLists (
        lib.mapAttrsToList (
          name: type:
          if type == "directory" then
            map (file: "${name}/${file}") (files "${directory}/${name}")
          else
            [ name ]
        ) (builtins.readDir path)
      )
    );

  # The entries of the `.nix` files of `nix/<part>/`, by their paths below
  # `nix/`. Each file is read from a copy of what holds it: the first `depth`
  # parts of its path, a file or a directory.
  read =
    part: depth:
    let
      paths = lib.filter (lib.hasSuffix ".nix") (files part);
      holder = path: lib.concatStringsSep "/" (lib.take depth (lib.splitString "/" path));
      copies = lib.genAttrs (lib.unique (map holder paths)) (
        held:
        builtins.path {
          path = root + "/nix/${part}/${held}";
          name = lib.concatStringsSep "-" ([ part ] ++ lib.splitString "/" (lib.removeSuffix ".nix" held));
        }
      );
    in
    lib.listToAttrs (
      map (
        path:
        lib.nameValuePair "${part}/${path}" {
          file = "nix/${part}/${path}";
          value = import "${copies.${holder path}}${lib.removePrefix (holder path) path}";
        }
      ) paths
    );
in
load {
  inherit inputs;
  entries = read "library" 1 // read "layers" 2 // read "exception" 1;
  reports = map (path: "nix/layers/hosts/${path}") (
    lib.filter (path: baseNameOf path == "facter.json") (files "layers/hosts")
  );
}
