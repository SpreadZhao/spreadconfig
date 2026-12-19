{
  fontFamilies,
  fontSizes,
  ...
}:

{
  gtk = {
    enable = true;
    colorScheme = "dark";
    font = {
      name = fontFamilies.sans;
      size = fontSizes.gtk;
    };
  };
}
