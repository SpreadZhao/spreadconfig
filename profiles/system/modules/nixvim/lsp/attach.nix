{ ... }: {
  lsp.onAttach = "require('spreadconfig.lsp.attach')(event)";
  lsp.keymaps = [
    {
      key = "gra";
      mode = [
        "n"
        "x"
      ];
      options = {
        desc = "LSP: Code actions";
      };
      action = "<CMD>FzfLua lsp_code_actions<CR>";
    }
    {
      key = "grr";
      mode = [
        "n"
      ];
      options = {
        desc = "LSP: References";
      };
      action = "<CMD>FzfLua lsp_references<CR>";
    }
    {
      key = "gri";
      mode = [
        "n"
      ];
      options = {
        desc = "LSP: Implementations";
      };
      action = "<CMD>FzfLua lsp_implementations<CR>";
    }
    {
      key = "gd";
      mode = [
        "n"
      ];
      options = {
        desc = "LSP: Definition";
      };
      action = "<CMD>FzfLua lsp_definitions<CR>";
    }
    {
      key = "gD";
      mode = [
        "n"
      ];
      options = {
        desc = "LSP: Declaration";
      };
      action = "<CMD>FzfLua lsp_declarations<CR>";
    }
    {
      key = "<leader>q";
      mode = [
        "n"
      ];
      options = {
        desc = "LSP: Document diagnostics";
      };
      action = "<CMD>FzfLua diagnostics_document<CR>";
    }
    {
      key = "<leader>D";
      mode = [
        "n"
      ];
      options = {
        desc = "LSP: Show diagnostics";
      };
      action = {
        __raw = "vim.diagnostic.open_float";
      };
    }
  ];
  extraFiles."lua/spreadconfig/lsp/attach.lua".source = ../lua/lsp/attach.lua;
}
