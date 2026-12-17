# flake module を単位にした構造

dotfiles の構造を、flake module を単位にした形へ移すための設計書。目指す形と、その理由だけを書く。進み具合は jj の履歴に残し、ここには書かない。移行が終わったら、規則を読み込みの関数の冒頭のコメントに移し、この文書は消す。

## この文書の言葉

- **flake 側**: flake-parts が flake 全体で 1 回評価する側。flake module の外側の関数はここで動く。
- **構成側**: Home Manager・NixOS・nix-darwin が、構成ごとに評価する側。
- **単位**: 1 つの directory にまとめるもの。Feature・Program・base の話題・道具の、それぞれ 1 つ。
- **道具**: 構成ではなく、flake の出力を作る単位（installer・ci・update・drv-paths・formatting など）。
- **組み立て**: 層の module と Host から構成を作る部分（移行前の `nix/configurations/`）。
- **本体**: exception と library 以外のすべて。

## 1. 実現したいこと

- 1 つの単位のコードが、target をまたいで 1 つの directory にまとまる。
- すべての `.nix` が flake module という 1 つの形の file になり、「この file は何か」を問わずに読める。
- 層の規則（値ごとに所有者は 1 つ、依存は一方向）が、穴なく評価で強制される。AGENTS.md が規則の保証を主張しなくて済む。
- 一時的な措置と試みが、本体と分かれた 1 か所（exception）に集まり、置き場所だけで「規則ではない」と分かる。
- 文脈を知らない第三者が、directory の path と option の path だけを手がかりに、何がどこにあるかを読み取れる。

## 2. 動機

移行前の構造で起きていること。例は移行前の時点のもの。

### 単位が target と種類で割れている

- Feature の宣言は `nix/modules/shared/features/` に、実装は `nix/modules/home/features/`・`nix/modules/nixos/features/`・`nix/modules/darwin/features/` にあり、別の tree に分かれている。
- 同じ名前の Program が、target ごとに別の場所にある。niri は `home/programs/` と `nixos/programs/` に、krita と omniwm は `home/programs/` と `darwin/programs/` に分かれている。
- installer に関わる 31 file が、`nix/installer/`・`nix/apps/build-installer/`・`nix/flake/installer.nix`・`nix/configurations/nixos-bootstrap*.nix`・`nix/tests/meta/`・`nix/tests/behavior/`・base の `impermanence/`・`storage/` の 8 か所にある。
- fileAssociations が、shared の宣言、Home の実装とその部品、base の `launch-services.nix`・`mime-apps.nix`・`providers.nix` に広がっている。
- 出力の種類や役割で分けた入れ物（`nix/apps/`・`nix/flake/`・`nix/lib/`）に、別々の単位が同居している。

### 層の規則に穴がある

`nix/lib/layer-module.nix` は、`config` など一部の引数を置き換え、残りをそのまま通している。そのため、次のものは評価を通る。

- `options` 引数の `.value` を通した読み取り（全層）
- Program と base による `osConfig` の読み取り
- specialArgs（`host`・`accounts`・`systemTargetKind` など）の読み取り
- Feature による、他の Feature の選択（`terminal.provider` など）の書き込み
- Feature・Program・base による、他の Program の名前空間への option の宣言
- Program と base による、`config._module`（`args`・`specialArgs`）の読み取り
- NixOS の Program と base による、`config.home-manager.users.<名前>` を通した Home の Feature の読み書き
- Program と base による、`config.specialisation`・`config.virtualisation.vmVariant`・`config.system.build.images` など、別の構成を通した Feature の読み取り
- base による、`specialisation.<名前>.configuration` の中での Feature の書き込み
- `config.dotfiles.meta.upstreamWrites` を通した、他の Program の定義の読み取り

