let
  vscodeColors = import ./palette.nix;
in
{
  highlightOverride = {
    LineNrAbove.fg = vscodeColors.lineNumber;
    LineNrBelow.fg = vscodeColors.lineNumber;
  };
  colorschemes.vscode = {
    enable = true;
    settings = {
      transparent = true;
      italic_inlayhints = true;
      underline_links = true;

      group_overrides = {
        Comment.fg = vscodeColors.comment;
        Keyword.fg = vscodeColors.keyword;
        StorageClass.fg = vscodeColors.static;
        Type.fg = vscodeColors.type;
        Function.fg = vscodeColors.function;
        DiagnosticError = {
          fg = vscodeColors.error;
          bold = true;
        };
        String.fg = vscodeColors.string;
        Constant.fg = vscodeColors.static;
      };
    };
  };
}
