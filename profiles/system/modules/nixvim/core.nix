{ ... }: {
  globals = {
    mapleader = " ";
    maplocalleader = " ";
    have_nerd_font = true;
    loaded_netrw = 1;
    loaded_netrwPlugin = 1;
  };
  opts = {
    number = true;
    relativenumber = true;
    mouse = "a";
    showmode = false;
    clipboard = "unnamedplus";
    breakindent = true;
    undofile = true;
    shiftwidth = 4;
    tabstop = 4;
    expandtab = true;
    smartindent = true;
    ignorecase = true;
    smartcase = true;
    signcolumn = "yes";
    updatetime = 250;
    timeoutlen = 300;
    splitright = true;
    splitbelow = true;
    list = true;
    cursorline = true;
    scrollback = 50000;
    scrolloff = 10;
    confirm = true;
    wrap = false;
    foldlevelstart = 99;
  };
  autoGroups = {
    "highlight-yank" = {
      clear = true;
    };
  };
  autoCmd = [
    {
      event = "BufReadPost";
      callback.__raw = ''
        function(event)
          local lines = vim.api.nvim_buf_line_count(event.buf)
          local bytes = vim.api.nvim_buf_get_offset(event.buf, lines)
          if bytes > 1536 * 1024 or lines > 50000 or bytes > 1000 * lines then
            vim.b[event.buf].completion = false
            vim.cmd.setfiletype("bigfile")
          end
        end
      '';
    }
    {
      event = [
        "BufReadPre"
        "BufNewFile"
      ];
      pattern = [
        "/tmp/*"
        "/var/tmp/*"
        "/dev/shm/*"
      ];
      callback.__raw = ''
        function(event)
          vim.bo[event.buf].undofile = false
          vim.bo[event.buf].swapfile = false
          -- Global: disables shada writes for the rest of the session.
          vim.opt.shada = ""
        end
      '';
    }
    {
      event = "TextYankPost";
      group = "highlight-yank";
      callback.__raw = ''
        function()
          vim.hl.hl_op()
        end
      '';
    }
  ];
  files = {
    "ftplugin/nix.lua" = {
      opts = {
        shiftwidth = 2;
        tabstop = 2;
      };
    };
  };
  extraConfigLua = ''
    vim.opt.backupskip:append({ "/var/tmp/*", "/dev/shm/*" })
  '';
}