また、包むかどうかが import の順で決まる。包んだ module は元の file と同じ key を持つので、同じ file を素の path で先に読む module があると、包まない方が残る（NixOS の構成では、`nixos-bootstrap.nix` が浅く import する `shared/base/paths.nix` がこれに当たる）。`base/impermanence/` と `base/storage/` は包まれず、上流の値の書き手の検査からも外れている。

### 上流の module と input が、使う所から離れている

組み立ての module の一覧（`modulesFor`）に、catppuccin・glide・reaper-flake などの上流の module が並んでいる。特定の Program や Feature だけが使う値（`reaperFlake`・`virtualKeyboardAdapter` など）も、specialArgs で全 module に配っている。`mcpServerPackages` は、配られているだけで使う module がない。

### 値の共有が path の import になっている

NixOS の osk が Home の `wvkbd/signals.nix` を、firefox と glide が `firefox-common.nix` を、installer と impermanence が `storage/layout.nix` を、path で import している。どの依存を許すかを、構造で決められない。

### 一時的な措置が、コメントでしか分からない

mcp の Program は、上流のビルドエラーのため Darwin で serena を止めている。それを示すのは TODO のコメントだけ。1 台の Mac の Host file にある `CLAUDE_CODE_CERT_STORE` は、理由のコメントはあるが、一時的だとは書かれていない。コメントを書き忘れると、規則と一時的な措置の区別がつかない。

## 3. 判断の拠り所

ここにない場面で迷ったら、ここから判断する。

- **例外を作らず、1 つの規則で扱う。** 例外は、将来の AI エージェントによる場当たり的な実装を招く。規則に収まらないものは、本体ではなく exception に置く。
- **値ごとに所有者は 1 つ、依存は一方向。** Host から Feature、Program、上流の option へ。library にはどこからでも依存できるが、library は本体に依存しない。exception は本体に依存できるが、本体は exception に依存しない。
- **正しさは構造で保証する。** 禁じたものを外すのではなく、許したものだけを渡す。
- **値の受け渡しは構造で、path の参照は lint で止める。**
- **既存のコードは、振る舞いの根拠であって、構造の根拠ではない。** 「今そうなっている」「今のテストが前提にしている」は、この文書と違う形を選ぶ理由にならない。食い違えば、コードとテストのほうを直す。既存の形を残すときは、1 章か 3 章のどれに基づくかを示す。振る舞いは変えず、コードを消す前に、それがある理由をコメントと履歴で確かめる。
- **構造で決められないものだけを、言葉にする。** AGENTS.md に残るのは判断の手順であって、規則の保証ではない。
- **名前はコードの識別子に合わせる。** directory の path と option の path を一致させ、独自の用語を増やさない。

## 4. 決めたこと

### 4.1 単位は flake module

- すべての `.nix` を flake-parts の flake module にし、directory から自動で読み込む。file の形が 1 つになり、flake の出力と構成側の module を、同じ単位から出せる。どの file が何を出せるかは、種類ごとに決める（4.3）。
- 1 つの単位を複数の file に分けても、配線は要らない。同じ option に複数の file が書けば、`deferredModule` が 1 つの module にまとめる。
- 読み込みから外す印（`_` など）は使わない。値だけの `.nix` は置かず、library、単位の値、使う file の中のどれかに書き（4.4）、テストの fixture は値にする（4.6）。Host の情報（移行前の `meta.nix`）も、それを option として書く flake module にする。
- 読み込みの関数そのもの（file を走査して包むコード）は flake module にできないので、読み込む tree の外に置く。

### 4.2 置き場所と名前

