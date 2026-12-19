{ fontFallbacks, ... }:

{
  fonts.fontconfig = {
    antialiasing = true;
    subpixelRendering = "rgb";
    defaultFonts = {
      emoji = fontFallbacks.emoji;
      monospace = fontFallbacks.monospace;
      sansSerif = fontFallbacks.sansSerif;
      serif = fontFallbacks.serif;
    };
  };
}
