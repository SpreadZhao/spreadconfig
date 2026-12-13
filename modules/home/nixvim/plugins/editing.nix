{ ... }: {
  plugins = {
    nvim-autopairs = {
      enable = true;
      lazyLoad = {
        enable = true;
        settings.event = "InsertEnter";
      };
    };
    indent-blankline = {
      enable = true;
      settings = {
        exclude = {
          buftypes = [
            "terminal"
            "quickfix"
          ];
          filetypes = [
            ""
            "checkhealth"
            "help"
            "lspinfo"
            "bigfile"
            "yaml"
          ];
        };
        indent = {
          char = "│";
        };
        scope = {
          show_end = false;
          show_exact_scope = true;
          show_start = false;
        };
      };
      lazyLoad = {
        enable = true;
        settings.event = "VimEnter";
      };
    };
    treesitter = {
      enable = true;
      highlight.enable = true;
      indent.enable = true;
      folding.enable = true;
    };
    todo-comments = {
      settings.highlight.exclude = [ "bigfile" ];
      enable = true;
      lazyLoad = {
        enable = true;
        settings.event = "VimEnter";
      };
    };
    nvim-surround = {
      enable = true;
      lazyLoad = {
        enable = true;
        settings.event = "VimEnter";
      };
    };
    rainbow-delimiters = {
      enable = true;
      lazyLoad = {
        enable = true;
        settings.event = "VimEnter";
      };
    };
  };
}