- 1 つの単位を 1 つの directory にする。
- Feature と、それが要求する Program は、同じ directory にまとめない。まとめると、複数の Feature が要求する Program（emacs・yazi・gh など）の置き場所がなくなり、directory で層を決める仕組みも崩れる。
- 層の directory は `nix/layers/<層>/<名前>/` とし、その中の file は `layers.<層>.<名前>.<class>` を書く。層は `features`・`programs`・`base`、class は `home`・`nixos`・`darwin` と、全 class に届ける `common`。path から option が、option から path が分かる。`layers` は層の仕組み（`layer-module.nix`）の語で、構成側の名前（`dotfiles`・`programs`・`home`）とも flake-parts の名前（`modules`）とも重ならない。そのため、内側の module で `config` を受け取り忘れても、評価がすぐに止まる。
- 1 つの file は 1 つの class だけを書き、class は file 名で示す（`home.nix` など）。Feature の宣言のように全 class に届ける部分は、`common.nix` に書く。1 つの file に Home と NixOS が混ざると、「この行はどの評価に入るか」を毎回読み解くことになる。
- Feature の directory 名を、option 名（camelCase）とそろえる。読み込みの関数が path から Feature の名前を知れるので、Feature が他の Feature の選択を書くことを止められる。
- どの層の単位も、構成側に自分の entry を 1 つ持つ。Feature は `dotfiles.features.<名前>`、Program は `dotfiles.programs.<名前>`、base は `dotfiles.base.<名前>`。移行前の base は `dotfiles.nixos.boot` や `dotfiles.session` のように entry がそろわず、path から option が分からなかった。target ごとに分かれていた同じ名前の base（`theme`・`users` など）は、1 つの単位にまとめる。
- 単位の名前は path から決まる。file が名前を書くのは option の path の中だけにし、`name = "mpv"` のように別の値としては書かない。`layers.<層>.<名前>.<class>` の名前は、読み込みの関数が path と照らし合わせる。
- 種類別の入れ物（`nix/apps/`・`nix/flake/`・`nix/modules/shared/`・移行前の `nix/lib/` の大半）はなくす。

### 4.3 読み込みの関数

読み込みの関数は、path から file の種類と名前を決め、その file に渡すものと、その file が返してよいものを決める。表にない path と、表にない key を返す file は、評価を止める。

| 種類 | 置き場所 | 受け取るもの | 返してよいもの |
| --- | --- | --- | --- |
| 層の file | `nix/layers/<層>/<名前>/<class>.nix` | `lib`・名前で挙げた input・制限した `config`・単位の名前を入れた constructor | `layers.<層>.<名前>.<class>` と、上流の module の指定 |
| 単位の値 | `nix/layers/<層>/<名前>/values.nix` | library と同じ | `layers.<層>.<名前>.values` |
| 層のテスト | `nix/layers/<層>/<名前>/checks.nix` | 層の file と同じ | `perSystem` の `checks` |
| library | `nix/library/<名前>.nix` | `lib`・名前で挙げた input | `library.<名前>` |
| 仕組みと library のテスト | `nix/layers/` の外（5 章） | `lib`・`pkgs`・library・読み込みの関数と層の規則。本物の `layers` と Host は渡さない | `perSystem` の `checks` |
| 道具 | `nix/tools/<名前>/` | すべて | 自分の名前の option、flake の出力、外部の flake module の `imports` と、その option への書き込み |
| 組み立て | `nix/layers/` の外 | すべて | 構成の出力、`systems`、構成を作るための option、外部の flake module の `imports` と、その option への書き込み |
| Host・deployment | `nix/layers/` の外 | 書き方とともに決める（5 章） | Host の情報と、`dotfiles` だけを書く module |
| exception | `nix/exception/<名前>/` | すべて | 制限しない。`exception.<名前>` は必須 |

層の file・単位の値・テスト・library は、読み込みの関数が path から書く先の option を作り、中身はその値が要るときに読む。先にすべてを import すると、1 つの file の構文エラーで、devShell・formatter・`update` app まで止まる。

受け取るもの:

