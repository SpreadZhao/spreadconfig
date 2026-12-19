{
  qt = {
    enable = true;
    platformTheme.name = "xdgdesktopportal";
    style.name = "adwaita-dark";
  };

  home.sessionVariables = {
    QT_QPA_PLATFORM = "wayland;xcb";
    QT_ENABLE_HIGHDPI_SCALING = "1";
  };
}
