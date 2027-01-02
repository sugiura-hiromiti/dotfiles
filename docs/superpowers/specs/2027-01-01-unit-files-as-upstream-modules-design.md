# 単位の file を上流の module そのものにし、base を OS の設定だけにする（案）

状態：**承認済み**（2027-01-02）。実装の計画は `docs/superpowers/plans/2027-01-02-unit-files-as-upstream-modules.md` にある。終わったら、規則を `nix/loader/default.nix` の冒頭に移して、この file を消す。

## 結論

1. `nix/loader/` の自作の仕組みを、flake-parts の module 1 つに置き換える。単位の file には、Home Manager・NixOS・nix-darwin の module を、そのまま書く。
2. base を単位の層から外し、OS の設定の値だけを書く場所にする。base は、自作の option も、新しい名前も持てない。行き先の決まらないものが base に溜まり続けることは、なくなる。

規則は、自作の検査とテストではなく、「間違ったことは、書く場所がない」構造と、ast-grep の lint 3 つで守る。

試作を作り、28 構成のすべてを、今のリポジトリと比べた。違いは 2 種類だけだった。一覧の並び順と、NVMe の I/O scheduler の規則を、自作の文から上流の option に替えた分である。

| コードの行数（コメント・空行・テスト・道具を除く） | 今    | 試作  |
| -------------------------------------------------- | ----- | ----- |
| base                                               | 1,703 | 207   |
| Program                                            | 3,150 | 3,586 |
| Feature                                            | 701   | 270   |
| Host                                               | 302   | 236   |
| 仕組み                                             | 1,852 | 446   |
| exception と library                               | 160   | 153   |
| 合計                                               | 7,868 | 4,898 |

ほかに、仕組みのテスト 1,911 行がなくなる。自作の option は、Feature・Program・base の合計で 141 から 53 に減る（base は 95 から 0）。

構造の書き直しは、この 7 か月で 7 回あった（履歴を調べた sub-agent の数え方）。この案は、もう 1 回足すことになる。それでも勧めるのは、単位の file が仕組みを知らなくなるから。次に仕組みを変えても、単位の file は直さずに済む。

## base が大きくなり続けるのを止める

### 原因

責務の切り方（base の役割と、書いてよい相手の決め方）にある。base の自作の option は、2026-06 から 12-01 まで 50 前後のままだった。12-02 に session の受け渡しの表が base に入って 64 になり、12-03 の設計（e7a70f54）が「Feature は上流を読み書きしない」と、受け渡しの表を base で宣言することを決めると、12-30 には 136 になった。今の 95 は、どの構成も使い分けていない option を、12-31 に約 40 消した後の数。12-01 から 12-30 の間に、base は 1,148 行から 2,273 行に増え、Feature は 2,186 行から 943 行に減った。Feature に置けなくなったものが、base と Program に移った。規則を破ったからではなく、規則に従うと、そうなる。

- 定義が「どの app にも属さない土台」と「上の層が読み、下の層が満たす約束」で、ほかに当てはまらないものは、すべて base に当てはまる。
- Host と Feature は上流の option を書けず、Program はほかの Program に書けない。だから受け渡しには自作の option が要り、全員が読み書きできるのは、いちばん下の base だけ。
- base は、選ばなくても、すべての構成に入る。足すときに、だれも選択を迫られない。

層に分けることと、仕組みのコードは、原因ではない。仕組みだけを作り直し、base の役割を残した最初の試作では、base は 1,594 行のままだった。役割を変えると、207 行になった。

### 新しい形

base の file は、`base/<class>/<上流の option の名前>.nix` だけ。中身は、その option の値。

```nix
# nix/layers/base/nixos/networking.nix
{
  networkmanager.enable = true;
  dhcpcd.enable = false;
}
```