- 許したものだけを渡す。移行前の穴は、一部を置き換えて残りを通していたことから生じていた。
- 層の file の `config` で見えるのは、自分の entry（単位の値を含む）と library だけ。`self`・`options`・`withSystem`・`getSystem` は渡さない。
- 層のテストが返す `perSystem` の関数も包み、`pkgs`・`system`・`lib` だけを渡す。`perSystem` の関数は system ごとに 1 つの評価にまとまるので、包まないと `inputs'`・`self'` や、他の file の `checks` が見える。
- 道具・組み立て・exception には、すべてを渡す。flake 全体を扱うのが、これらの仕事だから。外部の flake module（treefmt-nix など）を読めるのも、これらだけ。
- input は 1 つずつ、名前で渡す。file が使う input が関数の引数として見え、`builtins.functionArgs` でデータとしても読める。`inputs.self` は渡さない。`{ inputs, ... }` のように inputs を丸ごと求める file と、`lib`・`config` などと名前がぶつかる input は止める。
- 名前で挙げた引数だけを渡す（`builtins.intersectAttrs (builtins.functionArgs f)`）。`args@{ ... }` と書いても、挙げていないものは見えない。`config._module.specialArgs` をたどる経路は、制限した `config` で塞ぐ。
- `mkFeature`・`mkProgram` などの constructor は、読み込みの関数が単位の名前を入れて渡す。移行前は file が `name = "mpv"` のように書いていて、path と食い違っても止まらなかった。
- 許していない引数を挙げた file は、その引数に既定値があっても止める。止めないと、渡されなかった引数の既定値が黙って使われ、構成が変わる。構成側の module でも同じ。

返してよいもの:

- 引数を絞るだけでは足りない。返す値の `imports` の中の関数には、`self` などが渡る。`perSystem` の中の `_module.args` は、全 file の `pkgs` を差し替えられる。表にない key を止めれば、どちらも書けない。`perSystem` が返す値の key も同じように調べる。
- 層の規則は、読み込みの関数が、層の file の返す module に掛ける。option に集まった後で掛けると、exception が同じ option に書いた分まで規則で止まる。

構成側:

- 構成側の module にも、層ごとに許した引数だけを渡す。specialArgs はなくす。Program や Feature が使う input は file の引数で受け取り、Host の値（`accounts`・`hostName` など）は、組み立てが構成側の読み取り専用 option に書く。
- 構成側の `config` は、許した名前だけを見せる。`dotfiles` は、層の規則で読めるものだけ。`dotfiles.meta` は見せない。
- Program は、別の Program が持つ上流の値を読まない。`config.programs.mcp` のように上流の option を経由しても、Program が別の Program を読むことに変わりはない。2 つの Program に同じ値が要るときは、Feature が両方に渡す。
- 上流の option も、許した名前だけを見せる。どの名前を許すかは、名前の持ち主の決め方とともに決める（5 章）。移行前の module が読む名前を、そのまま許す理由にはしない。別の構成を持つ option（`system.build.images`・`virtualisation.vmVariant` など）は見せない。外す名前を挙げる形にすると、そうした option が上流に増えるたびに穴が空く。
- 構成側の `options` は、型だけを見せる。`.value`・既定値・定義を見せると、制限した `config` を迂回して値を読める。上流の型を借りて option を宣言するには、型だけで足りる。
- `_module` と `home-manager` への書き込みは止める。`specialisation` と `virtualisation.vmVariant*` の中身には、外側と同じ層の規則を掛ける。`boot.nix` が `specialisation` を使うので、書き込み自体は止めない。
- option を宣言できるのは、自分の entry の中だけ。どの層でも同じ。
- 上流の module は、module そのものではなく、input の名前と属性（`glide` の `homeModules.default` など）で指定する。組み立てが input から取り出し、規則で包まずに入れる。規則の対象はこの repository の module だけで、この形なら自作の module は紛れない。包むと、書き手の検査が上流の `mkIf` の条件まで評価し、catppuccin のように、消された option を条件で読む module で止まる。

path の import（`../` など）と `builtins.getFlake` は lint で探す。

読み込みの関数と、それが掛ける層の規則は、読み込む tree の外に置く（4.1）。constructor も、読み込みの関数が名前を入れて渡すので、ここに置く。

