{
  fontFamilies,
  pkgs,
  theme_background,
  theme_blue,
  theme_bright_background,
  theme_bright_red,
  theme_bright_yellow,
  theme_white,
  theme_yellow,
  ...
}:

{
  home.packages = [ pkgs.zathura ];

  xdg.configFile."zathura/zathurarc".text = ''
    set default-fg                "#${theme_white}"
    set default-bg                "#${theme_background}"

    set completion-bg             "#${theme_bright_background}"
    set completion-fg             "#${theme_white}"
    set completion-highlight-bg   "#${theme_blue}"
    set completion-highlight-fg   "#${theme_background}"
    set completion-group-bg       "#${theme_background}"
    set completion-group-fg       "#${theme_yellow}"

    set statusbar-fg              "#${theme_white}"
    set statusbar-bg              "#${theme_background}"
    set inputbar-fg               "#${theme_white}"
    set inputbar-bg               "#${theme_bright_background}"

    set notification-bg           "#${theme_bright_background}"
    set notification-fg           "#${theme_white}"
    set notification-error-bg     "#${theme_bright_background}"
    set notification-error-fg     "#${theme_bright_red}"
    set notification-warning-bg   "#${theme_bright_background}"
    set notification-warning-fg   "#${theme_bright_yellow}"

    set index-fg                  "#${theme_white}"
    set index-bg                  "#${theme_background}"
    set index-active-fg           "#${theme_white}"
    set index-active-bg           "#${theme_bright_background}"

    set render-loading-bg         "#${theme_background}"
    set render-loading-fg         "#${theme_white}"

    set highlight-color           "#${theme_blue}4d"
    set highlight-fg              "#${theme_white}"
    set highlight-active-color    "#${theme_bright_yellow}4d"

    set adjust-open "best-fit"
    set font "${fontFamilies.sans} 20"
    set pages-per-row "1"
    set scroll-page-aware "true"
  '';

  xdg.mimeApps = {
    defaultApplications."application/pdf" = "org.pwmt.zathura.desktop";
    associations.added."application/pdf" = "org.pwmt.zathura.desktop";
  };
}
