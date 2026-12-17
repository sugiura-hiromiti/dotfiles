# flake module を単位にした構造

dotfiles の構造を、flake module を単位にした形へ移すための設計書。目指す形と、その理由だけを書く。進み具合は jj の履歴に残し、ここには書かない。移行が終わったら、規則を読み込みの関数の冒頭のコメントに移し、この文書は消す。

## この文書の言葉

- **flake 側**: flake-parts が flake 全体で 1 回評価する側。flake module の外側の関数はここで動く。
- **構成側**: Home Manager・NixOS・nix-darwin が、構成ごとに評価する側。
- **単位**: 1 つの directory にまとめるもの。Feature・Program・base の話題・道具の、それぞれ 1 つ。
- **道具**: 構成ではなく、flake の出力を作る単位（installer・ci・update・drv-paths・formatting など）。
- **組み立て**: 層の module と Host から構成を作る部分（移行前の `nix/configurations/`）。
- **本体**: exception 以外のすべて。

## 1. 実現したいこと

- 1 つの単位のコードが、target をまたいで 1 つの directory にまとまる。
- すべての `.nix` が flake module という 1 種類の file になり、「この file は何か」を問わずに読める。
- 層の規則（値ごとに所有者は 1 つ、依存は一方向）が、穴なく評価で強制される。AGENTS.md が規則の保証を主張しなくて済む。
- 一時的な措置と試みが、本体と分かれた 1 か所（exception）に集まり、置き場所だけで「規則ではない」と分かる。
- 文脈を知らない第三者が、directory の path と option の path だけを手がかりに、何がどこにあるかを読み取れる。

## 2. 動機

移行前の構造で起きていること。例は移行前の時点のもの。

### 単位が target と種類で割れている

- Feature の宣言は `nix/modules/shared/features/` に、実装は `nix/modules/home/features/`・`nix/modules/nixos/features/` にあり、別の tree に分かれている。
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
- Program による、他の Program の名前空間への option の宣言

また、包むかどうかが import の順で決まる。包んだ module は元の file と同じ key を持つので、同じ file を素の path で先に読む module があると、包まない方が残る（NixOS の構成では、`nixos-bootstrap.nix` が浅く import する `shared/base/paths.nix` がこれに当たるとみられる）。`base/impermanence/` と `base/storage/` は包まれず、上流の値の書き手の検査からも外れている。

### 上流の module と input が、使う所から離れている

組み立ての module の一覧（`modulesFor`）に、catppuccin・glide・reaper-flake などの上流の module が並んでいる。特定の Program や Feature だけが使う値（`reaperFlake`・`mcpServerPackages`・`virtualKeyboardAdapter` など）も、specialArgs で全 module に配っている。

### 値の共有が path の import になっている

NixOS の osk が Home の `wvkbd/signals.nix` を、firefox と glide が `firefox-common.nix` を、installer と impermanence が `storage/layout.nix` を、path で import している。どの依存を許すかを、構造で決められない。

### 一時的な措置が、コメントでしか分からない

mcp の Program は、上流のビルドエラーのため Darwin で serena を止めている。それを示すのは TODO のコメントだけ。1 台の Mac の Host file にある `CLAUDE_CODE_CERT_STORE` も同じ。コメントを書き忘れると、規則と一時的な措置の区別がつかない。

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

- すべての `.nix` を flake-parts の flake module にし、directory から自動で読み込む。file の種類が 1 つになり、flake の出力（`packages`・`apps`・`checks`）と構成側の module を、同じ単位から出せる。
- 1 つの単位を複数の file に分けても、配線は要らない。同じ option に複数の file が書けば、`deferredModule` が 1 つの module にまとめる。
- 読み込みから外す印（`_` など）は使わない。値だけの `.nix` は library にし（4.4）、テストの fixture は値にする（4.6）。Host の情報（移行前の `meta.nix`）も、それを option として書く flake module にする。
- 読み込みの関数そのもの（file を走査して包むコード）は flake module にできないので、読み込む tree の外に置く。

### 4.2 置き場所と名前

- 1 つの単位を 1 つの directory にする。
- Feature と、それが要求する Program は、同じ directory にまとめない。まとめると、複数の Feature が要求する Program（emacs・yazi・gh など）の置き場所がなくなり、directory で層を決める仕組みも崩れる。
- 層の directory は `nix/layers/<層>/<名前>/` とし、その中の file は `layers.<層>.<名前>.<class>` を書く。層は `features`・`programs`・`base`、class は `home`・`nixos`・`darwin`。path から option が、option から path が分かる。`layers` は層の仕組み（`layer-module.nix`）の語で、構成側の名前（`dotfiles`・`programs`・`home`）とも flake-parts の名前（`modules`）とも重ならない。そのため、内側の module で `config` を受け取り忘れても、評価がすぐに止まる。
- 1 つの file は 1 つの class だけを書き、class は file 名で示す（`home.nix` など）。1 つの file に Home と NixOS が混ざると、「この行はどの評価に入るか」を毎回読み解くことになる。
- Feature の directory 名を、option 名とそろえる。読み込みの関数が path から Feature の名前を知れるので、Feature が他の Feature の選択を書くことを止められる。
- 種類別の入れ物（`nix/apps/`・`nix/flake/`・`nix/modules/shared/`・移行前の `nix/lib/` の大半）はなくす。

