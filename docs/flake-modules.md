# flake module を単位にした構造

dotfiles の構造を、flake module を単位にした形へ移すための設計書。動機と目的、そこから導いた役割と規則だけを書く。規則から決められる細部は書かず、実装で決める。進み具合は jj の履歴に残し、ここには書かない。移行が終わったら、役割と規則を仕組みの冒頭のコメントに移し、この文書は消す。

調査・試作・レビューで分かったことは、規則を直すために使う。

- 規則のとおりに書けたなら、規則は確かめられた。何も足さない。
- 規則に収まらないものが見つかったら、特別扱いを足さずに、規則の言い方を直す。言い直しても収まらないものは、exception に置く。
- 規則どうし、または規則と目的が食い違ったら、利用者に示して決める。
- 規則と関係のない事実は、ここに書かずに、その場で直す。

目的に結びつかない規則は足さない。既存のコードとテストは、振る舞いの根拠であって、構造の根拠ではない。規則と食い違えば、コードとテストのほうを直す。

## 1. 動機

移行前の構造で起きていること。例は移行前の時点のもの。

- **単位が target と種類で割れている。** Feature の宣言と実装は、`nix/modules/` の `shared`・`home`・`nixos`・`darwin` に分かれている。niri や krita は、target ごとに別の場所にある。installer に関わる 31 file は、8 か所に散らばっている。`nix/apps/`・`nix/flake/`・`nix/lib/` のような種類別の入れ物には、別々の単位が同居している。
- **層の規則に穴がある。** `nix/lib/layer-module.nix` は、引数の一部を置き換え、残りをそのまま通している。そのため、`options` の `.value` や specialArgs を通した読み取りと、ほかの単位の option への書き込みの一部が、評価を通る。包むかどうかは import の順で決まり、包まれていない base もある。
- **上流の module と input が、使う所から離れている。** 1 つの Program だけが使う上流の module が、組み立ての一覧に並んでいる。1 つの単位だけが使う値も、specialArgs で全 module に配っている。
- **値の共有が path の import になっている。** NixOS の osk は Home の `wvkbd/signals.nix` を、installer は `storage/layout.nix` を、path で読んでいる。どの依存を許すかを、構造で決められない。
- **一時的な措置が、コメントでしか分からない。** mcp の Program は、上流のビルドエラーのため Darwin で serena を止めているが、それを示すのは TODO のコメントだけ。書き忘れると、規則と区別がつかない。

## 2. 目的

1. 1 つの単位のコードが、target をまたいで 1 つの directory にまとまる。
2. 仕組みが読み込む `.nix` が、すべて flake module という 1 つの形の file になり、「この file は何か」を問わずに読める。
3. 層の規則（値ごとに所有者は 1 つ、層の間の依存は一方向）が、評価で強制される。破っている自覚なしに書ける経路を残さない。
4. 一時的な措置と試みが、本体と分かれた 1 か所（exception）に集まり、置き場所だけで「規則ではない」と分かる。本体は、exception 以外のすべてを指す。
5. 文脈を知らない第三者が、directory の path と option の path だけを手がかりに、何がどこにあるかを読み取れる。

## 3. 役割

何をどこに置くかは、役割で決める。1 つの単位を 1 つの directory にする。単位は、次の 5 つの**層**のどれかに入る。上から下へ並べてある。

| 層                    | 役割                                                                                                                             |
| --------------------- | -------------------------------------------------------------------------------------------------------------------------------- |
| 道具（`tools`）       | Host や構成を材料にして、flake の出力を作る（installer・ci・update・formatting など）                                            |
| Host（`hosts`）       | 何を使うかを選び、その機器に固有の事実を渡す。deployment（同じ Host を動かす、実機や仮想機械の違い）も含む                       |
| Feature（`features`） | 目的と振る舞いを公開し、実現の手段を隠す。どの Program を使い、どう組み合わせるかを決める                                        |
| Program（`programs`） | 1 つの app を受け持つ。その app を入れ、上流の option で設定する                                                                 |
| base（`base`）        | どの app にも属さない土台（boot・networking・theme など）と、上の層が読み、下の層が満たす約束（Provider の欄の形など）を受け持つ |

- **library**（`nix/library/`）は、単位ではなく、どの層にも入らない。どの単位の知識でもない、構成によって変わらない関数と値を持つ。`nix/library/settings.nix`・`nix/library/tables.nix` のような、単位の書き方を助ける関数がこれに当たる。
- **構成**は、仕組みが Host から組み立てる、Home Manager・NixOS・nix-darwin の設定。道具やテストが自分で作る評価（installer の ISO など）は含まない。**上流の option** は、この 3 つと外部の module が宣言する option。
- **仕組み**は、file を読み込み、規則を掛け、構成と出力を組み立てるコードで、単位の外（`nix/loader/`）に置く。構成を見分ける値（どの Host・deployment・target・account・runtime の構成か）は、仕組みが base の entry に、読み取り専用で書く。

