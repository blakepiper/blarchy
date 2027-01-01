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
    { "LazyVim/LazyVim", import = "lazyvim.plugins", opts = { colorscheme = require("appearance").colorscheme } },
    require("appearance").plugin,
    { "folke/snacks.nvim", opts = {
      dashboard = {
        width = 60,
        preset = { header = vim.o.columns >= 69 and logo or "blarchy" },
      },
    } },
  },
})
