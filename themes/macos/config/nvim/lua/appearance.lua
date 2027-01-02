return {
  colorscheme = "tokyonight",
  plugin = { "folke/tokyonight.nvim", opts = {
    style = "night",
    transparent = true,
    styles = { sidebars = "transparent", floats = "transparent" },
    on_colors = function(c)
      -- macOS shares Ghostty's blurred background with btop.
      c.bg, c.bg_dark, c.bg_highlight = "#1c1c20", "#111115", "#3a3a40"
      c.yellow, c.orange, c.purple = "#ffd60a", "#ff9f0a", "#bf85ff"
      c.fg, c.cyan, c.blue = "#f2f2f7", "#64d2ff", "#64b5ff"
      c.green, c.magenta, c.red = "#55d980", "#bf85ff", "#ff6961"
      c.comment, c.bg_visual = "#a0a0a8", "#3a3a40"
    end,
    on_highlights = function(hl, c)
      hl.StatusLine.bg = nil
      hl.StatusLineNC.bg = nil
      hl.FloatBorder = { fg = c.blue }
      hl.WinSeparator = { fg = "#56565c" }
      hl.SnacksDashboardHeader = { fg = c.cyan, bold = true }
      hl.SnacksDashboardKey = { fg = c.magenta, bold = true }
    end,
  } },
}
