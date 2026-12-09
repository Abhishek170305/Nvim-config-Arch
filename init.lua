require("vim._core.ui2").enable({})

require("options")
require("keymaps")
require("commands")
require("pack")
require("treesitter")
require("lsp")

-- Optional productivity modules (finder, terminal, Git, formatting, sessions, etc.).
require("productivity").setup()

vim.cmd.colorscheme("moonfly")
