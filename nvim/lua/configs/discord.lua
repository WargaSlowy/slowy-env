-- The setup config table shows all available config options with their default values:
require("cord").setup({
  -- General options
  display = {
    view = 'full',
    theme = 'minecraft', -- 'default', 'atom', 'catppuccin', 'minecraft', 'void', 'classic'
    flavor = 'accent',     -- 'dark', 'light', 'accent'
  },
  buttons = {
    {
      label = 'View Repository',
      url = 'https://slowy-portofolio-website.vercel.app/',
    },
  }, -- Format string rendered when in terminal mode.
})