### 4.4 library

- 構成を受け取らずに書ける共有の値と関数は library に置き、構成によって変わる値は構成側の option に置く。置き場所が判断ではなく規則で決まる。共有とは、2 つ以上の単位が使うこと。1 つの単位だけが使うものを library に出すと、単位のコードが 1 つの directory にまとまらない。単位の中の複数の file が使う値は単位の値（`values.nix`）に（移行前の `termfilechooser/wrapper.nix` と `reaper/helper/`）、1 つの file だけが使う値はその file の中に書く（`mpv/mime-types.nix`）。library は構成を受け取らないので、構成に依存する値はそもそも書けない。
- library は本体に依存しない。依存は本体から library への一方向にして、所有者の知識がなし崩しに library へ移るのを防ぐ。`layers` は層だけを指す名前なので、library は `nix/layers/` の外に置く。
- 移行前の `wvkbd/signals.nix`・`firefox-common.nix`・`storage/layout.nix` は library になる。
- 構成側で他の単位に見せる値（`active`・`*Providers` の表など）は、これまでどおり option で持つ。`readOnly` は定義を 1 つに限るだけで、誰が読めるかは決めない。誰が読めるかは、読み込みの関数が見せ方で決める。
- テスト用の値は、library に入れない。

### 4.5 exception

- exception は、規則として置くものではないもの（一時的な措置、試み、規則に収まらないもの）を引き受けるバッファ。本体に例外を作らずに済み、コメントを書き忘れても、置き場所が「規則ではない」と伝える。規則を破らない一時的な措置も、本体に TODO のコメントで残さず、exception に置く。
- 1 つの entry は、特権を持つ flake module 1 つ。`nix/exception/<名前>/` が `exception.<名前>` を書く。すべての引数を受け取り、flake 側（overlay・check・CI など）にも構成側にも書ける。構成側には、本体と同じ `layers.<層>.<名前>.<class>` に書く。層の規則は読み込みの関数が層の file に掛けるので（4.3）、exception の書き込みには効かない。
- 必須の項目は `reason`・`exit`・`reviewBy`。どの規則から外れるかは、書けるときに書く任意の項目。
- `exit` は bool を返す関数。受け取るのは、時計（`now`、中身は `self.lastModifiedDate`）・inputs・`lib`・`pkgs` だけで、本体の値は受け取らない。
- `reviewBy` は見直しの期限。`now` と同じ形の文字列（`20270131` のように先頭だけでもよい）で書き、そのまま比べる。`exit` が意味のない関数（`_: false`）でも、見直しの時期が来るようにする。`exit` が true を返すか、`now` が `reviewBy` を越えたら、その entry は出る時期にある。
- 出る時期にある entry があれば、構成の評価を止める。
  - 判定は exception の仕組みが行い、止める理由を、組み立てが宣言する option に書く。組み立てはこの一覧だけを読み、空でなければ構成の評価を止める。こうすれば、本体は exception を読まない。
  - 止めるのは構成の評価だけにし、組み立てが各構成を作るところで止める。flake 全体にかかる場所に置くと、devShell と formatter まで止まり、entry を直す道具が使えなくなる。
  - `update` app は、写したばかりの file を `path:` で評価するので、期限を過ぎるとすぐに止まる。input を更新した直後に `exit` が true になっても止まる。どちらも `flake.lock` は書き戻されない。entry を外すか見直してから、もう一度 `update` を実行する。
  - 時計は flake の読み方で変わる。`path:.` は最新の更新時刻、`.#` と `github:` は commit の時刻、store の path では 0。`drv-paths` と installer は store の path で読むので、期限では止まらない。drvPath の比較と install を止めないので、これでよい。
  - エラーには、entry の名前、`reason`、止まった理由（`exit` か `reviewBy` か）、次にすること（外すか、見直して `reviewBy` を延ばすか）を出す。entry と関係のない machine でも止まるので、エラーだけで対処が分かるようにする。
