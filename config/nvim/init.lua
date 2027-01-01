local path = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.uv.fs_stat(path) then
  local output = vim.fn.system({
    "git", "clone", "--filter=blob:none", "--branch=stable",
    "https://github.com/folke/lazy.nvim.git", path,
  })
  if vim.v.shell_error ~= 0 then
    vim.notify("Could not install lazy.nvim\n" .. output, vim.log.levels.ERROR)
    return
  end
end
vim.opt.rtp:prepend(path)

-- Each half block represents one 15px square in the README's logo.svg.
local logo = table.concat({
  "██████▄  ███      ▄███████   ▄███████  ▄███████   ▄█   █▄    ▄█   █▄ ",
  "███  ███ ███     ███   ███  ███   ███ ███   ███  ███   ███  ███   ███",
  "███  ███ ███     ███   ███  ███   ███ ███   █▀   ███   ███  ███   ███",
  "██████▀  ███    ▄███▄▄▄███ ▄███▄▄▄██▀ ███       ▄███▄▄▄███▄ ███▄▄▄███",
  "███▀▀▀█▄ ███    ▀███▀▀▀███ ▀███▀▀▀▀   ███      ▀▀███▀▀▀███  ▀▀▀▀▀▀███",
  "███   ██ ███     ███   ███ ██████████ ███   █▄   ███   ███  ▄██   ███",
  "███   ██ ███     ███   ███  ███   ███ ███   ███  ███   ███  ███   ███",
  "██████▀  ███████ ███   █▀   ███   ███ ███████▀   ███   █▀    ▀█████▀ ",
  "                            ███   █▀                                 ",
}, "\n")

require("lazy").setup({
  spec = {
    { "LazyVim/LazyVim", import = "lazyvim.plugins", opts = { colorscheme = "tokyonight" } },
    { "folke/tokyonight.nvim", opts = {
      style = "night",
      transparent = true,
      styles = { sidebars = "transparent", floats = "transparent" },
      on_colors = function(c)
        -- Liquid Glass shares Ghostty's blurred background with btop.
        c.fg, c.cyan, c.blue = "#eaf6ff", "#81f4ec", "#89caff"
        c.green, c.magenta, c.red = "#95f4cd", "#c6acff", "#ff91a5"
        c.comment, c.bg_visual = "#93aaba", "#34516b"
      end,
      on_highlights = function(hl, c)
        hl.StatusLine.bg = nil
        hl.StatusLineNC.bg = nil
        hl.FloatBorder = { fg = c.blue }
        hl.WinSeparator = { fg = "#709ab5" }
        hl.SnacksDashboardHeader = { fg = c.cyan, bold = true }
        hl.SnacksDashboardKey = { fg = c.magenta, bold = true }
      end,
    } },
    { "folke/snacks.nvim", opts = {
      dashboard = {
        width = 60,
        preset = { header = vim.o.columns >= 69 and logo or "blarchy" },
      },
    } },
  },
})
