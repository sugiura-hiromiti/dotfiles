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
3. 層の規則（値ごとに所有者は 1 つ、依存は一方向）が、評価で強制される。破っている自覚なしに書ける経路を残さない。
4. 一時的な措置と試みが、本体と分かれた 1 か所（exception）に集まり、置き場所だけで「規則ではない」と分かる。本体は、exception 以外のすべてを指す。
5. 文脈を知らない第三者が、directory の path と option の path だけを手がかりに、何がどこにあるかを読み取れる。

## 3. 役割

何をどこに置くかは、役割で決める。1 つの単位を 1 つの directory にする。単位は、次の 5 つの**層**のどれかに入る。上から下へ並べてある。

| 層                    | 役割                                                                                                       |
| --------------------- | ---------------------------------------------------------------------------------------------------------- |
| 道具（`tools`）       | Host や構成を材料にして、flake の出力を作る（installer・ci・update・formatting など）                      |
| Host（`hosts`）       | 何を使うかを選び、その機器に固有の事実を渡す。deployment（同じ Host を動かす、実機や仮想機械の違い）も含む |
| Feature（`features`） | 目的と振る舞いを公開し、実現の手段を隠す。どの Program を使い、どう組み合わせるかを決める                  |
| Program（`programs`） | 1 つの app を受け持つ。その app を入れ、上流の option で設定する                                           |
| base（`base`）        | どの app にも属さない土台（boot・networking・theme など）を受け持つ                                        |

- **library**（`nix/library/`）は、単位ではなく、どの層にも入らない。どの単位の知識でもない、構成によって変わらない関数と値を持つ。今の `nix/lib/settings.nix`・`nix/lib/tables.nix` のような、単位の書き方を助ける関数がこれに当たる。
- **構成**は、仕組みが Host から組み立てる、Home Manager・NixOS・nix-darwin の設定。道具やテストが自分で作る評価（installer の ISO など）は含まない。**上流の option** は、この 3 つと外部の module が宣言する option。
- **仕組み**は、file を読み込み、規則を掛け、構成と出力を組み立てるコード。file を走査するコードは flake module にできないので、仕組みだけは単位の外（`nix/loader/`）に置く。構成を見分ける値（どの Host・target・account・runtime の構成か）は、仕組みが base の entry に、読み取り専用で書く。

## 4. 規則

### 4.1 値ごとに所有者は 1 つで、path が所有者を決める（目的 1・2・5）

- `.nix` は directory から自動で読み込む。読み込みから外す印は作らない。
- file が書けるのは、自分の path が指す option だけ。`nix/layers/programs/mpv/home.nix` は `layers.programs.mpv.home` を、`nix/library/settings.nix` は `library.settings` を書く。1 つの option を複数の file に分けるときは、option の名前の directory に置く（`home/browser.nix` も `home` に書く）。
- 構成の中では、Feature・Program・base の単位が `dotfiles.<層>.<名前>` という entry を所有し、その中だけに option を宣言する。上流の option を書けるのは Program と base だけで、package を入れるのも、この 2 つだけ。merge されない上流の値（真偽値・文字列など）を書けるのは、1 つの file だけ。
- 値と関数は、何についての知識かで持ち主を決め、その単位に置く。ほかの単位と共有しても、持ち主は変わらない。構成ごとに変わる値は entry の option に、変わらない値と関数は flake 側の `layers.<層>.<名前>.values` に書く。library に置くのは、どの単位の知識でもないものだけ。
- 出力（`checks`・`apps`・構成など）と、単位をまたぐ集計は、それぞれが自分の option に書いたものを、仕組みが集める。
- 単位の名前は path から決まり、directory でも entry でも、同じ kebab-case で書く。file の中で、名前を別の値として書かない。

### 4.2 影響は上の層から下の層へ、所有者の entry を通す（目的 3）

- **設定する**のは、下の層だけ。相手の entry にある option に書く。同じ層には設定できないので、同じ層の知識は、使う側が読む。
- **読む**のと**要求する**のは、同じ層と下の層だけ。読む向きは、構成の中の値にも、flake 側の `values` にも、同じように掛かる。要求は、相手の `enable` を書かずに、自分の entry に相手の名前と理由を書く。誰が何のために有効にしたかが残る。
- Host と Feature は、上流の option に触れず、下の層の entry を通す。直接触れると、持ち主を通らない近道ができる。
- library は、層の下に置く。どの層からも使えるが、library はどの単位にも依存しない。

### 4.3 禁じたものを外すのではなく、許したものだけを渡す（目的 3）

- 引数・構成の値・directory の、どれも同じ。file が受け取るのは、名前で挙げた引数、4.2 で許された範囲の値、自分の単位の directory だけ。ほかの単位の file を path で読むと、評価が止まる。
- input は 1 つずつ名前で受け取り、specialArgs はなくす。どの file が何を使うかが、引数で分かる。
- `options` は型だけを見せる。値を見せると、読む向きの規則を迂回できる。
- 1 つの単位の誤り（規則の違反や構文エラー）は、その単位を使う評価だけを止める。devShell と formatter まで止まると、直す道具が使えなくなる。
- 違反が止まることは、破り方を書いた偽の file で確かめる。