- 置ける名前は、仕組みの一覧にある 16 個（`boot`・`networking`・`users` など、OS そのものの設定）だけ。`programs`・`services`・`systemd`・`home-manager` などは、書く場所がない。種類を増やすには一覧を変えることになり、差分に必ず出る。
- option を宣言できない。file に見えるのは、自分の option の中身だけ。ほかの単位も、上流の app の設定（`config.programs` など）も見えない。ほかの単位からも参照されない。

今の base にあるものの行き先：

| 今の base にあるもの                                                                          | 行き先                                                              |
| --------------------------------------------------------------------------------------------- | ------------------------------------------------------------------- |
| OS の設定（boot・locale・fonts・nix など）                                                    | base                                                                |
| service と外部の module（pipewire・tailscale・openssh・disko・preservation・catppuccin など） | 1 つずつ Program にして、`requires` で選ぶ                          |
| 受け渡しの option（key・起動する command・portal・入力方式・既定の app など）                 | 受け取って使う Program（`niri`・`fcitx5`・`duti`・`terminal-exec`） |
| 上流の option を写しただけの option、だれも変えない switch                                    | 消して、上流の option に直接書く                                    |
| 構成を見分ける値（`identity`）                                                                | 引数 `identity`                                                     |
| path の表                                                                                     | `library.directories`                                               |

全 Host に要る Program は、Feature `workstation` が名前で選ぶ。Feature が書けるのは、Program の名前と値だけ（package も受け取らない）なので、ここが次の溜まり場になることはない。

### 残る穴

構造でも lint でも止められないもの。承認は、これを受け入れることでもある。

- **Program に、名前と関係のない設定を足すこと。base の次に溜まり場になりやすいのは、ここ。** Program の file には、上流のどの設定も書ける。92 個のうち 51 個は、どの構成でも選ばれているので、足したものは全構成に入る。今も `nushell` に、DAW 用の環境変数（`CLAP_PATH`）がある。base と違うのは、1 つずつ、取り入れたものの名前が付いていて、合わないものが差分で目に付くこと。option は、自分の名前の下にしか宣言できない。
- **Program に、取り入れたものでない名前（`session` など）の単位を作ること。** だれかが `requires.nix` で選ばなければ、設定は、どの構成にも入らない。
- **base に、中身の自由な上流の option（`environment.etc`・`system.activationScripts`・`home.sessionVariables`・`system.build` など）を書くこと。** lint が止めるのは、package と service を入れる option だけ。
- **`library/` と `values.nix` に、定数を足すこと。** `requires` に挙げなくても読める。置けるのは値と関数だけで、設定と option は持てない。

## 形

規則は 1 つ。**`nix/layers/` の file には、path が指す option の中身だけを書く。**

| file                                                 | 中身                                                                         |
| ---------------------------------------------------- | ---------------------------------------------------------------------------- |
| Program の `home.nix`・`nixos.nix`・`darwin.nix`     | 上流の module（`imports` と設定）                                            |
| Program の `options.nix`                             | ほかの単位が書く option。全 class の `dotfiles.programs.<自分の名前>` に入る |
| base と Host の `<class>/<上流の option の名前>.nix` | その option の値                                                             |
| Host と Feature の `settings.nix`                    | Program の option に書く値。class を知らず、package も受け取らない           |
| `requires.nix`                                       | 使う Feature と Program の名前                                               |
| `values.nix`                                         | 構成によって変わらない値と関数                                               |
| `tests/<名前>.nix`                                   | 単位のテスト。flake-parts の `perSystem` の module                           |
| Host の `interface.nix`                              | platform・account・deployment など                                           |
| Host の `gui/`                                       | GUI の session だけで足す `requires.nix` と `settings.nix`                   |

層の外には、`nix/library/`（どの単位の知識でもない値と関数）、`nix/exception/<名前>/`（`exception.nix` に理由と期限、`layers/` に中身）、`nix/tools/`（道具。flake-parts の module）、`nix/loader/`（仕組み）がある。

### 例 1：Program

今は 2 つの file に分かれ、`layers.programs.wl-clipboard-rs.home = …` という包みと、platform の宣言がある。次の 1 つになる。

