return {
  { 'windwp/nvim-autopairs', event = 'InsertEnter', opts = {} },
  { 'christoomey/vim-tmux-navigator', lazy = false, init = function()
    vim.g.tmux_navigator_no_mappings = 1
  end },
}
