return {
  colorscheme = "tokyonight",
  plugin = { "folke/tokyonight.nvim", opts = {
    style = "night",
    transparent = true,
    styles = { sidebars = "transparent", floats = "transparent" },
    on_colors = function(c)
      -- Osaka Jade shares Ghostty's blurred background with btop.
      c.fg, c.cyan, c.blue = "#c1c497", "#2dd5b7", "#acd4cf"
      c.green, c.magenta, c.red = "#9eebb3", "#d2689c", "#ff5345"
      c.comment, c.bg_visual = "#89aa98", "#364538"
    end,
    on_highlights = function(hl, c)
      hl.StatusLine.bg = nil
      hl.StatusLineNC.bg = nil
      hl.FloatBorder = { fg = c.blue }
      hl.WinSeparator = { fg = "#53685b" }
      hl.SnacksDashboardHeader = { fg = c.cyan, bold = true }
      hl.SnacksDashboardKey = { fg = c.magenta, bold = true }
    end,
  } },
}
