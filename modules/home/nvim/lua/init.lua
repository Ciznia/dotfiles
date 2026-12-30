-- No plugin here needs luarocks, and lazy.nvim can't bootstrap it without a
-- python on PATH: nvim-treesitter's build would fail at every start.
require("lazy").setup("lazy_plugins", { rocks = { enabled = false } })
vim.diagnostic.config({ virtual_text = false })
