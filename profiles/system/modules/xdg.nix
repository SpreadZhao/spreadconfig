{
  services.xserver.desktopManager.runXdgAutostartIfNone = true;

  # Make system portal definitions visible to Home Manager.
  environment.pathsToLink = [ "/share/xdg-desktop-portal" ];
}