```nix
# nix/layers/programs/wl-clipboard-rs/home.nix
{ lib, pkgs, ... }:
{
  home.packages = lib.optional pkgs.stdenv.hostPlatform.isLinux pkgs.wl-clipboard-rs;
}
```

### 例 2：Feature

今の `dtm` は、4 つの file、74 行。次の 2 つ、22 行になる。

```nix
# nix/layers/features/dtm/requires.nix（抜粋）
{ programs = [ "pipewire" "reaper" "vital" ]; }

# nix/layers/features/dtm/settings.nix
{
  programs = {
    pipewire.proAudio.enable = true;
    reaper.jack.enable = true;
  };
}
```

値を書く先は、受け取る Program が宣言する。

```nix
# nix/layers/programs/pipewire/options.nix（抜粋）
{ lib, ... }:
{
  proAudio.enable = lib.mkOption {
    type = lib.types.bool;
    default = false;
  };
}
```

### 例 3：選ぶ

terminal と greeter は、Host の `requires.nix` に書いた名前で決まる。`"kitty"` を `"alacritty"` に替えれば、terminal が替わる。切り替えのための option は持たない。

## 間違いを止めるもの

試作に 1 つずつ入れて、直す file の名前つきで止まることを確かめた。

| 間違い                                                                                                                                    | 止めるもの                   |
| ----------------------------------------------------------------------------------------------------------------------------------------- | ---------------------------- |
| base と Host が、app や service を設定する。新しい名前の単位や、深い directory を作る。option を宣言する                                  | 書く option がない           |
| base が、Program や、上流の app の設定を読む。ほかの単位が、base を読む・要求する                                                         | 引数と option がない         |
| Program が、自分の名前の外に option を宣言する                                                                                            | 書く option がない           |
| Feature が、上流の option を書く。option を宣言する。file を class で分ける                                                               | 書く option がない           |
| Feature が、package を使う（script を作る）                                                                                               | 引数に入っていない           |
| 上の層の値を読む。ほかの単位の module を import する                                                                                      | 引数に入っていない           |
| ない単位を選ぶ。Program が Feature を選ぶ。file の名前を間違える                                                                          | option の名前と型            |
| Home が、NixOS と nix-darwin の設定（`osConfig` など）を読む                                                                              | 仕組みが渡さない             |
| 2 つの file が、1 つの option に違う値を書く                                                                                              | module system の衝突のエラー |
| exception に理由か期限がない。期限が過ぎた                                                                                                | 仕組み（数行）               |
| Host でない file が、`mkDefault`・`mkForce` などで優先度を変える（自分の option を `library.settings.defaults` で既定値にするのは、よい） | lint                         |
| base と Host が、package か service を入れる（`systemPackages`・`inputMethod`・`launchDaemons` など、lint に並べた option）               | lint                         |
| NixOS か nix-darwin の file が、Home の中身を書く                                                                                         | lint                         |

単位の module の構文エラーが止めるのは、その単位を使う構成だけ。仕組みが壊れても、`nix fmt` と `nix develop` は動く（flake-parts の `partitions` で分ける）。

## 守るのをやめるもの

承認は、次を受け入れることでもある。

- 2 つの file が、同じ値を書くこと。`types.attrs` などの、module system が衝突と見なさない型に、違う値を書くこと（片方が黙って勝つ）。
- Program が、ほかの Program の設定を書くこと。相手を `requires.nix` に挙げるのが規則だが、挙げ忘れて止まるのは、相手がその構成に入っていないときだけ。
- browser を 1 つに限ること。選んだ app が、自分を既定の app として登録するので、2 つ選ぶと、両方が候補に並ぶ。browser を替えるときは、session の始めに browser を起動する Feature `desktop-integration` も直す。
- `../` で、自分の単位の外の file を読むこと。
- 選んだ Program が、その class の file を持たないこと。黙って何も入らない（Mac が、`nixos.nix` しかない Program を選ぶなど）。
- GUI の app を、`gui/` でない `requires.nix` に書くこと。GUI を起動しない構成にも入る。
- どの Host も選ばない単位の評価。今は alacritty・firefox・qutebrowser・tuigreet・wezterm。単位の directory に入れ忘れた file（`programs/foo.nix`）も、だれも選ばない単位と見なされ、黙って使われない。
- 要求の理由を、必ず書くこと（要るときだけ、コメントに書く）。
- 日本語のエラー文。多くは、module system の英語のエラーになる。
- exception の期限の長さ。足すのも延ばすのも利用者の判断なので、遠い日付は止めない。

