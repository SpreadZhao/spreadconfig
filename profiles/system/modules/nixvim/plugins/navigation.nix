{
  extraConfigLua = ''
    local default_select = vim.ui.select
    vim.ui.select = function(...)
      vim.ui.select = default_select
      require("lz.n").trigger_load("fzf-lua")
      return vim.ui.select(...)
    end
  '';

  plugins = {
    lz-n.plugins = [
      {
        __unkeyed-1 = "outline.nvim";
        cmd = [
          "Outline"
          "OutlineOpen"
          "OutlineClose"
          "OutlineFocus"
          "OutlineFocusCode"
          "OutlineFocusOutline"
          "OutlineStatus"
          "OutlineFollow"
          "OutlineRefresh"
        ];
        after.__raw = ''function() require("outline").setup({}) end'';
      }
    ];
    oil = {
      enable = true;
      settings = {
        delete_to_trash = true;
        cleanup_delay_ms = 10000;
      };
      lazyLoad = {
        enable = true;
        settings.event = "VimEnter";
      };
    };
    which-key = {
      enable = true;
      settings = {
        delay = 0;
      };
      lazyLoad = {
        enable = true;
        settings.event = "VimEnter";
      };
    };
    flash = {
      enable = true;
      settings = {
        label.uppercase = false;
        modes.char.enabled = false;
      };
      lazyLoad = {
        enable = true;
        settings.keys = [
          {
            __unkeyed-1 = "<leader>;";
            __unkeyed-2.__raw = "function() require('flash').jump() end";
            desc = "Jump to target";
          }
        ];
      };
    };
    fzf-lua = {
      luaConfig.post = "require('fzf-lua').register_ui_select()";
      enable = true;
      settings = {
        winopts = {
          fullscreen = true;
          preview = {
            vertical = "up:65%";
            layout = "vertical";
          };
        };
      };
      lazyLoad = {
        enable = true;
        settings.cmd = "FzfLua";
      };
    };
    tmux-navigator.enable = true;
  };
}