### 4.3 読み込みの関数

読み込みの関数は、path から file の種類（層の file・library・道具・組み立て・exception）と名前を決め、その file に渡すものを決める。

- 許したものだけを渡す。移行前の穴は、一部を置き換えて残りを通していたことから生じていた。
- 層の file には、`lib`・名前で挙げた input・制限した `config` だけを渡す。`config` で見えるのは、自分の entry と library だけ。`self`・`options`・`withSystem`・`getSystem` は渡さない。
- 層の file が返す `perSystem` の関数も包み、`pkgs`・`system`・`lib` だけを渡す。`perSystem` の関数は system ごとに 1 つの評価にまとまるので、包まないと `inputs'`・`self'` や、他の file の `checks` が見える。
- library の file には、`lib` と名前で挙げた input だけを渡す。構成は渡さない。
- 道具・組み立て・exception には、すべてを渡す。flake 全体を扱うのが、これらの仕事だから。
- input は 1 つずつ、名前で渡す。file が使う input が関数の引数として見え、`builtins.functionArgs` でデータとしても読める。`inputs.self` は渡さない。`{ inputs, ... }` のように inputs を丸ごと求める file と、`lib`・`config` などと名前がぶつかる input は止める。
- 名前で挙げた引数だけを渡す（`builtins.intersectAttrs (builtins.functionArgs f)`）。`args@{ ... }` と書いても、挙げていないものは見えない。`config._module.specialArgs` をたどる経路は、制限した `config` で塞ぐ。
- file が書けるのは、自分の path と同じ option だけ。
- 構成側の module にも、層ごとに許した引数だけを渡す。specialArgs はなくす。Program や Feature が使う input は file の引数で受け取り、Host の値（`accounts`・`hostName` など）は、組み立てが構成側の読み取り専用 option に書く。
- path の import（`../` など）と `builtins.getFlake` は lint で探す。

### 4.4 library

- 構成を受け取らずに書ける共有の値と関数は library に置き、構成によって変わる値は構成側の option に置く。置き場所が判断ではなく規則で決まる。library は構成を受け取らないので、構成に依存する値はそもそも書けない。
- library は本体に依存しない。依存は本体から library への一方向にして、所有者の知識がなし崩しに library へ移るのを防ぐ。
- 移行前の `wvkbd/signals.nix`・`termfilechooser/wrapper.nix`・`firefox-common.nix`・`storage/layout.nix` は library になる。
- 構成側で他の単位に見せる値（`active`・`*Providers` の表など）は、これまでどおり option で持つ。`readOnly` は定義を 1 つに限るだけで、誰が読めるかは決めない。誰が読めるかは、読み込みの関数が見せ方で決める。
- テスト用の値は、本体の library に入れない。

### 4.5 exception

- exception は、規則として置くものではないもの（一時的な措置、試み、規則に収まらないもの）を引き受けるバッファ。本体に例外を作らずに済み、コメントを書き忘れても、置き場所が「規則ではない」と伝える。規則を破らない一時的な措置も、本体に TODO のコメントで残さず、exception に置く。
- 1 つの entry は、特権を持つ flake module 1 つ。`nix/exception/<名前>/` が `exception.<名前>` を書く。すべての引数を受け取り、flake 側（overlay・check・CI など）にも構成側にも書ける。
- 必須の項目は `reason`・`exit`・`reviewBy`。どの規則から外れるかは、書けるときに書く任意の項目。
- `exit` は bool を返す関数。受け取るのは、時計（`now`、中身は `self.lastModified`）・inputs・`lib`・`pkgs` だけで、本体の値は受け取らない。
- `reviewBy` は見直しの期限。`exit` が意味のない関数（`_: false`）でも、見直しの時期が来るようにする。`exit` が true を返すか、`now` が `reviewBy` を越えたら、その entry は出る時期にある。
- 出る時期にある entry があれば、構成の評価を止める。
  - 止めるのは構成の評価だけにし、判定は組み立てが各構成を作るところに置く。flake 全体にかかる場所に置くと、devShell と formatter まで止まり、entry を直す道具が使えなくなる。
  - `update` app が input を更新した直後に `exit` が true になると、構成の評価が止まり、`flake.lock` は書き戻されない。entry を外してから、もう一度 `update` を実行する。
  - エラーには、entry の名前、`reason`、止まった理由（`exit` か `reviewBy` か）、次にすること（外すか、見直して `reviewBy` を延ばすか）を出す。entry と関係のない machine でも止まるので、エラーだけで対処が分かるようにする。