## 比べた案

全体の形：

1. **今の仕組みを残し、検査とテストを減らす。** 単位の file は直さずに済む。ただし、path を file の中にもう 1 度書く形と、それを確かめる検査が残る。
2. **今の file を、そのまま flake-parts の module にする。** 利用者に、着手してよいと言われた形。調べると、path を 2 度書くので、一致を確かめる検査が要る。どの file にも `config` の全体が見え、層の向きを構造で守れない。構文エラー 1 つで、全構成が止まる。
3. **この案。** path を 1 度しか書かず、検査が要らない。2 で受け入れてもらった「構文エラー 1 つで、全構成が止まる」も起きない。代わりに、ほぼ全部の単位の file を書き直す（試作で済んでいる）。

base の形：

1. **今の単位のまま移す。** 最初の試作の形。base は 1,594 行で、ほとんど減らない。greeter に session の名前を渡すだけのために、option をまた 1 つ足すことになった。
2. **class ごとに 1 つの file（`base/nixos.nix` など）にする。** file は増えないが、中には何でも書ける。
3. **置いてはいけない名前（`services` など）を断る。** 試すと、`home-manager` と `virtualisation` が抜けた。規則 4.3（禁じたものを外すのではなく、許したものだけを渡す）にも反する。
4. **置いてよい名前だけを持つ。** この案。

外の道具は採らない（sub-agent の調査による）。den には、層の考えがなく、自作より大きい。denix・snowfall-lib・unify は、ほぼ止まっている。haumea は、NixOS の module の代わりではないと、自ら書いている。

## 規則の変更

今の規則（`nix/loader/default.nix` の冒頭）と食い違うので、利用者が決める。

| 今の規則                                                  | 新しい規則                                                                                                               |
| --------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------ |
| 3：base は、どの app にも属さない土台と、上下の層の約束   | base は、全構成に入る OS の設定の値だけ。単位ではなく、だれからも参照されない                                            |
| 3：Program は、1 つの app                                 | Program は、外から取り入れたもの 1 つ（app・service・外部の module）。自作の service も 1 つずつ                         |
| 目的 2：すべての `.nix` が、flake module という 1 つの形  | すべての `.nix` に、path が指す option の中身だけを書く。この仕組みだけの書き方を持たない                                |
| 4.1：Feature・Program・base が option を宣言する          | 宣言するのは、Program の `options.nix` だけで、自分の名前の下に限る。受け渡しの option は、受け取って使う Program が持つ |
| 4.1：merge されない上流の値を書けるのは、1 つの file だけ | 違う値は、module system が止める。優先度を変えてよいのは、Host だけ                                                      |
| 4.2：同じ層には設定できない                               | Program は、`requires` に挙げた Program の option に書いてよい                                                           |
| 4.2：Host は、上流の option に触れない                    | Host は、base と同じ一覧にある OS の設定を、直接書いてよい。app と service は書けない                                    |
| 4.2：要求は、自分の entry に相手の名前と理由を書く        | 使う単位の名前を、`requires.nix` に書く。全 class に効く                                                                 |
| 4.3：file が受け取るのは、自分の単位の directory だけ     | やめる。引数と構成の値は、今のとおり、許したものだけを渡す                                                               |
| 4.5：層の file は `<class>.nix` に分ける                  | 分けるのは、Program・base・Host の OS の設定だけ。Feature は、class を知らない                                           |
| 道具は、層の 1 つ                                         | 道具は `nix/tools/` に置く、flake-parts の module                                                                        |

