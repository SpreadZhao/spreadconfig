local default_gx = vim.fn.maparg("gx", "n", false, true).callback

return function()
	local function decode_uri_path(path)
		return path:gsub("%%(%x%x)", function(hex)
			return string.char(tonumber(hex, 16))
		end)
	end

	local function open_markdown_link_under_cursor()
		local line = vim.api.nvim_get_current_line()
		local col = vim.api.nvim_win_get_cursor(0)[2] + 1

		for start_pos, whole_link, raw_target in line:gmatch("()(!?%[[^%]]*%]%(([^%)]+)%))") do
			local end_pos = start_pos + #whole_link - 1

			if col >= start_pos and col <= end_pos then
				local target = raw_target:match("^%s*<([^>]+)>") or raw_target:match("^%s*([^%s]+)")

				if not target or target == "" then
					break
				end

				local is_url = target:match("^%a[%w+.-]*://")

				if not is_url then
					target = decode_uri_path(target)

					if not target:match("^/") then
						local base = vim.fn.expand("%:p:h")
						target = vim.fn.fnamemodify(base .. "/" .. target, ":p")
					end
				end

				local _, err = vim.ui.open(target)
				if err then
					vim.notify(err, vim.log.levels.ERROR)
				end
				return
			end
		end

		if default_gx then
			default_gx()
		end
	end

	vim.keymap.set("n", "gx", open_markdown_link_under_cursor, {
		buffer = true,
		desc = "Open markdown link relative to current file",
	})
end
