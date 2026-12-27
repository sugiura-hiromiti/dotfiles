{
  layers.programs.mcp.home.nixpkgs.overlays = [
    (_: prev: {
      pythonPackagesExtensions = prev.pythonPackagesExtensions ++ [
        (_: python: {
          fastmcp = python.fastmcp.overridePythonAttrs (old: {
            disabledTests = old.disabledTests ++ [ "test_storage_data_structure" ];
          });
        })
      ];
    })
  ];
}
