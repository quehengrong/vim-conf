return {
  { 'carlos-algms/agentic.nvim', opts = function()
    local settings = vim.g.neo_settings or {}
    return { provider = settings.agent_provider or 'codex-acp',
      acp_configs = { session_cwd = function() return require('config.root').get() end },
      acp_providers = settings.acp_providers or {}, windows = { position = 'right', width = '40%' } }
  end, keys = {
    { '<leader>aa', function() require('config.agent').terminal('codex') end, desc = 'Toggle Codex CLI (right pane)' },
    { '<leader>aA', function() require('config.agent').call('toggle') end, desc = 'Toggle ACP agent pane' },
    { '<leader>as', function() require('config.cli').send_selection('codex') end, mode = 'x', desc = 'Paste selection into Codex CLI draft' },
    { '<leader>aS', function() require('config.cli').send_selection('pi') end, mode = 'x', desc = 'Paste selection into Pi CLI draft' },
    { '<leader>av', function() require('config.agent').call('add_selection') end, mode = 'x', desc = 'Add selection to ACP agent pane' },
    { '<leader>af', function() require('config.agent').call('add_file') end, desc = 'Add file to agent' },
    { '<leader>aP', function() require('config.agent').call('new_session_with_provider') end, desc = 'Choose agent (new session)' },
    { '<leader>an', function() require('config.agent').call('new_session') end, desc = 'New agent session' },
    { '<leader>ar', function() require('config.agent').call('restore_session') end, desc = 'Restore agent session' },
    { '<leader>al', function() require('config.agent').call('select_session') end, desc = 'Select project agent session' },
    { '<leader>ax', function() require('agentic').stop_generation() end, desc = 'Cancel agent generation' },
    { '<leader>ap', function() require('config.agent').terminal('pi') end, desc = 'Toggle Pi CLI (right pane)' },
    { '<leader>ao', function() require('config.agent').terminal('codex') end, desc = 'Codex CLI fallback' },
    { '<M-p>', function() require('config.agent').terminal('pi') end, mode = { 'n', 't' }, desc = 'Toggle Pi CLI (right pane)' },
    { '<M-o>', function() require('config.agent').terminal('codex') end, mode = { 'n', 't' }, desc = 'Toggle Codex CLI (right pane)' },
  } },
}
