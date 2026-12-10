# six-seven.nvim

A 3.6-second pixel-art animation of the 6–7 hand gesture. The palette adapts to the active colorscheme each time the animation opens and preserves its original colors under `miasma`.

Requires Neovim 0.10 or later. RGB color support gives the best result.

## Install with lazy.nvim

Replace `YOUR-GITHUB-USERNAME` with the GitHub username of the account that hosts the repository. Add this specification to your plugin list, or save it as `lua/plugins/six-seven.lua` in an AstroNvim configuration:

```lua
return { "YOUR-GITHUB-USERNAME/six-seven.nvim", lazy = false }
```

Restart Neovim and type `:67` followed by Enter. You can also run `:SixSeven`. Press `Esc` or `q` to close the animation early.

## Install from the archive

Run `:lua print(vim.fn.stdpath("data"))` to find your Neovim data directory. Extract the archive so that the plugin entry point is at:

```text
<data>/site/pack/local/start/six-seven.nvim/plugin/six_seven.lua
```

Restart Neovim.

## Keep Enter or the line-67 jump

If the command line already has an Enter mapping when the plugin loads, the plugin registers only `:SixSeven`. To disable the alias explicitly, set the following before loading the plugin, for example in `init.lua` or in the lazy.nvim spec's `init` function:

```lua
vim.g.six_seven_enable_alias = false
```
