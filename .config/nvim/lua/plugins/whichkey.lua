vim.pack.add({ "https://github.com/folke/which-key.nvim" })
require("which-key").setup({
  -- Delay between pressing a key and opening which-key (milliseconds)
  delay = 0,
  icons = { mappings = vim.g.have_nerd_font },
  -- Document existing key chains
  spec = {
    { "<leader>s", group = "[S]earch", mode = { "n", "x" } },
    { "<leader>t", group = "[T]oggle" },
    { "<leader>h", group = "Git [H]unk", mode = { "n", "x" } }, -- Enable gitsigns recommended keymaps first
    { "<leader>g", group = "[G]it" },
    { "g", group = "LSP Actions", mode = { "n" } },
  },
})
