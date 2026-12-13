{ ... }: {
  keymaps = [
    {
      action = "'";
      key = "<leader>'";
      mode = [
        "n"
        "x"
        "o"
      ];
      options.desc = "Jump to mark line";
    }
    {
      action = "$";
      key = "'";
      mode = [
        "n"
        "v"
      ];
    }
    {
      action = "<CMD>nohlsearch<CR>";
      key = "<Esc>";
      mode = "n";
    }
    {
      action = "<C-o>";
      key = "gk";
      mode = "n";
      options = {
        desc = "go back";
        noremap = true;
      };
    }
    {
      action = "<C-i>";
      key = "gj";
      mode = "n";
      options = {
        desc = "go forward";
        noremap = true;
      };
    }
    {
      action = "\"\"y/\\V<C-R>=escape(@\", '/\\')<CR><CR>";
      key = "/";
      mode = "v";
      options = {
        desc = "Search Visual Selection";
      };
    }
    {
      action = "<CMD>Oil<CR>";
      key = "<leader>fs";
      mode = "n";
      options = {
        desc = "File System";
      };
    }
    {
      action = "<CMD>tabnew<CR><CMD>Oil<CR>";
      key = "<leader>nt";
      mode = "n";
      options = {
        desc = "New Tab";
      };
    }
    {
      action = "<CMD>LazyGit<CR>";
      key = "<leader>lg";
      mode = "n";
      options = {
        desc = "LazyGit";
      };
    }
    {
      action = "<CMD>FzfLua files<CR>";
      key = "<leader>ff";
      mode = "n";
      options = {
        desc = "Find Files";
      };
    }
    {
      action = "<CMD>FzfLua buffers<CR>";
      key = "<leader>ge";
      mode = "n";
      options = {
        desc = "Find Buffers";
      };
    }
    {
      action = "<CMD>FzfLua oldfiles<CR>";
      key = "<leader>fh";
      mode = "n";
      options = {
        desc = "Find History";
      };
    }
    {
      action = "<CMD>FzfLua tabs<CR>";
      key = "<leader>ft";
      mode = "n";
      options = {
        desc = "Find Tab";
      };
    }
    {
      action = "<CMD>FzfLua keymaps<CR>";
      key = "<leader>fk";
      mode = "n";
      options = {
        desc = "Find Keymaps";
      };
    }
    {
      action = "<CMD>FzfLua live_grep resume=true<CR>";
      key = "<leader>fe";
      mode = "n";
      options = {
        desc = "Find Everything";
      };
    }
    {
      action = "<CMD>FzfLua helptags<CR>";
      key = "<leader>?";
      mode = "n";
      options = {
        desc = "Find Helps";
      };
    }
    {
      action = "<CMD>FzfLua grep_visual<CR>";
      key = "<leader>fe";
      mode = "v";
      options = {
        desc = "Find Under Cursor";
      };
    }
    {
      action = "<CMD>Outline<CR>";
      key = "<leader>ot";
      mode = "n";
      options = {
        desc = "Toggle Outline";
        noremap = true;
      };
    }
    {
      action = "<CMD>OutlineFocus<CR>";
      key = "<leader>of";
      mode = "n";
      options = {
        desc = "Focus Outline";
        noremap = true;
      };
    }
    {
      action = "<CMD>set wrap!<CR>";
      key = "<leader>sw";
      mode = "n";
      options = {
        desc = "Toggle Wrap";
        noremap = true;
      };
    }
    {
      action = {
        __raw = "function()\n  vim.cmd.packadd(\"nvim.undotree\")\n  require(\"undotree\").open()\nend\n";
      };
      key = "<leader>u";
      mode = "n";
      options = {
        desc = "Toggle Builtin Undotree";
        noremap = true;
      };
    }
  ];
}