要求を 1 か所にするのは、class ごとの file に分けて書くと、片方だけが効くことがあったから。816d43c7 では、OmniWM の Home の設定が、どの構成でも使われていなかった。

## 進める順

1. **形を移す。** 仕組み・層・base・exception を、一度に置き換える。新旧を並べると、その間だけの橋渡しのコードが要るから。道具は、中身を変えずに `nix/tools/` へ移す。lint を入れ、規則のコメントを短く書き直す。28 構成の drvPath と、installer と impermanence の VM のテストで確かめる。
2. **道具を減らす**（付録）。
3. **Program を、上流に寄せる**（付録）。

2 と 3 は振る舞いが変わるので、それぞれ別に案を示す。

## 決めてほしいこと

1. この形で、進めてよいか。base の新しい定義、「残る穴」、「守るのをやめるもの」、「規則の変更」を含む。
2. GUI を起動しない構成（名前が `session-tty` のもの。28 のうち 10）を、今も使っているか。使っていなければ、形を移す前に外すことを勧める。`gui/` が要らなくなり、GUI の app がそこに入ってしまう間違い（8a72d260 で直したもの）も、起きなくなる。復旧には、GUI の構成にある、GUI を起動しない boot entry（`no-gui`）が使える。

## 試作で確かめたこと

試作は、この機械の `~/Downloads/awa/dotfiles-prototype/` にある（リポジトリの外）。仕組みは `nix/loader/default.nix`、lint は `lint/rules/`、確かめるための script は `compare/`。実装が終わったら消す。

- 28 構成がすべて評価でき、違いは「結論」の 2 種類だけ。28 組とも `nix-diff` で調べた（`compare/explain.sh`）。
- 違反を 37 個、1 つずつ入れた（`compare/violate-closed.sh`）。36 個は、直す所が分かる形で止まる。通る 1 個は、単位の directory に入れ忘れた file で、「守るのをやめるもの」に書いた。
- 別の sub-agent に、次の溜まり場になりうる抜け道を探させた。見つかった 8 つのうち、base が上流の app の設定を読む・base に深い directory を作る・Feature が script を作る、の 3 つは、構造で塞いだ。Program の option の宣言も、自分の名前の下に限った。残りは「残る穴」と「守るのをやめるもの」に書いた。
- lint 3 つ。本体で見つかるのは、`base/home/home.nix` と `programs/niri/nixos.nix` の 1 行ずつ。どちらも理由があるので、その行だけ外す。
- 単位のテスト 3 つ（消す disk を選ぶ処理、nushell の launcher、termfilechooser の wrapper）は、drvPath まで同じ。impermanence の VM のテストと、installer の VM のテストが入れる system は、中身の違いを説明できた（使う単位が減った分と、journald の設定）。

まだ確かめていないこと：

- 道具のうち、`ci`・`drv-paths`・`installer`・`update` を `nix/tools/` へ移すこと。
- build、VM のテストの実行、実機での切り替え。

## 実装で気をつけること

- file を import する option の型は、`types.submodule` ではなく `types.submoduleWith` にする。`submodule` は、attribute set の `imports` を option と見なす。
- flake-parts の `lib` は、nixpkgs の `lib` と別の版。`mkFlake` の `specialArgs` で、nixpkgs のものを渡す。
- path を文字列で持つ所（glide・installer など）は、直し忘れても評価が通る。古い path を検索する。
- `nix eval <flake>#<構成>` は、file が受け取れない引数を書いた間違いを、`does not provide attribute` とだけ言い、原因を隠す。`builtins.getFlake` で評価すると、file の名前が出る。
- 自動更新は、`x86_64-linux-a--deployment-native--theme-dark--session-gui` という構成の名前を使う。名前を変えるときは、先に自動更新を直す。
- `hosts/aarch64-linux-a/deployments/qemu/facter.json` は、仮想化を `parallels` と報告していて、Parallels の報告の写しに見える。このため、qemu かどうかを報告からは決められず、Host が `qemu-guest` を選ぶ。

