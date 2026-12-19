{
  services.tlp = {
    enable = true;
    settings = {
      # On Lenovo ThinkBook firmware, 0/1 toggles battery conservation mode.
      START_CHARGE_THRESH_BAT0 = 0;
      STOP_CHARGE_THRESH_BAT0 = 1;
    };
  };
}
