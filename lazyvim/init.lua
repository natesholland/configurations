-- Keep file paths relative to the directory Neovim was launched from.
vim.g.lazyvim_startup_cwd = vim.fn.getcwd()

-- bootstrap lazy.nvim, LazyVim and your plugins
require("config.lazy")