## 4. 規則

### 4.1 値ごとに所有者は 1 つで、path が所有者を決める（目的 1・2・5）

- `.nix` は directory から自動で読み込む。読み込みから外す印は作らない。
- file が書けるのは、自分の path が指す option だけ。`nix/layers/programs/mpv/home.nix` は `layers.programs.mpv.home` を、`nix/library/settings.nix` は `library.settings` を書く。1 つの option を複数の file に分けるときは、option の名前の directory に置く（`home/browser.nix` も `home` に書く）。
- 構成の中では、Feature・Program・base の単位が `dotfiles.<層>.<名前>` という entry を所有し、その中だけに option を宣言する。上流の option を書けるのは Program と base だけで、package を入れるのも、この 2 つだけ。merge されない上流の値（真偽値・文字列など）を書けるのは、1 つの file だけ。
- 値と関数は、何についての知識かで持ち主を決め、その単位に置く。ほかの単位と共有しても、持ち主は変わらない。構成ごとに変わる値は entry の option に、変わらない値と関数は flake 側の `layers.<層>.<名前>.values` に書く。library に置くのは、どの単位の知識でもないものだけ。
- 出力（`checks`・`apps`・構成など）と、単位をまたぐ集計は、それぞれが自分の option に書いたものを、仕組みが集める。
- 単位の名前は directory の名前で、entry でも同じ綴りで書く。file の中で、名前を別の値として書かない。

### 4.2 影響は上の層から下の層へ、所有者の entry を通す（目的 3）

- **設定する**のは、下の層だけ。相手の entry にある option に書く。同じ層には設定できないので、同じ層の知識は、使う側が読む。
- **読む**のと**要求する**のは、同じ層と下の層だけ。読む向きは、構成の中の値にも、flake 側の値にも、同じように掛かる。flake 側でほかの単位から読めるのは、`values` と、自分で組み立てる評価（道具の出力やテスト）に入れる class の module。構成を組み立てるのは、仕組みだけ。要求は、相手の `enable` を書かずに、自分の entry に相手の名前と理由を書く。誰が何のために有効にしたかが残る。
- Host と Feature は、上流の option に触れず、下の層の entry を通す。直接触れると、持ち主を通らない近道ができる。
- library は、層の下に置く。どの層からも使えるが、library はどの単位にも依存しない。

### 4.3 禁じたものを外すのではなく、許したものだけを渡す（目的 3）

- 引数・構成の値・directory の、どれも同じ。file が受け取るのは、名前で挙げた引数、4.2 で許された範囲の値、自分の単位の directory だけ。ほかの単位の file を path で読むと、評価が止まる。
- input は 1 つずつ名前で受け取り、specialArgs や overlay では配らない。どの file が何を使うかが、引数で分かる。
- 上流の module が注入する引数（`reaperActions` など）は、その input を受け取った単位の中でだけ、名前で挙げて受け取れる。
- `options` は型だけを見せる。値を見せると、読む向きの規則を迂回できる。
- 1 つの単位の誤り（規則の違反や構文エラー）は、その単位を使う評価だけを止める。devShell と formatter まで止まると、直す道具が使えなくなる。
- 違反が止まることと、誤りが広がらないことは、偽の file で確かめる。典型は、`self` や `../` でほかの単位を読む file、構文エラーのある file（`imports` に並べると、全部が止まる）、誤りのある Host（`systems` を Host から作ると、devShell まで止まる）など。

### 4.4 収まらないものは、すべて exception に置く（目的 4）

- exception は、規則として置くものではないもの（一時的な措置、試み、規則に収まらないもの）を引き受けるバッファ。特権を持つ flake module で、書く option は本体と同じく path で決まり（本体の option に書く file は、`nix/exception/<名前>/` の下に本体と同じ path で置く）、中身には 4.1〜4.3 が掛からない（本体と同じ値に書いても、書き手に数えない）。こうすると、exception の誤りも、それを使う評価だけを止める。穴は、この 1 か所に限る。規則を破らない一時的な措置も、本体に TODO のコメントで残さず、ここに置く。
- 本体は exception を読まない（4.3 で渡さない）。
- `nix/exception/<名前>/` に 1 つの entry を置き、`reason`（理由）と `reviewBy`（見直しの期限）を必ず書く。
- `reviewBy` を過ぎた exception は、誤りと同じように、それを使う評価だけを止める。止まった理由と次にすることを、エラーに出す。期限は 8 桁の日付で書き、flake の更新時刻（`self.lastModifiedDate`）と比べる。pure な評価には現在時刻がないので、flake の読み方で時刻がずれることは許す。
- target や Host の欄は持たない。欄を持たせると、バッファがアーキテクチャの軸を背負い、2 つ目のアーキテクチャになる。時間だけは前提にする。時間を稼ぐことが、バッファの役割だから。
- 追加と延命（期限の延長、作り直し）は、利用者が判断する。

