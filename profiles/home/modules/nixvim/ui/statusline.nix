{ ... }: {
  plugins = {
    lualine = {
      enable = true;
      callSetup = false;
      luaConfig.content = "require('spreadconfig.statusline')()";
      lazyLoad = {
        enable = true;
        settings.event = "VimEnter";
      };
    };
  };
  extraFiles."lua/spreadconfig/statusline.lua".source = ../lua/statusline.lua;
}
