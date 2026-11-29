local M = {}
function M.plugins(highlight)
  return {
    { 'nvim-treesitter/nvim-treesitter', branch = 'main', lazy = false,
      config = function()
        require('nvim-treesitter').setup({})
        if highlight then
          vim.api.nvim_create_autocmd('FileType', { callback = function(ev)
            if vim.bo[ev.buf].buftype == '' and not vim.b[ev.buf].neo_bigfile then
              pcall(vim.treesitter.start, ev.buf)
            end
          end })
        end
        vim.api.nvim_create_user_command('NeoParsersInstall', function()
          require('nvim-treesitter').install({ 'c', 'cpp', 'python', 'lua', 'json', 'javascript', 'typescript', 'tsx', 'vim', 'vimdoc', 'bash', 'markdown', 'markdown_inline' })
        end, { desc = 'Explicitly install the supported parsers' })
      end,
    },
    { 'nvim-treesitter/nvim-treesitter-textobjects', branch = 'main', lazy = false,
      config = function()
        require('nvim-treesitter-textobjects').setup({ select = { lookahead = true }, move = { set_jumps = not vim.g.vscode } })
        require('config.structure_keymaps').setup()
      end,
    },
  }
end
return M
