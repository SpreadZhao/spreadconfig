{
  programs.chromium = {
    enable = true;
    extensions = [ "mmlmfjhmonkocbjadbfplnigmagldckm" ];
    extraOptsRecommended.BookmarkBarEnabled = true;
    initialPrefs.vertical_tabs.enabled = true;
  };
}