### 4.4 収まらないものは、すべて exception に置く（目的 4）

- exception は、規則として置くものではないもの（一時的な措置、試み、規則に収まらないもの）を引き受けるバッファ。特権を持つ flake module で、4.1〜4.3 は掛からない。穴は、この 1 か所に限る。規則を破らない一時的な措置も、本体に TODO のコメントで残さず、ここに置く。
- 本体は exception を読まない（4.3 で渡さない）。
- `nix/exception/<名前>/` に 1 つの entry を置き、`reason`（理由）と `reviewBy`（見直しの期限）を必ず書く。
- `reviewBy` を過ぎたら、構成の評価を止め、止まった理由と次にすることをエラーに出す。期限は 8 桁の日付で書き、repository の最後の更新時刻（`self.lastModifiedDate`）と比べる。pure な評価には現在時刻がないので、flake の読み方で時刻がずれることは許す。
- target や Host の欄は持たない。欄を持たせると、バッファがアーキテクチャの軸を背負い、2 つ目のアーキテクチャになる。時間だけは前提にする。時間を稼ぐことが、バッファの役割だから。
- 追加と延命（期限の延長、作り直し）は、利用者が判断する。

### 4.5 規則からは決まらず、決めたこと

- Feature と、それが要求する Program は、同じ directory にまとめない。複数の Feature が要求する Program（emacs・yazi・gh など）の置き場所がなくなる。
- 層の file は `<class>.nix` に分ける。class は `home`・`nixos`・`darwin` と、全 class に届ける `common`。混ざると、「この行はどの評価に入るか」を毎回読み解くことになる。
- flake 側の option は `layers` と呼ぶ。構成の中の名前（`dotfiles`・`programs`・`home`）とも、flake-parts の名前（`modules`）とも重ならないので、`config` を受け取り忘れても、評価がすぐに止まる。
- テストは、試すもの（単位か仕組み）と同じ directory に置く。どの種類のテストを書くかは、AGENTS.md のとおり。
- AGENTS.md に書くのは、構造で決められない判断の手順だけ。一時的な措置は exception に置くこと、期限の来た exception で止まったら、延命せずに利用者に報告すること、など。

## 5. まだ確かめていない規則

次の単位を実際に移してみて、規則のとおりに書けるかを確かめる。書けなければ、コードで回避せずに、利用者に報告する。確かめ終わったら、この章を消して移行を始める。試作は `main` に入れない。

| 規則     | 確かめる単位                                 | 確かめること                                                                                                       |
| -------- | -------------------------------------------- | ------------------------------------------------------------------------------------------------------------------ |
| 4.1      | storage・impermanence・`nixos-bootstrap.nix` | Host の事実（accounts・hostName など）を、base の entry への設定として渡せるか                                     |
| 4.2      | desktop-integration                          | 要求を自分の entry に書く形。Provider の情報を Program の entry から読み、session の項目を niri の option に書く形 |
| 4.3      | glide                                        | 設定の directory を repository の path で持つ単位を、自分の directory だけで書けるか                               |
| 4.3      | reaper                                       | 上流の module が注入する引数（`reaperActions` など）を、どう受け取るか                                             |
| 4.4      | mcp の serena                                | 期限を過ぎると、構成だけが止まるか                                                                                 |
| 3        | mcp・jujutsu                                 | 構成を見分ける値（target・account）を、specialArgs なしに base の entry から読めるか                               |
| 4.2・4.3 | 全構成                                       | 規則を掛けたときの評価の時間と memory（`NIX_SHOW_STATS` を前後で比べる）                                           |

## 6. 移行の段

1. 仕組み・library・exception を作る。
2. Feature・Program・base を、1 単位ずつ、それぞれの層に移す。単位の実装・テストと、上流の module の import・input の受け取りは、まとめて移す。
3. Host と道具をそれぞれの層に移し、specialArgs・`nix/apps/`・`nix/flake/`・`nix/tests/` をなくす。

段 3 までは、古い組み立てが、新しい単位・library・exception を読み込む。

どの段も構造だけの変更なので、全構成の drvPath を前後で比べ、違いをすべて説明する。手順は AGENTS.md のとおり。installer は、option の path を文字列で読む所があり、評価では違いが見つからないので、VM のテストも動かす。

## 7. やらないこと

- 振る舞いを変えること。必要が見つかったら、別の変更にする。コードを消す前に、それがある理由をコメントと履歴で確かめる。
- 選ばれていない Provider や greeter を消すこと。`providers.nix` などのコメントのとおり、残しているのは意図どおり。
