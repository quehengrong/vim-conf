-- Fixed revisions keep the downloadable themes reproducible across machines.
return {
  { id = 'tokyonight', label = 'TokyoNight', repo = 'folke/tokyonight.nvim', plugin = 'tokyonight.nvim',
    scheme = 'tokyonight-night', commit = '590951094a8f0b422b17c45788500fd719de86aa' },
  { id = 'gruvbox', label = 'Gruvbox', repo = 'ellisonleao/gruvbox.nvim', plugin = 'gruvbox.nvim',
    scheme = 'gruvbox', commit = '48262cda6a8a921b159c8ec3e21b48ccd870b7b2' },
  { id = 'kanagawa', label = 'Kanagawa', repo = 'rebelot/kanagawa.nvim', plugin = 'kanagawa.nvim',
    scheme = 'kanagawa-wave', commit = 'bb85e4bfc8d89b0e62c8fa53ccdd13d12e2f77b3' },
  { id = 'rose-pine', label = 'Rosé Pine', repo = 'rose-pine/neovim', plugin = 'rose-pine',
    scheme = 'rose-pine-main', commit = 'ff483051a47e27d84bdef47703538df1ed9f4a47' },
  { id = 'monokai-pro', label = 'Monokai Pro', repo = 'loctvl842/monokai-pro.nvim', plugin = 'monokai-pro.nvim',
    scheme = 'monokai-pro', background = 'dark', opts = { filter = 'pro', devicons = false },
    commit = 'a68e38b8e55d69a215d0f02598900a79c356da9d' },
  { id = 'solarized-light', label = 'Solarized Light', repo = 'maxmx03/solarized.nvim', plugin = 'solarized.nvim',
    scheme = 'solarized-light', background = 'light', opts = { palette = 'solarized' },
    commit = 'a8085e29883ddcfb39bd46197eb32ef00df05368' },
}
