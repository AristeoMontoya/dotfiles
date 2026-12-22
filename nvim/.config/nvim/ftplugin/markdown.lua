-- markdown conventions
vim.opt_local.wrap = true
vim.opt_local.linebreak = true
vim.opt_local.number = false
vim.opt_local.relativenumber = false

-- Move by screen line so wrapped lines are walked one visual row at a time
vim.keymap.set({ "n", "x" }, "j", "v:count == 0 ? 'gj' : 'j'", { buffer = true, expr = true })
vim.keymap.set({ "n", "x" }, "k", "v:count == 0 ? 'gk' : 'k'", { buffer = true, expr = true })

-- Indent wrapped list items to the text after the marker ("- ", "1. ")
vim.opt_local.breakindent = true
vim.opt_local.breakindentopt = "list:-1"
vim.opt_local.formatlistpat = [[^\s*\%(\d\+[\]:.)}\t ]\|[-*+]\s\)\s*]]

-- Required for obsidian rendering
vim.opt_local.conceallevel = 2
