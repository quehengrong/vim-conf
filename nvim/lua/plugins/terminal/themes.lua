local specs = {}
for _, theme in ipairs(require('config.theme_catalog')) do
  specs[#specs + 1] = {
    theme.repo, name = theme.plugin, commit = theme.commit, lazy = true, opts = theme.opts,
  }
end
return specs
