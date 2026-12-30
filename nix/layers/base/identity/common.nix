# 構成を見分ける値。仕組み（`nix/loader/assembly.nix`）が書く。
{ config, ... }:
let
  inherit (config.layers.base.identity.values) runtime;
in
{
  layers.base.identity.common =
    { lib, ... }:
    {
      options.dotfiles.base.identity = {
        name = lib.mkOption {
          type = lib.types.str;
          readOnly = true;
          description = "flake の、同じ種類の構成の中での名前。NixOS の system の中の Home は、その account の Home の構成の名前を持つ。";
        };

        host = lib.mkOption {
          type = lib.types.str;
          readOnly = true;
          description = "構成の Host。";
        };

        deployment = lib.mkOption {
          type = lib.types.nullOr lib.types.str;
          readOnly = true;
          description = "system の deployment。Home は、どの deployment でも同じなので null。";
        };

        account = lib.mkOption {
          type = lib.types.str;
          readOnly = true;
          description = "Home の account。system では、Host の primary account。";
        };

        targets = lib.mkOption {
          type = lib.types.listOf (
            lib.types.enum [
              "home"
              "nixos"
              "darwin"
            ]
          );
          readOnly = true;
          description = "flake が Host のために持つ構成の種類。Home は、この flake の NixOS の上で動くかどうかを、ここで知る。";
        };

        runtime = {
          theme = lib.mkOption {
            type = lib.types.enum runtime.themes;
            readOnly = true;
            description = "構成の theme。";
          };

          session = lib.mkOption {
            type = lib.types.enum runtime.sessions;
            readOnly = true;
            description = "構成の session。GUI（`gui`）か text console（`tty`）。";
          };
        };
      };
    };
}
