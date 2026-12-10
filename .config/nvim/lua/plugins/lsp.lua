local function gh(repo) return "https://github.com/" .. repo end

-- [[ LSP Configuration ]]
vim.pack.add({ gh("j-hui/fidget.nvim") })
require("fidget").setup({})

-- Remove built-in global gr* mappings so buffer-local `gr` fires without timeoutlen delay
pcall(vim.keymap.del, "n", { "grn", "gra", "grr", "gri", "grt", "grx" })
pcall(vim.keymap.del, "x", "gra")

vim.api.nvim_create_autocmd("LspAttach", {
  group = vim.api.nvim_create_augroup("x-lsp-attach", { clear = true }),
  callback = function(e)
    vim.keymap.set("n", "gd", function() vim.lsp.buf.definition() end, { buf = e.buf, desc = "Definition" })
    vim.keymap.set("n", "gI", vim.lsp.buf.implementation, { buf = e.buf, desc = "Implementation" })
    vim.keymap.set("n", "gt", vim.lsp.buf.type_definition, { buf = e.buf, desc = "Type definition" })
    vim.keymap.set("n", "gr", function() vim.lsp.buf.references() end, { buf = e.buf, desc = "References" })
    vim.keymap.set("n", "K", function() vim.lsp.buf.hover() end, { buf = e.buf, desc = "Hover documentation" })
    vim.keymap.set("n", "<C-.>", function() vim.lsp.buf.code_action() end, { buf = e.buf, desc = "Code action" })
    vim.keymap.set("i", "<C-.>", function() vim.lsp.buf.code_action() end, { buf = e.buf, desc = "Code action" })
    vim.keymap.set({ "n", "x" }, "<leader>ca", function() vim.lsp.buf.code_action() end, { buf = e.buf, desc = "Code action" })
    vim.keymap.set("n", "<leader>q", function() vim.diagnostic.setloclist() end, { buf = e.buf, desc = "Diagnostics location list" })
    vim.keymap.set("n", "<leader>e", function() vim.diagnostic.open_float({ focusable = true }) end, { buf = e.buf, desc = "Line diagnostics" })
    vim.keymap.set("n", "<leader>r", function() vim.lsp.buf.rename() end, { buf = e.buf, desc = "Rename symbol" })
    vim.keymap.set("n", "gD", vim.lsp.buf.declaration, { buf = e.buf, desc = "Declaration" })
    vim.keymap.set("i", "<C-p>", function() vim.lsp.buf.signature_help() end, { buf = e.buf, desc = "Signature help" })

    -- The following two autocommands are used to highlight references of the
    -- word under your cursor when your cursor rests there for a little while.
    --    See `:help CursorHold` for information about when this is executed
    --
    -- When you move your cursor, the highlights will be cleared (the second autocommand).
    local client = vim.lsp.get_client_by_id(e.data.client_id)
    if client and client:supports_method("textDocument/documentHighlight", e.buf) then
      local highlight_augroup = vim.api.nvim_create_augroup("x-lsp-highlight", { clear = false })
      vim.api.nvim_clear_autocmds({ group = highlight_augroup, buf = e.buf })
      vim.api.nvim_create_autocmd({ "CursorHold", "CursorHoldI" }, {
        buf = e.buf,
        group = highlight_augroup,
        callback = vim.lsp.buf.document_highlight,
      })

      vim.api.nvim_create_autocmd({ "CursorMoved", "CursorMovedI" }, {
        buf = e.buf,
        group = highlight_augroup,
        callback = vim.lsp.buf.clear_references,
      })

      local detach_augroup = vim.api.nvim_create_augroup("x-lsp-detach", { clear = false })
      vim.api.nvim_clear_autocmds({ group = detach_augroup, buf = e.buf })
      vim.api.nvim_create_autocmd("LspDetach", {
        buf = e.buf,
        group = detach_augroup,
        callback = function(event2)
          for _, other in ipairs(vim.lsp.get_clients({ bufnr = event2.buf })) do
            if other.id ~= event2.data.client_id and other:supports_method("textDocument/documentHighlight", event2.buf) then return end
          end
          vim.lsp.buf.clear_references()
          vim.api.nvim_clear_autocmds({ group = highlight_augroup, buf = event2.buf })
        end,
      })
    end
  end,
})

-- Enable the following language servers
--  Feel free to add/remove any LSPs that you want here. They will automatically be installed.
--  See `:help lsp-config` for information about keys and how to configure
---@type table<string, vim.lsp.Config>
local servers = {
  omnisharp = {},
  rust_analyzer = {},
  --
  -- Some languages (like rust) have entire language plugins that can be useful:
  --    https://github.com/mrcjkb/rustaceanvim
  --
  -- But for many setups, the LSP (`rust_analyzer`) will work just fine

  stylua = {}, -- Used to format Lua code

  -- Special Lua Config, as recommended by neovim help docs
  lua_ls = {
    on_init = function(client)
      client.server_capabilities.documentFormattingProvider = false -- Disable formatting (formatting is done by stylua)

      if client.workspace_folders then
        local path = client.workspace_folders[1].name
        if path ~= vim.fn.stdpath("config") and (vim.uv.fs_stat(path .. "/.luarc.json") or vim.uv.fs_stat(path .. "/.luarc.jsonc")) then return end
      end

      local current_settings = client.config.settings --[[@as lspconfig.settings.lua_ls]]
      client.config.settings.Lua = vim.tbl_deep_extend("force", current_settings.Lua, {
        runtime = {
          version = "LuaJIT",
          path = { "lua/?.lua", "lua/?/init.lua" },
        },
        workspace = {
          checkThirdParty = false,
          -- NOTE: this is a lot slower and will cause issues when working on your own configuration.
          --  See https://github.com/neovim/nvim-lspconfig/issues/3189
          library = vim.api.nvim_get_runtime_file("", true),
        },
      })
    end,
    ---@type lspconfig.settings.lua_ls
    settings = {
      Lua = {
        format = { enable = false }, -- Disable formatting (formatting is done by stylua)
      },
    },
  },
}

vim.pack.add({
  gh("neovim/nvim-lspconfig"),
  gh("mason-org/mason.nvim"),
  gh("mason-org/mason-lspconfig.nvim"),
  gh("WhoIsSethDaniel/mason-tool-installer.nvim"),
})

-- Automatically install LSPs and related tools to stdpath for Neovim
require("mason").setup({})

-- Translates between nvim-lspconfig server names and mason.nvim package names (e.g. lua_ls <-> lua-language-server)
require("mason-lspconfig").setup({
  automatic_enable = false, -- Change this to true if you want to automatically enable servers that are installed manually (e.g. via :Mason / :MasonInstall)
})

-- Ensure the servers and tools above are installed
--
-- To check the current status of installed tools and/or manually install
-- other tools, you can run
--    :Mason
--
-- You can press `g?` for help in this menu.
local ensure_installed = vim.tbl_keys(servers or {})
vim.list_extend(ensure_installed, {
  "ruff",
})
require("mason-tool-installer").setup({ ensure_installed = ensure_installed })

for name, server in pairs(servers) do
  vim.lsp.config(name, server)
  vim.lsp.enable(name)
end