- target や Host の欄は持たない。効く範囲は、entry 自身のコードが決める。欄を持たせるとバッファがアーキテクチャの軸を背負い、例外の種類が増えるたびに欄が増えて、2 つ目のアーキテクチャになる。時間だけは前提にする。時間を稼ぐことが、バッファの役割だから。
- 機械的に守るのは境界だけ。本体は exception を読まない。exception を外しても評価が通る。必須の項目がある。外しても通ることは、`nix/exception/` を除き、`home`・`nixos`・`darwin` の 1 構成ずつを評価する check で確かめる。
- 追加は利用者の承認を条件にする。正当化のコストは文章の長さではなく、偽りにくいもの（承認、`exit`、上流のバグならそれを再現する check）で払う。entry を延命させる変更（`reviewBy` の延長、`exit` の条件の緩和、別の名前での作り直し）は、追加と同じく、利用者が判断する。
- 穴は exception の 1 か所に限る。deployment も Host と同じく `dotfiles` だけを書く。移行前の deployment は制限がなく、Host file の書き込みを制限したとき、規則に収まらない設定の逃げ場になった。上流の option が要る設定は base か Program の option にして deployment が選び、一時的な措置は exception に置く。

### 4.6 テスト

- テストは単位の directory に置き、その単位の flake module が `checks` に足す。移行前は、置き場所が `nix/apps/*/tests/` と `nix/tests/` の 2 通りあった。
- fixture は値にする。1 つのテストだけが使う値はそのテストの中に、複数のテストが使う値はテストの側に置く。テストされる側は、directory を読むのではなく値を受け取る形にする（Host の一覧は option から作り、path を探す lint は文字列を受け取る）。
- 仕組み（読み込みの関数・層の規則・組み立て）のテストは、偽の入力だけを使う。テストへの見せ方から本物の `layers` と Host を外して、これを守る。
- 読み込みの関数の走査そのものには、別のテストを持たない。実際の構成を評価するたびに必ず通る。
- 読み込みの関数と層の規則は、偽の file で破り方を 1 つずつ試し、どれも評価で止まることを確かめる。例: `args@{ ... }: args.self`、`{ config, ... }: config._module.specialArgs.self`、`perSystem = { self', ... }: …`、`{ inputs, ... }:`、`lib` という名前の input、`imports` を返す層の file、`perSystem` の中の `imports` と `_module.args`、`options` の `.value`、許した名前にない上流の option、別の Program が持つ上流の値、自分の entry の外への option の宣言、`specialisation` の中の Feature への書き込み、許していない引数に既定値を付けた file。

### 4.7 AGENTS.md と規則の置き場所

- 規則の保証は構造に任せる。AGENTS.md には規則の置き場所への案内だけを書き、評価が規則を保証するとは主張しない。
- AGENTS.md に残すのは、構造で決められない判断の手順だけ。たとえば、一時的な措置は exception に置くこと、exception の追加は利用者に確認すること。期限の来た exception で評価が止まったら、延命させずに作業を止め、理由と上流の現状を利用者に報告すること。
- 規則そのものは、読み込みの関数の冒頭のコメントに書く（移行前の `layer-module.nix`・`host-file.nix` と同じ）。

## 5. 決めていないこと

決めるまでは、実装で勝手に決めない。実際に書いてみないと決めにくいものは、8 章の試作で確かめる。

