{
  xdg.desktopEntries = {
    shutdown = {
      name = "Shutdown";
      type = "Application";
      exec = "systemctl poweroff";
    };
    reboot = {
      name = "Reboot";
      type = "Application";
      exec = "systemctl reboot";
    };
    sleep = {
      name = "Sleep";
      type = "Application";
      exec = "systemctl sleep";
    };
    suspend = {
      name = "Suspend";
      type = "Application";
      exec = "systemctl suspend";
    };
  };
}
