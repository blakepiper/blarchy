return {
  colorscheme = "tokyonight",
  plugin = { "folke/tokyonight.nvim", opts = {
    style = "night",
    transparent = true,
    styles = { sidebars = "transparent", floats = "transparent" },
    on_colors = function(c)
      -- Aero shares Ghostty's blurred background with btop.
      c.bg, c.bg_dark, c.bg_highlight = "#0b1d37", "#07152a", "#204a76"
      c.yellow, c.orange, c.purple = "#f5d66a", "#ff9f0a", "#72a9e8"
      c.fg, c.cyan, c.blue = "#e7f3ff", "#9bd8ff", "#63b5f5"
      c.green, c.magenta, c.red = "#75d7bb", "#72a9e8", "#ff6b68"
      c.comment, c.bg_visual = "#a9c9e8", "#204a76"
    end,
    on_highlights = function(hl, c)
      hl.StatusLine.bg = nil
      hl.StatusLineNC.bg = nil
      hl.FloatBorder = { fg = c.blue }
      hl.WinSeparator = { fg = "#32628e" }
      hl.SnacksDashboardHeader = { fg = c.cyan, bold = true }
      hl.SnacksDashboardKey = { fg = c.magenta, bold = true }
    end,
  } },
}