## 付録：後の段の候補

sub-agent の調査による。行数は見積もり。「確かめた」と書いたもの以外は、まだ確かめていないので、始める前に 1 つずつ確かめる。

### 道具を減らす（段 2）

| 候補                                                                         | 減る行 | 気をつけること                                                                                  |
| ---------------------------------------------------------------------------- | ------ | ----------------------------------------------------------------------------------------------- |
| `update` を nh に替える                                                      | 1,340  | build が通ってから `flake.lock` を書く順（69e62381）がなくなる。失敗したら、jj で戻すことになる |
| installer の包み（`build-installer`）と、偽の program で動かすテストを減らす | 970    | disk に触る前に止まる 12 の例は、`runtime` のテストにしかない。VM のテストと `metadata` は残す  |
| CI の workflow を Nix で作るのをやめ、手書きの YAML にする                   | 480    | CI の Nix の版が、nixpkgs に揃わなくなる（c4dd7b69）                                            |
| `drv-paths` のテストを消す                                                   | 144    | 構成が欠ければ、前後の比較に出る                                                                |

### 構成の名前

theme を、Home Manager の `specialisation` に移すと、28 構成が 14 になる。session も外すと 9 になる。nh などの標準の道具が、hostname で構成を見つけられるようになり、上の表の 1 行目の前提になる。Mac の system は、今も light と dark で drvPath が同じ（確かめた）。

### Program を、上流に寄せる（段 3）

| 候補                                                                                                  | 減る行 | 場所と、気をつけること                                                                                |
| ----------------------------------------------------------------------------------------------------- | ------ | ----------------------------------------------------------------------------------------------------- |
| file 選択の wrapper をやめ、上流の daemon に `TERMCMD=xdg-terminal-exec` を渡す                       | 180    | `programs/termfilechooser`。a150f886 が、理由を書かずに上流の形をやめた。先に実機で試す               |
| session の表を key で引き、重なりを型で止める                                                         | 130    | `library/tables.nix`・`programs/niri`。Niri の設定の、並び順が変わる                                  |
| 色を `programs/catppuccin` から読み、使わない file を消す                                             | 120    | `programs/alacritty`・`ghostty` など。alacritty の `newt-*.toml` は、どこからも使われない（確かめた） |
| mpv の MIME type 107 個の写しをやめ、Home Manager の `xdg.mimeApps.defaultApplicationPackages` を使う | 100    | `programs/mpv/values.nix`。`video/*` の glob は、広がりすぎてやめたもの（a10acfac）                   |
| portal の登録を、NixOS の `xdg.portal.extraPortals` に任せる                                          | 80     | `programs/niri/home/portals.nix`。前の設計で決めたことを変える                                        |
| terminal の `mkCommand` をやめ、`xdg-terminal-exec` を使う                                            | 70     | `programs/kitty`・`programs/terminal-exec`                                                            |
| Emacs の macOS の部分を、上流の `services.emacs` と `launchd.agents` に任せる                         | 50     | `programs/emacs/home`                                                                                 |

- 自作のうち、残すもの：`programs/duti`（上流の infat は、Viewer の役割しか扱わない）、`programs/xdg-env/darwin.nix`（上流の `envVariables` は、login で効かない）、`programs/impermanence/root-device.sh`（消す disk を取り違えない）。上流を使わない理由を、それぞれに 1 行書く。
- どの Host も選ばない Program 5 つを消すかどうかは、利用者が決める。今の `base/providers/home.nix` は、消さないと書いている。
- base の環境変数 `DOTFILES_*` 5 つ（`base/home/home.nix`）は、リポジトリの中に読む所がない（確かめた）。使っていなければ消す。
- 本体に残る TODO のコメント 3 つ（`programs/kitty/home.nix`・`programs/nushell/home.nix`・`tools/update/values/plan.nix`）は、規則 4.4 に反する。直すか exception に移すかを決める。