- 仕組みと library のテストの置き場所。
- 1 つの class を複数の file に分けるときの名前。
- 構成側で層ごとに渡す引数の一覧。`config`・`lib`・`pkgs`・型だけの `options` のほかに、上流の module が注入する引数（reaper の `reaperActions`・`reaperAppearance`）をどう受け取るか。
- 上流の名前の持ち主を、どう決めて、どう検査するか。案は、単位ごとに、持ち主となる上流の名前を宣言する形。次の 3 つも扱えること: 上流の補助関数（`config.lib.file`）、この repository の誰も書かない名前（`services.accounts-daemon`）、どれか 1 つを選ぶ Program が同じ名前に触れる場合（tuigreet と noctalia-greeter の `services.greetd`）。
- base の entry に、Feature と Program がどこまで書けるか（`session` や `*Providers` の表など）。
- 単位が上流の module を指定する option の形（4.3）。
- Host と deployment の新しい形。それぞれの file を flake module でどう書くか。
- 道具の flake 側の名前。
- `exit` に渡す `pkgs` を、どの system のものにするか。構成ごとに判定すると、同じ entry でも system によって答えが変わりうる。

## 6. 移行の段と確かめ方

段（案）:

1. 読み込みの関数と exception の仕組みを作り、道具と組み立てを flake module にして、`nix/apps/` と `nix/flake/` をなくす。exception を先に作るのは、次の段で引数を絞ると、規則に収まらないものが見つかるから。構成の module の並びは変えないので、構成の drvPath は変わらないはず。
2. 先に、移行前の file のまま、最終の順で `layers` の option に入れ、そこから構成を組み立てる。list の並びが変わるのは、この 1 回だけにする。続けて、Feature・Program・base の単位を 1 つずつ `nix/layers/` に移す。1 つの単位の実装・テスト・上流の module・input は、まとめて移す。共有の値と関数は、使う単位と一緒に library へ移す。引数は、その単位の代わりの渡し方（input は file の引数、Host の値は読み取り専用 option）を入れるのと同時に絞る。先に絞ると、specialArgs に頼る module が引数を失う。規則に収まらないものは、見つかった単位と一緒に exception へ移す。
3. Host・deployment・`identities` を移し、deployment の書き込みを `dotfiles` に制限する。制限する前に、上流の option を書いている 2 件（qemu の `services.qemuGuest.enable` と、native の `v4l2loopback` の修正）を移すか消す。最後に、specialArgs と `nix/tests/` をなくす。

移すときに直すもの:

- `reaper/reaclassical.nix`: 移行前は import から外してある。そのまま移すと読み込まれ、`smooth6.nix` と theme が衝突する。移す前に消すか、theme を選ぶ option にする。
- `shared/runtime.nix`: 複数の module が同じ path を import し、1 回の読み込みにまとまっている。値にすると二重の宣言で止まるので、宣言は組み立てが 1 回だけ入れる。
- `glide`: 設定の directory を repository の path で持つ（`glide/default.nix` と `.gitignore`）。移すと path が変わり、drvPath も変わる。
- `nix/tests/meta/deployment-model.nix`: 本物の target を前提にしている。偽の入力に直す（4.6）。
- base の option 名: `dotfiles.base.<名前>` に変わるので、それを書く Host file と、読み書きする Feature・Program も同時に直す。
- `codex` と `claude-code`: `config.programs.mcp.servers.serena` を読んでいる。`aiTools` の Feature が渡す形に直す。
- `nixos-bootstrap.nix`: 構成側の module なので、組み立てに残すと、規則の掛からない 2 つ目の穴になる。base に移す。systemd-boot と EFI 変数の値が `boot.nix` と重なるので、`boot.nix` の側の 2 行を消す。
- installer の E2E テスト: `storage/` と `impermanence/` を、VM の中で、flake-parts のない flake から素の module として読んでいる。fixture の flake に、読み込みの関数と、使う単位・library を入れる。
- `nix/apps/drv-paths/configurations.nix`: flake の外から評価されるので、flake module にできない。中身を、app が作る式に埋め込み、file をなくす。`getFlake` の lint は、この式を例外にせず、文字列の中は調べない形にする。
- 単位の外を path で読んでいる所: `codex` の `agents/skills` と、`update` のテストの nushell の `config.nu`。値として受け取る形に直す。
- `.gitignore`: `tools/` が `nix/tools/` に当たる。直さないと、手元の `path:.` では見えて、CI の `.#` では見えない。