### 4.5 規則からは決まらず、決めたこと

- Feature と、それが要求する Program は、同じ directory にまとめない。複数の Feature が要求する Program（emacs・yazi・gh など）の置き場所がなくなる。
- 層の file は `<class>.nix` に分ける。class は `home`・`nixos`・`darwin` と、全 class に届ける `common`。混ざると、「この行はどの評価に入るか」を毎回読み解くことになる。
- Feature と Program の切り替え（`enable`・`requestedBy`・`active`）と、その 2 つの検査（要求されているのに無効にしたこと、Home の構成で対象外の platform で有効にしたこと）は、仕組みが、構成に module を渡す単位ごとに宣言する。単位が書くのは `interface.nix`（`layers.<層>.<名前>.interface`）だけで、graphical session が要るか（`gui`）と、Home の構成で有効にできる platform（`platforms`）を書く。どちらも既定のままなら、file を置かない。単位ごとに宣言すると、同じ宣言が単位の数だけ並ぶ。名前を引数に取る library の関数にすると、名前を別の値として書くことになる（4.1）。
- flake 側で層の単位をまとめる option は、`layers` と呼ぶ。構成の中の名前（`dotfiles`・`programs`・`home`）とも、flake-parts の名前（`modules`）とも重ならないので、`config` を受け取り忘れても、評価がすぐに止まる。
- 同じ層の要求が循環することは、禁じず、見つける仕組みも作らない。評価が止まるか、要求のとおりになるかのどちらかで、黙って間違うことはない。
- テストは、試すもの（単位か仕組み）と同じ directory に置く。どの種類のテストを書くかは、AGENTS.md のとおり。
- library のテストは `nix/library/tests/` に置き、file は `library.tests.<名前>` に、通れば `true` になる値を書く。仕組みがそれを check にする。ほかの library の file と同じ規則で読めるので、例外が要らない。代わりに、`tests` は entry の名前に使えず、`nix/library/tests/` の `.nix` はすべてテストとして読まれる（fixture は `.nix` にしない）。
- 単位のテストは、その単位の `tests/` に置き、file は `layers.<層>.<名前>.tests.<テスト名>` に、`pkgs` を受け取ってテストの derivation を返す関数を書く。仕組みがそれを check `<層>-<名前>-<テスト名>` にし、check の名前が `-vm` で終わるもの（テスト名が `vm` か、`-vm` で終わるもの）は VM のテストとして分ける。試す class の module は、ほかの file と同じく `config.layers` から読む。単位の option の 1 つとして同じ規則で読めるので、例外が要らない。代わりに、単位の `tests/` の `.nix` はすべてテストとして読まれる（fixture は `.nix` にしない）。
- AGENTS.md に書くのは、構造で決められない判断の手順だけ。一時的な措置は exception に置くこと、期限の来た exception で止まったら、延命せずに利用者に報告すること、など。

## 5. 移行の段

1. 仕組み・library・exception を作る。
2. base・Program・Feature の順に、1 単位ずつ、それぞれの層に移す。読む相手を先に移しておけば、移した単位を後で直さずに済む。単位の実装・テストと、上流の module の import・input の受け取りは、まとめて移す。
3. Host と道具をそれぞれの層に移し、specialArgs をなくす。`nix/` の直下に残るのは、`loader`・`library`・`layers`・`exception` だけになる。

段 3 までは、古い組み立てが、新しい単位・library・exception を読み込む。

どの段も構造だけの変更なので、全構成の drvPath を前後で比べ、違いをすべて説明する。手順は AGENTS.md のとおり。file や option の path を文字列で持つ所（glide・installer など）は、直し忘れても評価が通り、drvPath も変わらない。単位を移すたびに、古い path を検索する。installer は VM のテストも動かす。

## 6. やらないこと

- 振る舞いを変えること。必要が見つかったら、別の変更にする。コードを消す前に、それがある理由をコメントと履歴で確かめる。
- 選ばれていない Provider や greeter を消すこと。`nix/layers/base/providers/home.nix` などのコメントのとおり、残しているのは意図どおり。
