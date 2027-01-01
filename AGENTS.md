# このリポジトリでの作業の手順

- リポジトリの検証には `nix flake check --no-update-lock-file` を使う。登録した check が動くように、`--no-build` は付けない。新しい file を足したら、先に `jj status` を動かす。jj が取り込むまで、その file は Nix から見えない。
- 重い評価や build は、1 つずつ動かす。
- コマンドの実行に失敗し、リポジトリの root に `flake.nix` があるときは、Nix の devShell か `direnv exec .` でやり直す。
- `nix eval <flake>#<構成>` が `does not provide attribute` とだけ言うときは、`nix eval --impure --expr '(builtins.getFlake "<flake>").<構成>'` で評価し直す。file が受け取れない引数を書いた間違いでは、前者は原因を隠し、後者は file の名前を出す。
- リポジトリが Jujutsu で管理されているときは、Git より Jujutsu（`jj`）を優先する。
- Serena が使えるときは使う。不明な点があれば、利用者に確かめる。
- 目の前の変更ではなく、リポジトリ全体の質が上がるかで判断する。AI エージェントは、目の前の小さな目的に合わせがちで、全体の質を上げるのは苦手なので、構造を変える前に、sub-agent などを使い、いくつもの視点から全体を調べる。
- コードは短いほど、重複がないほどよい。作る前に、同じ働きが上流（module system・flake-parts・nixpkgs・Home Manager など）にないかを調べ、あれば、必要がない限り作り直さない。
- テストと assertion は増やさない。リファクタリングのコストを増やし、今の実装を固定するから。守りたい性質は、正しい書き方しかできない構造で守り、構造で守れなければ lint で守る。どちらでも守れなければ、利用者に確かめる。守るのは、実際の構成が使う組み合わせだけ。
- 大事なこと（方針と、決めたことの理由）は、AI エージェントのメモリではなく、リポジトリの文書に残す。
- 構造だけの変更は、全構成の drvPath を前後で比べ、違いをすべて説明する。`nix run --no-update-lock-file .#drv-paths` が、1 構成を 1 行（`<class>/<name> <drvPath>`）で一覧に出す。変更の前と後の一覧をリポジトリの外に保存し、`diff` で比べる。違う構成は、2 つの drvPath に `nix-diff` を掛けて説明する。同じ原因で複数の構成が違うときは、class（home・nixos・darwin）と platform の組ごとに 1 つ調べれば足りる。

  ```sh
  nix shell --inputs-from . nixpkgs#nix-diff -c nix-diff <old drvPath> <new drvPath>
  ```

  古い `.drv` が GC で消えていたら、古い revision の `drv-paths` をもう一度動かして作り直す。

  ```sh
  nix run --no-update-lock-file \
    "git+file://$PWD?rev=$(jj log --no-graph -r <revision> -T commit_id)#drv-paths" >/dev/null
  ```
- 今あるテストや assertion は、構造か lint に置き換えるときか、同じことをほかが守っていると示せるときにだけ消す。違反が止まることを 1 回示し、示したものはテストとして残さない。値を写しただけの assertion が値の変更で落ちたら、期待値を直さずに消す。
- shell script に逃げない。設定と処理は、Nix の option・上流の module・package で宣言する。script は、コマンドを渡すしかない所（portal の `cmd=` など）にだけ置き、`writeShellApplication` で作る。
- 文章は、やむを得ない場合でない限りすべて日本語で書く。
- 設計は、変更が少ないからではなく、理想的だからという理由で決める。
- 構造の目的・役割・規則は、`nix/loader/default.nix` の冒頭のコメントにある。構造を変える前に読む。規則を守らせる仕組みは、同じ file の、その下にある。
- 構造については、既存のコードとテストより、規則が優先する。既存のコードとテストは、振る舞いの根拠であって、構造の根拠ではない。規則と食い違えば、コードとテストのほうを直す。
- 調査・試作・レビューで分かったことは、規則を直すために使う。
  - 規則のとおりに書けたなら、規則は確かめられた。何も足さない。
  - 規則に収まらないものが見つかったら、例外を作らず、規則の言い方を直す。例外は、将来の AI エージェントによる場当たり的な実装を招く。言い直しても収まらないものは、`nix/exception/` に置く。
  - 規則どうし、または規則と目的が食い違ったら、利用者に示して決める。決めるまでは、実装で勝手に決めない。
  - 規則と関係のない事実は、規則に書かずに、その場で直す。
  - 目的に結びつかない規則は足さない。
- file や option の path を文字列で持つ所（glide・installer など）は、直し忘れても評価が通り、drvPath も変わらない。単位を移すたびに、古い path を検索する。installer は VM のテストも動かす。
- 構造の変更では、振る舞いを変えない。必要が見つかったら、別の変更にする。コードを消す前に、それがある理由をコメントと履歴で確かめる。
- 一時的な措置は、本体に TODO のコメントで残さず、exception（`nix/exception/<名前>/`、書き方は `nix/loader/default.nix` の冒頭のコメント）に置く。追加と延命（期限の延長、作り直し）は、利用者が判断する。`reviewBy` を過ぎた exception で評価が止まったら、延命せずに利用者に報告する。
