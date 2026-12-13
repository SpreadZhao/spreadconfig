return {
	direction_priority = function()
		local ctx = require("blink.cmp").get_context()
		local item = require("blink.cmp").get_selected_item()
		if ctx == nil or item == nil then
			return { "s", "n" }
		end

		local item_text = item.textEdit ~= nil and item.textEdit.newText or item.insertText or item.label
		local is_multi_line = item_text:find("\n") ~= nil

		-- Keep the upward direction until the menu reopens.
		if is_multi_line or vim.g.blink_cmp_upwards_ctx_id == ctx.id then
			vim.g.blink_cmp_upwards_ctx_id = ctx.id
			return { "n", "s" }
		end
		return { "s", "n" }
	end,
	columns = function()
		return {
			{ "label" },
			{ "kind_icon", "kind", gap = 1 },
			{ "source_name", gap = 1 },
		}
	end,
	kind_icon = function(ctx)
		local icon = ctx.kind_icon
		if ctx.source_name == "Path" then
			local dev_icon, _ = require("nvim-web-devicons").get_icon(ctx.label)
			if dev_icon then
				icon = dev_icon
			end
		end

		return icon .. ctx.icon_gap
	end,
	kind_highlight = function(ctx)
		local hl = ctx.kind_hl
		if ctx.source_name == "Path" then
			local dev_icon, dev_hl = require("nvim-web-devicons").get_icon(ctx.label)
			if dev_icon then
				hl = dev_hl
			end
		end
		return hl
	end,
	sources = function()
		local success, node = pcall(vim.treesitter.get_node)
		if success and node and vim.tbl_contains({ "comment", "line_comment", "block_comment" }, node:type()) then
			return { "buffer" }
		elseif vim.bo.filetype == "lua" then
			return { "lsp", "path", "buffer" }
		else
			return { "lsp", "path", "snippets", "buffer" }
		end
	end,
}