- target や Host の欄は持たない。効く範囲は、entry 自身のコードが決める。欄を持たせるとバッファがアーキテクチャの軸を背負い、例外の種類が増えるたびに欄が増えて、2 つ目のアーキテクチャになる。時間だけは前提にする。時間を稼ぐことが、バッファの役割だから。
- 機械的に守るのは境界だけ。本体は exception を読まない。exception を外しても評価が通る。必須の項目がある。
- 追加は利用者の承認を条件にする。正当化のコストは文章の長さではなく、偽りにくいもの（承認、`exit`、上流のバグならそれを再現する check）で払う。entry を延命させる変更（`reviewBy` の延長、`exit` の条件の緩和、別の名前での作り直し）は、追加と同じく、利用者が判断する。
- 穴は exception の 1 か所に限る。deployment も Host と同じく `dotfiles` だけを書く。移行前の deployment は制限がなく、Host file の書き込みを制限したとき、規則に収まらない設定の逃げ場になった。上流の option が要る設定は base か Program の option にして deployment が選び、一時的な措置は exception に置く。

### 4.6 テスト

- テストは単位の directory に置き、その単位の flake module が `checks` に足す。移行前は、置き場所が `nix/apps/*/tests/` と `nix/tests/` の 2 通りあった。
- fixture は値にする。1 つのテストだけが使う値はそのテストの中に、複数のテストが使う値はテストの側に置く。テストされる側は、directory を読むのではなく値を受け取る形にする（Host の一覧は option から作り、path を探す lint は文字列を受け取る）。
- 仕組み（読み込みの関数・層の規則・組み立て）のテストは、偽の入力だけを使う。テストへの見せ方から本物の `layers` と Host を外して、これを守る。
- 読み込みの関数の走査そのものには、別のテストを持たない。実際の構成を評価するたびに必ず通る。
- 読み込みの関数と層の規則は、偽の file で破り方を 1 つずつ試し、どれも評価で止まることを確かめる。例: `args@{ ... }: args.self`、`{ config, ... }: config._module.specialArgs.self`、`perSystem = { self', ... }: …`、`{ inputs, ... }:`、`lib` という名前の input。

### 4.7 AGENTS.md と規則の置き場所

- 規則の保証は構造に任せる。穴を塞いだら、AGENTS.md から「evaluation enforces them」という主張を外す。
- AGENTS.md に残すのは、構造で決められない判断の手順だけ。たとえば、一時的な措置は exception に置くこと、exception の追加は利用者に確認すること。期限の来た exception で評価が止まったら、延命させずに作業を止め、理由と上流の現状を利用者に報告すること。
- 規則そのものは、読み込みの関数の冒頭のコメントに書く（移行前の `layer-module.nix`・`host-file.nix` と同じ）。

## 5. 決めていないこと

決めるまでは、実装で勝手に決めない。

- library の置き場所と名前（`nix/layers/` の中か外か）。
- 全 class に届ける部分（移行前の `shared/features/*.nix` にある Feature の宣言など）の書き方。案: Host の file と同じく `common.nix` にする。
- 1 つの class を複数の file に分けるときの名前。
- Feature の名前を、kebab-case（移行前の file 名）と camelCase（移行前の option 名）のどちらにそろえるか。
- 構成側で層ごとに渡す引数の一覧。たとえば、上流の option の型を読むために、Program に `options` をどこまで見せるか。
- 外部の flake module（treefmt-nix など）を読むのを、組み立てと道具だけに限るか。
- Host と deployment の新しい形。それぞれの file を flake module でどう書くか。
- 道具の flake 側の名前。
- 移行を 6 の 1 段目から始めるか、試作（niri、desktopIntegration、osk と wvkbd）から始めるか。

## 6. 移行の段と確かめ方

段（案）:

1. 道具と組み立てを flake module にし、`nix/apps/` と `nix/flake/` をなくす。構成の module の並びは変えないので、構成の drvPath は変わらないはず。
2. Feature・Program・base を `nix/layers/` に移し、`layers` の option から構成を組み立てる。層の規則を directory ではなく option の鍵で効かせ、許したものだけを渡す形にする。値だけの `.nix` は library にする。import の順が変わるので、list の並びが変わる。
3. テスト・上流の module・input を各単位に移し、specialArgs と `nix/tests/` をなくす。exception を作り、一時的な措置を移す。

確かめ方:

- どの段も構造だけの変更として、全構成の drvPath を前後で比べ、違いをすべて説明する。手順は AGENTS.md のとおり（`drv-paths` と `nix-diff`）。list の並びが変わったときは、並びだけの違いであることを `nix-diff` で確かめる。
- 読み込みの関数と層の規則は、4.6 の偽の file で確かめる。

## 7. やらないこと

- 振る舞いを変えること。この移行は構造だけを変える。振る舞いを変える必要が見つかったら、別の変更にする。
- 選ばれていない Provider や greeter を消すこと。`providers.nix` などのコメントのとおり、残しているのは意図どおり。
- この文書に進み具合を書くこと。進捗は jj の履歴に残す。
