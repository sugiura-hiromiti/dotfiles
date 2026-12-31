local symbols = require 'my_lua_api.symbols'

return {
	-- NOTE: ライブラリ
	'kkharji/sqlite.lua',
	{ 'echasnovski/mini.nvim', version = false },
	'nvim-lua/plenary.nvim',
	'MunifTanjim/nui.nvim',
	'nvim-tree/nvim-web-devicons',

	-- NOTE: 見た目
	{ 'nvim-zh/colorful-winsep.nvim', config = true, event = { 'WinLeave' } },
	{ 'OXY2DEV/helpview.nvim', lazy = false },
	'chrisgrieser/nvim-spider',
	{
		'catppuccin/nvim',
		name = 'catppuccin',
		config = function()
			require('catppuccin').setup {
				transparent_background = true,
				term_colors = true,
				background = { dark = 'frappe' },
				styles = {
					keywords = { 'bold' },
					properties = { 'italic', 'bold' },
				},
			}
			vim.cmd 'colo catppuccin-nvim'
		end,
	},
	-- NOTE: LSP
	{
		'onsails/lspkind.nvim',
		config = function()
			require('lspkind').init {
				symbol_map = symbols,
			}
		end,
	},
	{
		'nvimtools/none-ls.nvim',
		config = function()
			local h = require 'null-ls.helpers'
			local null_ls = require 'null-ls'
			local nufmt_source = {
				name = 'nufmt',
				filetypes = { 'nu' },
				method = null_ls.methods.FORMATTING,
				generator = h.generator_factory {
					command = 'nufmt',
					args = { '$FILENAME' },
					on_output = function(_) end,
				},
			}

			local b = null_ls.builtins
			-- null_ls.register { nufmt_source }
			null_ls.setup {
				sources = {
					b.formatting.stylua,
					b.formatting.ocamlformat,
					b.formatting.sqlfluff.with { extra_args = { '--dialect', 'postgres' } },
					-- nufmt_source,
				},
			}
		end,
	},

	-- NOTE: 便利な機能
	{ 'akinsho/toggleterm.nvim', config = true },
	{ 'mikavilpas/yazi.nvim', event = 'VeryLazy' },
	{ 'willothy/flatten.nvim', opts = { window = { open = 'tab' } }, lazy = false, priority = 1001 },
	{ 'rcarriga/nvim-notify', opts = { background_colour = '#000000' } },
	{
		'folke/noice.nvim',
		event = 'VeryLazy',
		opts = {
			lsp = {
				override = {
					['vim.lsp.util.convert_input_to_markdown_lines'] = true,
					['vim.lsp.util.stylize_markdown'] = true,
					['cmp.entry.get_documentation'] = true,
				},
			},
			presets = { bottom_search = true },
			routes = {
				{
					filter = {
						event = 'msg_show',
						find = 'Unable to find native fzy native lua dep file. Pit)probably need to update submodules!',
					},
					opts = { skip = true },
				},
			},
		},
	},
	{
		'folke/todo-comments.nvim',
		config = true,
	},
	{
		'norcalli/nvim-colorizer.lua',
		config = function() require('colorizer').setup() end,
	},
	'stevearc/dressing.nvim',
	{
		'aaronik/treewalker.nvim',
		opts = {},
	},
	'danilamihailov/beacon.nvim',
	{
		'amitds1997/remote-nvim.nvim',
		config = true,
	},
	-- NOTE: 編集
	{
		'LunarVim/bigfile.nvim',
		lazy = false,
		opts = {
			filesize = 1,
		},
	},
	{
		'windwp/nvim-ts-autotag',
		config = function() require('nvim-ts-autotag').setup {} end,
	},
	{
		'windwp/nvim-autopairs',
		config = function()
			require('nvim-autopairs').setup {
				check_ts = true,
				map_bs = false,
				map_c_h = true,
				enable_check_bracket_line = false,
			}
		end,
	},
	{
		'folke/flash.nvim',
		event = 'VeryLazy',
		opts = {
			modes = {
				search = {
					enabled = true,
				},
				char = {
					keys = { 'f', 'F' },
				},
			},
		},
	},
	{
		'Bekaboo/dropbar.nvim',
		dependencies = { 'nvim-telescope/telescope-fzf-native.nvim' },
	},
}
