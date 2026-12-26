{
  appSource,
  projDir,
  repoLink,
  theme_background,
  theme_blue,
  theme_bright_background,
  theme_bright_dark,
  theme_cyan,
  theme_green,
  theme_purple,
  theme_white,
  theme_yellow,
  ...
}:

let
  previewCmd = "--preview '${projDir}/${appSource "script-tools" "scripts/preview_file.sh"} {} \${FZF_PREVIEW_COLUMNS:-80} \${FZF_PREVIEW_LINES:-24}'";
in
{
  home.file.".local/bin/fzf-popup".source = repoLink (appSource "fzf" "scripts/fzf-popup");

  programs.fzf = {
    enable = true;
    colors = {
      bg = "#${theme_background}";
      "bg+" = "#${theme_bright_background}";
      fg = "#${theme_white}";
      "fg+" = "#${theme_white}";
      hl = "#${theme_blue}";
      "hl+" = "#${theme_blue}";
      prompt = "#${theme_purple}";
      pointer = "#${theme_cyan}";
      marker = "#${theme_yellow}";
      header = "#${theme_purple}";
      info = "#${theme_green}";
      spinner = "#${theme_cyan}";
      selected-bg = "#${theme_bright_background}";
      border = "#${theme_bright_dark}";
      label = "#${theme_white}";
    };
    changeDirWidget = {
      command = "fd --type d";
      options = [ previewCmd ];
    };
    defaultCommand = "fd --type f";
    fileWidget = {
      command = "fd --type f";
      options = [ previewCmd ];
    };
    historyWidget = {
      options = [
        "--sort"
        "--exact"
      ];
    };
  };
}
