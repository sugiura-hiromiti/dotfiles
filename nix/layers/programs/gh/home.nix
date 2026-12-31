# GitHub CLI。
{
  layers.programs.gh.home.programs.gh = {
    enable = true;
    settings = {
      git_protocol = "ssh";
      prompt = "enabled";
      color_labels = "enabled";
    };
  };
}
