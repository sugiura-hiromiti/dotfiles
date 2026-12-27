{ lib, ... }:
{
  layers.programs.mcp.home.nixpkgs.overlays = [
    (_: prev: {
      pythonPackagesExtensions = prev.pythonPackagesExtensions ++ [
        (_: python: {
          anthropic = python.anthropic.overridePythonAttrs (old: {
            disabledTests =
              old.disabledTests
              ++ lib.optional prev.stdenv.hostPlatform.isDarwin "test_aiohttp_refused_connection_is_not_a_timeout";
          });
        })
      ];
    })
  ];
}
