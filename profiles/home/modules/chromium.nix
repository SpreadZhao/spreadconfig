{
  programs.chromium = {
    enable = true;
    # Avoid GPG keyring prompts on browser startup.
    commandLineArgs = [ "--password-store=basic" ];
  };

  xdg.mimeApps.defaultApplications."x-scheme-handler/chromium" = "chromium-browser.desktop";
}
