# Host が 1 つずつ変えられる、Program の設定。Program は、
# 上流の型の attribute set の形で `settings` を宣言し、
# 自分の値を `defaults` に通して書き、`settings` を上流の option に渡す。
# Host が同じ key を書くと、その値が置き換わる。list は、全体が置き換わる。
{ lib, ... }:
{
  library.settings = {
    # attribute set でない値のそれぞれに、mkDefault の優先度を付ける。
    # derivation は、値として扱う。
    defaults = lib.mapAttrsRecursiveCond (value: !lib.isDerivation value) (_: lib.mkDefault);
  };
}
