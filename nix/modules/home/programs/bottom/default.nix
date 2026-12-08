{ config, lib, ... }:
let
  inherit (import ../../../../lib/constructors.nix { inherit lib; }) mkProgram;
in
mkProgram {
  inherit config;
  name = "bottom";
  description = "bottom";
  implementation = {
    programs = {
      bottom = {
        enable = true;
        settings = {
          memory_graph = {
            legend_position = "bottom-left";
            cache_memory = true;
            #short_gpu_names=true;
          };
          network_graph = {
            legend_position = "bottom-left";
            use_binary_prefix = true;
          };
          processes = {
            columns = [
              "pid"
              "name"
              "user"
              "cpu%"
              "mem"
              "mem%"
              "gpu%"
              "gmem%"
              "state"
            ];
            default_sort = "mem";
          };
          disk = {
            use_binary_prefix = true;
          };
          row = [
            {
              ratio = 1;
              child = [
                {
                  ratio = 3;
                  type = "proc";
                  default = true;
                }
                {
                  ratio = 1;
                  child = [
                    { type = "net"; }
                    { type = "batt"; }
                  ];
                }
              ];
            }
            {
              ratio = 2;
              child = [
                {
                  child = [
                    {
                      ratio = 3;
                      type = "cpu";
                    }
                    {
                      ratio = 2;
                      type = "mem";
                    }

                  ];
                }
                {
                  child = [
                    { type = "temp_graph"; }
                    { type = "temp"; }
                  ];
                }
                {
                  child = [
                    {
                      type = "disk";
                    }
                    {
                      type = "disk_io_graph";
                    }
                  ];
                }
              ];
            }
          ];
          flags = {
            rate = 500;
            default_time_value = 30000;
            dot_marker = true;
            temperature_type = "k";
            battery = true;
          };
        };
      };
    };
  };
}
