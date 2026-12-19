{ inputs, ... }:
{
  programs.nixvim = {
    enable = true;
    nixpkgs.useGlobalPackages = true;
    defaultEditor = true;
    viAlias = true;
    vimAlias = true;
    imports = [
      ./core.nix
      ./keymaps.nix
      ./ui
      (import ./plugins inputs.log-highlight)
      ./lsp
    ];
  };
}
