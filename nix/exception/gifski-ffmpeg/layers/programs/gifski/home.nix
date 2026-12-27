# 版と依存は、修正の PR（NixOS/nixpkgs#607770）と同じ。
{
  layers.programs.gifski.home.nixpkgs.overlays = [
    (final: prev: {
      gifski = prev.gifski.overrideAttrs {
        version = "1.34.0-unstable-2026-06-17";
        src = final.fetchFromGitHub {
          owner = "ImageOptim";
          repo = "gifski";
          rev = "61ac230f65374c70f238cb35f9247cd22b4672f1";
          hash = "sha256-6BvLU9Hbrfhep/SAstPqP4yOXDZa2yxBLYn4aWbqcWE=";
        };
        cargoHash = "sha256-vaNVZXkgYHLzz/p3nMH0zQZYuF9y3+3vgwjyxHathq0=";
        patches = [ ];
        buildInputs = [ final.ffmpeg_8 ];
        cargoCheckType = "release";
      };
    })
  ];
}
