# Firefox を元にした browser の Glide。
{
  config,
  lib,
  pkgs,
  layers,
  library,
  glide,
  ...
}:
let
  firefox = layers.programs.firefox.values;
  shared = firefox.shared pkgs;
  inherit (config.catppuccin) flavor sources;
  # 設定は、store に写さず、リポジトリの working copy を使う。
  configDirectory = "${(library.directories.under config.home.homeDirectory).repository}/nix/layers/programs/glide/config";
  homeConfigDirectory = lib.removePrefix "${config.home.homeDirectory}/" configDirectory;
in
{
  imports = [ glide.homeModules.default ];

  xdg.mimeApps.defaultApplications = lib.genAttrs shared.mimeTypes (_: "glide.desktop");
  dotfiles.programs.duti.schemes = lib.genAttrs shared.urlSchemes (
    _: "${config.programs.glide-browser.finalPackage}/Applications/Glide.app"
  );

  home.file."${homeConfigDirectory}/tsconfig.json".text = builtins.toJSON {
    include = [ "glide.ts" ];
    compilerOptions = {
      target = "ESNext";
      module = "ESNext";
      moduleDetection = "force";
      # `glide.ts` は、色の名前の型を、palette の JSON から取る。
      moduleResolution = "bundler";
      paths."catppuccin/*" = [ "${sources.palette}/*" ];
      lib = [
        "DOM"
        "DOM.Iterable"
        "DOM.AsyncIterable"
        "ESNext"
      ];
      types = [ "./glide.d.ts" ];
      strict = true;
      noEmit = true;
      skipLibCheck = true;
      erasableSyntaxOnly = true;
    };
  };
  programs.glide-browser = {
    enable = true;

    inherit (shared) policies;

    # Linux の既定の ~/.config/glide は、リポジトリへの link（下の
    # xdg.configFile）なので使わない。`path:.` は、リポジトリの無視
    # される file まで、どの利用者でも読める store に写し、profile の
    # login の情報も入ってしまう。
    configPath = layers.programs.glide.values.profiles;

    profiles.dflt = {
      isDefault = true;

      settings = shared.settings // {
        # 色の名前から値を引く表。Home Manager が JSON の文字列にする。
        "dotfiles.glide.palette" = lib.mapAttrs (
          _: color: color.hex
        ) (lib.importJSON "${sources.palette}/palette.json").${flavor}.colors;
      };

      extensions = {
        force = true;
        packages = shared.extensions;
      };
    };
  };

  xdg.configFile."glide".source = config.lib.file.mkOutOfStoreSymlink configDirectory;
}
