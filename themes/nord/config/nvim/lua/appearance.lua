return {
  colorscheme = "tokyonight",
  plugin = { "folke/tokyonight.nvim", opts = {
    style = "night",
    transparent = true,
    styles = { sidebars = "transparent", floats = "transparent" },
    on_colors = function(c)
      -- Nord shares Ghostty's blurred background with btop.
      c.bg, c.bg_dark, c.bg_highlight = "#2e3440", "#222730", "#434c5e"
      c.yellow, c.orange, c.purple = "#ebcb8b", "#d5967a", "#b48ead"
      c.fg, c.cyan, c.blue = "#d8dee9", "#88c0d0", "#81a1c1"
      c.green, c.magenta, c.red = "#a3be8c", "#b48ead", "#bf616a"
      c.comment, c.bg_visual = "#91a1b9", "#434c5e"
    end,
    on_highlights = function(hl, c)
      hl.StatusLine.bg = nil
      hl.StatusLineNC.bg = nil
      hl.FloatBorder = { fg = c.blue }
      hl.WinSeparator = { fg = "#4c566a" }
      hl.SnacksDashboardHeader = { fg = c.cyan, bold = true }
      hl.SnacksDashboardKey = { fg = c.magenta, bold = true }
    end,
  } },
}