確かめ方:

- どの段も構造だけの変更として、全構成の drvPath を前後で比べ、違いをすべて説明する。手順は AGENTS.md のとおり（`drv-paths` と `nix-diff`）。list の並びが変わったときは、並びだけの違いであることを `nix-diff` で確かめる。
- 読み込みの関数と層の規則は、4.6 の偽の file で確かめる。

## 7. やらないこと

- 振る舞いを変えること。この移行は構造だけを変える。振る舞いを変える必要が見つかったら、別の変更にする。
- 選ばれていない Provider や greeter を消すこと。`providers.nix` などのコメントのとおり、残しているのは意図どおり。
- この文書に進み具合を書くこと。進捗は jj の履歴に残す。

## 8. 試作（実装に入る前に消す）

6 章の移行を始める前に、いくつかの単位を実際に移してみて、5 章の残りを決め、4 章の形で書けることを確かめる。結果を 4〜6 章に反映し、5 章に何も残らなくなったら、この章を消す。それまでは移行を始めない。

### 進め方

- 試作は別の change で行い、`main` に入れない。試作のコードは捨てる。残すのは、決めたことと、その理由だけ。
- 5 章の項目は、書いてみた形と、ほかに考えられる形を利用者に示し、利用者が決める。試作で動いたことだけを、その形を選ぶ理由にしない。
- 4 章のとおりに書けないところがあれば、コードで回避せず、止めて利用者に報告する。直すのは文書か、試作の書き方のどちらか。

### 移してみる単位

読み込みの関数を先に作り、4.6 の偽の file で破り方を確かめてから、次の順に移す。

| 単位 | 確かめること |
| --- | --- |
| mpv | 型だけの `options` で、上流の option の型を借りられるか。1 つの file だけが使う値（`mime-types.nix`）を、file の中に書けるか |
| glide | 上流の module を、input の名前と属性で指定する形。設定の directory を repository の path で持つ単位の移し方。firefox と共有する値の library |
| niri | 1 つの単位に Home と NixOS の class がある形。1 つの class を複数の file に分けるときの名前（`portals.nix`） |
| osk と wvkbd | Home と NixOS の両方から使う library（`signals.nix`）。宣言を `common.nix` に書く Feature。input を file の引数で受け取る形（`virtualKeyboardAdapter`） |
| reaper | 上流の module が注入する引数の受け取り方。input の中の file から読む形と比べる。単位の中で共有する値（`helper/`）を `values.nix` に書けるか |
| storage・impermanence・`nixos-bootstrap.nix` | base の単位を `dotfiles.base.<名前>` に移せるか。installer の E2E テストの fixture に、読み込みの関数を入れる形 |
| mcp・claude-code・codex と `aiTools` | MCP server の設定を、`aiTools` から `claude-code` と `codex` に渡せるか。上流の名前の持ち主を宣言し、別の Program の値の読み取りを止められるか |
| desktopIntegration | 他の Feature と Program を読み、要求を書く Feature。選択の option を、他の Feature から書けないこと。base の表への書き込み |
| exception の entry（mcp の serena） | 本体から離して書けるか。`layers` への書き込みが規則で止まらないこと。期限を過ぎると、構成だけが止まり devShell は動くこと。`exit` に渡す `pkgs` をどの system のものにするか |

試作する単位だけでは決まらないものは、別に決める。Host と deployment の書き方は、`x86_64-linux-a` を 1 台分書いてみる。道具の flake 側の名前と、仕組みと library のテストの置き場所は、読み込みの関数を作るときに決める。

### 確かめ方

- `x86_64-linux-a` の Home と NixOS（theme は light、session は gui）で評価する。osk を有効にしている Host は、これだけ。glide と serena は、Darwin の Home でも評価する。
- 移す前後で drvPath を比べ、違いをすべて説明する。glide の path と list の並びのほかに違いがあれば、振る舞いが変わっている。
