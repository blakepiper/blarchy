return {
  colorscheme = "tokyonight-day",
  plugin = { "folke/tokyonight.nvim", opts = {
    style = "day",
    light_style = "day",
    transparent = false,
    on_colors = function(c)
      c.bg, c.bg_dark, c.bg_highlight = "#f0eee6", "#e2e1d4", "#e4e2d6"
      c.fg, c.fg_dark, c.comment = "#252621", "#454833", "#6b6b54"
      c.blue, c.green, c.cyan = "#405761", "#485627", "#305851"
      c.red, c.magenta, c.yellow = "#843f30", "#704553", "#805921"
      c.bg_visual, c.border = "#cfceb2", "#595c44"
    end,
    on_highlights = function(hl, c)
      hl.SnacksDashboardHeader = { fg = c.green, bold = true }
      hl.StatusLine = { fg = c.bg, bg = c.border }
      hl.WinSeparator = { fg = c.border }
    end,
  } },
}
