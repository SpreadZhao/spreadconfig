{ ... }: {
  plugins = {
    gitsigns = {
      enable = true;
      settings = {
        signs = {
          add = {
            text = "+";
          };
          change = {
            text = "~";
          };
          delete = {
            text = "_";
          };
          topdelete = {
            text = "‾";
          };
        };
        on_attach = "require('spreadconfig.gitsigns')";
      };
      lazyLoad = {
        enable = true;
        settings.event = [
          "BufReadPost"
          "BufNewFile"
        ];
      };
    };
    lazygit.enable = true;
  };

  extraFiles."lua/spreadconfig/gitsigns.lua".source = ../lua/gitsigns.lua;
}
