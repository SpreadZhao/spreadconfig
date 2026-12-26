{ inputs, ... }:
{
  programs.nixvim = {
    enable = true;
    nixpkgs.useGlobalPackages = true;
    defaultEditor = true;
    viAlias = true;
    vimAlias = true;
    withPython3 = false;
    withRuby = false;
    imports = [
      ./core.nix
      ./keymaps.nix
      ./ui
      (import ./plugins inputs.log-highlight)
      ./lsp
    ];
  };
}
