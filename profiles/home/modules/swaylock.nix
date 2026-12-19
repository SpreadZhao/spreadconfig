{
  theme_background,
  theme_transparent,
  theme_bright_dark,
  theme_blue,
  theme_bright_yellow,
  theme_cyan,
  theme_bright_red,
  theme_white,
  theme_bright_white,
  fontFamilies,
  fontSizes,
  ...
}:

{
  programs.swaylock = {
    enable = true;
    settings = {
      ignore-empty-password = true;
      show-failed-attempts = true;
      daemonize = true;

      font = fontFamilies.sans;
      font-size = fontSizes.swaylock;

      color = "${theme_background}";

      inside-color = "${theme_transparent}";
      inside-clear-color = "${theme_transparent}";
      inside-caps-lock-color = "${theme_transparent}";
      inside-ver-color = "${theme_transparent}";
      inside-wrong-color = "${theme_transparent}";

      line-color = "${theme_transparent}";
      line-clear-color = "${theme_transparent}";
      line-caps-lock-color = "${theme_transparent}";
      line-ver-color = "${theme_transparent}";
      line-wrong-color = "${theme_transparent}";

      separator-color = "${theme_transparent}";
      layout-bg-color = "${theme_transparent}";
      layout-border-color = "${theme_transparent}";
      # Ring

      ring-color = "${theme_bright_dark}";
      ring-clear-color = "${theme_blue}";
      ring-caps-lock-color = "${theme_bright_yellow}";
      ring-ver-color = "${theme_cyan}";
      ring-wrong-color = "${theme_bright_red}";
      # Text

      text-color = "${theme_white}";
      text-clear-color = "${theme_blue}";
      text-caps-lock-color = "${theme_bright_yellow}";
      text-ver-color = "${theme_cyan}";
      text-wrong-color = "${theme_bright_red}";

      layout-text-color = "${theme_white}";
      # Key feedback

      key-hl-color = "${theme_white}";
      caps-lock-key-hl-color = "${theme_bright_white}";
      bs-hl-color = "${theme_blue}";
      caps-lock-bs-hl-color = "${theme_bright_yellow}";

      scaling = "fit";

      indicator-radius = 200;
      indicator-idle-visible = true;

      disable-caps-lock-text = true;
      indicator-caps-lock = true;
    };
  };
}
