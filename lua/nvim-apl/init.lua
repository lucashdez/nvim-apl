-- apl.lua: APL editing à la gnu-apl-mode (Emacs), backed by GNU APL.
--   .<key>      (insert) APL glyph for <key> (e.g. .w -> ⍵, .r -> ⍴); ".." inserts "."
--   <leader>ak  toggle the keyboard layout (view only)
--   <leader>ai  toggle APL input in the current buffer
--   <leader>ar  toggle the *gnu-apl* REPL window
--   <leader>ae  run line (normal) / selection (visual); result shown as virtual lines
--   <leader>ab  run whole buffer
--   <leader>ay  yank last result to "+    <leader>ap  paste last result as ⍝ comments
--   <leader>ac  clear inline results     <leader>aR  restart the interpreter
-- Run/paste/clear maps live in apl buffers; yank and restart also in the REPL.

local M = {}

M.prefix = '.'

-- { name, glyph, key } — same table as gnu-apl-symbols.el
M.symbols = {
	{ 'diamond', '◊', '`' },
	{ 'diaeresis', '¨', '1' }, { 'i-beam', '⌶', '!' },
	{ 'macron', '¯', '2' }, { 'del-tilde', '⍫', '@' },
	{ 'less-than', '<', '3' }, { 'del-stile', '⍒', '#' },
	{ 'less-than-or-equal-to', '≤', '4' }, { 'delta-stile', '⍋', '$' },
	{ 'equals', '=', '5' }, { 'circle-stile', '⌽', '%' },
	{ 'greater-than-or-equal-to', '≥', '6' }, { 'circle-backslash', '⍉', '^' },
	{ 'greater-than', '>', '7' }, { 'circled-minus', '⊖', '&' },
	{ 'not-equal-to', '≠', '8' }, { 'circle-star', '⍟', '*' },
	{ 'logical-or', '∨', '9' }, { 'down-caret-tilde', '⍱', '(' },
	{ 'logical-and', '∧', '0' }, { 'up-caret-tilde', '⍲', ')' },
	{ 'multiplication-sign', '×', '-' }, { 'exclamation-mark', '!', '_' },
	{ 'division-sign', '÷', '=' }, { 'quad-divide', '⌹', '+' },

	{ 'question-mark', '?', 'q' },
	{ 'omega', '⍵', 'w' }, { 'omega-underbar', '⍹', 'W' },
	{ 'epsilon', '∊', 'e' }, { 'epsilon-underbar', '⍷', 'E' },
	{ 'rho', '⍴', 'r' },
	{ 'tilde', '∼', 't' }, { 'tilde-diaeresis', '⍨', 'T' },
	{ 'uparrow', '↑', 'y' }, { 'yen-sign', '¥', 'Y' },
	{ 'downarrow', '↓', 'u' },
	{ 'iota', '⍳', 'i' }, { 'iota-underbar', '⍸', 'I' },
	{ 'circle', '○', 'o' }, { 'circle-diaeresis', '⍥', 'O' },
	{ 'star-operator', '⋆', 'p' }, { 'star-diaeresis', '⍣', 'P' },
	{ 'leftarrow', '←', '[' }, { 'quote-quad', '⍞', '{' },
	{ 'rightarrow', '→', ']' }, { 'zilde', '⍬', '}' },
	{ 'right-tack', '⊢', '\\' }, { 'left-tack', '⊣', '|' },

	{ 'alpha', '⍺', 'a' }, { 'alpha-underbar', '⍶', 'A' },
	{ 'left-ceiling', '⌈', 's' },
	{ 'left-floor', '⌊', 'd' },
	{ 'underscore', '_', 'f' }, { 'del-tilde', '⍫', 'F' },
	{ 'nabla', '∇', 'g' },
	{ 'increment', '∆', 'h' }, { 'delta-underbar', '⍙', 'H' },
	{ 'ring-operator', '∘', 'j' }, { 'jot-diaeresis', '⍤', 'J' },
	{ 'apostrophe', "'", 'k' }, { 'quad-diamond', '⌺', 'K' },
	{ 'quad', '⎕', 'l' }, { 'squish-quad', '⌷', 'L' },
	{ 'down-tack-jot', '⍎', ';' }, { 'identical-to', '≡', ':' },
	{ 'up-tack-jot', '⍕', "'" }, { 'not-identical-to', '≢', '"' },

	{ 'subset-of', '⊂', 'z' },
	{ 'superset-of', '⊃', 'x' }, { 'greek-letter-chi', 'χ', 'X' },
	{ 'intersection', '∩', 'c' }, { 'left-shoe-stile', '⍧', 'C' },
	{ 'union', '∪', 'v' },
	{ 'up-tack', '⊥', 'b' }, { 'pound-sign', '£', 'B' },
	{ 'down-tack', '⊤', 'n' },
	{ 'divides', '|', 'm' },
	{ 'shoe-jot', '⍝', ',' }, { 'comma-bar', '⍪', '<' },
	{ 'backslash-bar', '⍀', '>' },
	{ 'slash-bar', '⌿', '/' }, { 'quad-colon', '⍠', '?' },
}

M.layout = [[
╔════╦════╦════╦════╦════╦════╦════╦════╦════╦════╦════╦════╦════╦═════════╗
║ ~∇ ║ !∇ ║ @∇ ║ #∇ ║ $∇ ║ %∇ ║ ^∇ ║ &∇ ║ *∇ ║ (∇ ║ )∇ ║ _∇ ║ +∇ ║         ║
║ `∇ ║ 1∇ ║ 2∇ ║ 3∇ ║ 4∇ ║ 5∇ ║ 6∇ ║ 7∇ ║ 8∇ ║ 9∇ ║ 0∇ ║ -∇ ║ =∇ ║ BACKSP  ║
╠════╩══╦═╩══╦═╩══╦═╩══╦═╩══╦═╩══╦═╩══╦═╩══╦═╩══╦═╩══╦═╩══╦═╩══╦═╩══╦══════╣
║       ║ Q∇ ║ W∇ ║ E∇ ║ R∇ ║ T∇ ║ Y∇ ║ U∇ ║ I∇ ║ O∇ ║ P∇ ║ {∇ ║ }∇ ║  |∇  ║
║  TAB  ║ q∇ ║ w∇ ║ e∇ ║ r∇ ║ t∇ ║ y∇ ║ u∇ ║ i∇ ║ o∇ ║ p∇ ║ [∇ ║ ]∇ ║  \∇  ║
╠═══════╩═╦══╩═╦══╩═╦══╩═╦══╩═╦══╩═╦══╩═╦══╩═╦══╩═╦══╩═╦══╩═╦══╩═╦══╩══════╣
║ (CAPS   ║ A∇ ║ S∇ ║ D∇ ║ F∇ ║ G∇ ║ H∇ ║ J∇ ║ K∇ ║ L∇ ║ :∇ ║ "∇ ║         ║
║  LOCK)  ║ a∇ ║ s∇ ║ d∇ ║ f∇ ║ g∇ ║ h∇ ║ j∇ ║ k∇ ║ l∇ ║ ;∇ ║ '∇ ║ RETURN  ║
╠═════════╩═══╦╩═══╦╩═══╦╩═══╦╩═══╦╩═══╦╩═══╦╩═══╦╩═══╦╩═══╦╩═══╦╩═════════╣
║             ║ Z∇ ║ X∇ ║ C∇ ║ V∇ ║ B∇ ║ N∇ ║ M∇ ║ <∇ ║ >∇ ║ ?∇ ║          ║
║  SHIFT      ║ z∇ ║ x∇ ║ c∇ ║ v∇ ║ b∇ ║ n∇ ║ m∇ ║ ,∇ ║ .∇ ║ /∇ ║  SHIFT   ║
╚═════════════╩════╩════╩════╩════╩════╩════╩════╩════╩════╩════╩══════════╝]]

local by_key, by_glyph = {}, {}
for _, s in ipairs(M.symbols) do
	by_key[s[3]] = s
	by_glyph[s[2]] = by_glyph[s[2]] or s
end

local ns = vim.api.nvim_create_namespace 'apl'

---------------------------------------------------------------------------
-- Input: <prefix><key> -> glyph
---------------------------------------------------------------------------

local function read_key()
	vim.api.nvim_echo({ { 'APL ' .. M.prefix, 'Special' } }, false, {})
	local ok, ch = pcall(vim.fn.getcharstr)
	vim.api.nvim_echo({ { '' } }, false, {})
	return ok and ch or nil
end

local function expand()
	local ch = read_key()
	if not ch then return M.prefix end
	if ch == M.prefix then return M.prefix end
	local s = by_key[ch]
	if s then return s[2] end
	-- Unmapped key (space, <Esc>, <CR>, ...): insert the prefix and replay the key.
	return M.prefix .. ch
end

function M.enable(buf)
	buf = buf or vim.api.nvim_get_current_buf()
	vim.keymap.set('i', M.prefix, expand, {
		buffer = buf, expr = true, replace_keycodes = false, desc = 'APL prefix',
	})
	vim.b[buf].apl_input = true
end

function M.disable(buf)
	buf = buf or vim.api.nvim_get_current_buf()
	pcall(vim.keymap.del, 'i', M.prefix, { buffer = buf })
	vim.b[buf].apl_input = false
end

function M.toggle()
	if vim.b.apl_input then
		M.disable()
		vim.notify 'APL input off'
	else
		M.enable()
		vim.notify 'APL input on'
	end
end

---------------------------------------------------------------------------
-- Keyboard layout (view only, never focused)
---------------------------------------------------------------------------

local kb = {}

local function render()
	local lines, marks = {}, {}
	for row, line in ipairs(vim.split(M.layout, '\n')) do
		-- Replace every "<key>∇" with "<key><glyph>" and remember glyph positions.
		local out, i = {}, 1
		while i <= #line do
			local s, e = line:find('∇', i, true)
			if not s then
				table.insert(out, line:sub(i))
				break
			end
			local key = line:sub(s - 1, s - 1)
			table.insert(out, line:sub(i, s - 1))
			local sym = by_key[key]
			local glyph = sym and sym[2] or ' '
			local col = #table.concat(out)
			table.insert(out, glyph)
			if sym then table.insert(marks, { row - 1, col, col + #glyph }) end
			i = e + 1
		end
		lines[row] = table.concat(out)
	end
	return lines, marks
end

function M.show_keyboard()
	if kb.win and vim.api.nvim_win_is_valid(kb.win) then
		vim.api.nvim_win_close(kb.win, true)
		kb.win = nil
		return
	end
	local lines, marks = render()
	if not (kb.buf and vim.api.nvim_buf_is_valid(kb.buf)) then
		kb.buf = vim.api.nvim_create_buf(false, true)
		vim.bo[kb.buf].bufhidden = 'hide'
		vim.api.nvim_buf_set_lines(kb.buf, 0, -1, false, lines)
		vim.bo[kb.buf].modifiable = false
		for _, m in ipairs(marks) do
			vim.api.nvim_buf_set_extmark(kb.buf, ns, m[1], m[2], { end_col = m[3], hl_group = 'AplGlyph' })
		end
	end
	local width = vim.fn.strdisplaywidth(lines[1])
	kb.win = vim.api.nvim_open_win(kb.buf, false, {
		relative = 'editor',
		width = width,
		height = #lines,
		row = vim.o.lines - #lines - 4,
		col = math.max(0, math.floor((vim.o.columns - width) / 2)),
		style = 'minimal',
		border = 'rounded',
		focusable = false,
		zindex = 60,
		title = ' APL keyboard — prefix "' .. M.prefix .. '" ',
		title_pos = 'center',
	})
end

---------------------------------------------------------------------------
-- GNU APL session
---------------------------------------------------------------------------

M.cmd = { 'apl', '-s', '--rawCIN', '--noSV' }
M.max_inline = 30 -- result lines shown inline; the rest only in the REPL

-- Printed with ⍞← so ]BOXING and friends don't format it.
local SENTINEL = '__NVIM_APL_DONE__'
local ns_res = vim.api.nvim_create_namespace 'apl_results'
local sess = { job = nil, queue = {}, current = nil, partial = '' }
local repl = { buf = nil }
local last = nil -- { lines, err, buf, mark }

local function is_error(lines)
	for _, l in ipairs(lines) do
		if l:match '^%u[%u ]* ERROR' then return true end
	end
	return false
end

local function repl_buf()
	if repl.buf and vim.api.nvim_buf_is_valid(repl.buf) then return repl.buf end
	local buf = vim.api.nvim_create_buf(false, true)
	repl.buf = buf
	vim.api.nvim_buf_set_name(buf, '*gnu-apl*')
	vim.bo[buf].buftype = 'prompt'
	vim.bo[buf].bufhidden = 'hide'
	vim.fn.prompt_setprompt(buf, '      ')
	vim.fn.prompt_setcallback(buf, function(text)
		if text:match '%S' then M.send({ text }, { echo = false }) end
	end)
	M.enable(buf)
	M.attach(buf, true)
	return buf
end

local function repl_append(lines)
	local buf = repl_buf()
	local n = vim.api.nvim_buf_line_count(buf)
	vim.api.nvim_buf_set_lines(buf, n - 1, n - 1, false, lines)
	vim.bo[buf].modified = false
	local count = vim.api.nvim_buf_line_count(buf)
	for _, win in ipairs(vim.fn.win_findbuf(buf)) do
		vim.api.nvim_win_set_cursor(win, { count, 0 })
	end
end

local start_next

local function finish(extra)
	local req = sess.current
	sess.current = nil
	if not req then return end
	local out = req.out
	if extra then table.insert(out, extra) end
	while #out > 0 and not out[#out]:match '%S' do table.remove(out) end
	local err = is_error(out)
	if #out > 0 then repl_append(out) end
	if req.on_done then req.on_done(out, err) end
	start_next()
end

local function on_output(_, data)
	data[1] = sess.partial .. data[1]
	sess.partial = table.remove(data)
	for _, line in ipairs(data) do
		line = line:gsub('\r$', '')
		local pre = line:sub(-#SENTINEL) == SENTINEL and line:sub(1, -#SENTINEL - 1)
		if pre then
			-- ⍞ output without a trailing newline ends up on the sentinel's line
			if pre ~= '' and sess.current then table.insert(sess.current.out, pre) end
			finish()
		elseif sess.current then
			table.insert(sess.current.out, line)
		else
			repl_append { line }
		end
	end
end

local function ensure_job()
	if sess.job then return true end
	if vim.fn.executable(M.cmd[1]) == 0 then
		vim.notify('APL: ' .. M.cmd[1] .. ' not found in PATH', vim.log.levels.ERROR)
		return false
	end
	sess.partial = ''
	sess.job = vim.fn.jobstart(M.cmd, {
		on_stdout = on_output,
		on_stderr = on_output,
		on_exit = function()
			sess.job = nil
			sess.queue = {}
			finish '[GNU APL exited]'
		end,
	})
	return sess.job > 0
end

start_next = function()
	if sess.current or #sess.queue == 0 then return end
	if not ensure_job() then
		sess.queue = {}
		return
	end
	local req = table.remove(sess.queue, 1)
	sess.current = req
	if req.echo ~= false then
		repl_append(vim.tbl_map(function(l) return '      ' .. l end, req.lines))
	end
	vim.fn.chansend(sess.job, table.concat(req.lines, '\n') .. "\n⍞←'" .. SENTINEL .. "'\n")
end

--- Send lines to GNU APL. opts: { echo = bool, on_done = fn(out, err) }
function M.send(lines, opts)
	-- An unclosed ∇ definition would swallow the sentinel and hang the queue.
	local dels = 0
	for _, l in ipairs(lines) do
		if l:match '^%s*∇' then dels = dels + 1 end
	end
	if dels % 2 == 1 then
		vim.notify('APL: unbalanced ∇ in the code sent, not executed', vim.log.levels.WARN)
		return
	end
	opts = opts or {}
	table.insert(sess.queue, { lines = lines, out = {}, echo = opts.echo, on_done = opts.on_done })
	start_next()
end

function M.restart()
	if sess.job then vim.fn.jobstop(sess.job) end
	sess.job, sess.queue, sess.current = nil, {}, nil
	if repl.buf and vim.api.nvim_buf_is_valid(repl.buf) then
		vim.api.nvim_buf_set_lines(repl.buf, 0, -1, false, { '' })
		vim.bo[repl.buf].modified = false
	end
	ensure_job()
end

---------------------------------------------------------------------------
-- Running code from a buffer, inline results
---------------------------------------------------------------------------

local function show_inline(buf, row, out, err)
	vim.api.nvim_buf_clear_namespace(buf, ns_res, row, row + 1)
	local hl = err and 'AplError' or 'AplResult'
	local opts = {}
	if #out == 0 then
		opts.virt_text = { { '  ✓', hl } }
	else
		local vl = {}
		for i, l in ipairs(out) do
			if i > M.max_inline then
				table.insert(vl, { { ('  … %d more lines in *gnu-apl*'):format(#out - M.max_inline), 'Comment' } })
				break
			end
			table.insert(vl, { { (i == 1 and '→ ' or '  ') .. l, hl } })
		end
		opts.virt_lines = vl
	end
	return vim.api.nvim_buf_set_extmark(buf, ns_res, row, 0, opts)
end

local function run_range(buf, s, e)
	local lines = vim.api.nvim_buf_get_lines(buf, s, e + 1, false)
	if not table.concat(lines):match '%S' then return end
	M.send(lines, {
		on_done = function(out, err)
			if not vim.api.nvim_buf_is_valid(buf) then return end
			local row = math.min(e, vim.api.nvim_buf_line_count(buf) - 1)
			local mark = show_inline(buf, row, out, err)
			last = { lines = out, err = err, buf = buf, mark = mark }
		end,
	})
end

function M.run_line()
	local row = vim.api.nvim_win_get_cursor(0)[1] - 1
	run_range(vim.api.nvim_get_current_buf(), row, row)
end

function M.run_selection()
	local a, b = vim.fn.line 'v' - 1, vim.fn.line '.' - 1
	vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes('<Esc>', true, false, true), 'nx', false)
	run_range(vim.api.nvim_get_current_buf(), math.min(a, b), math.max(a, b))
end

function M.run_buffer()
	local buf = vim.api.nvim_get_current_buf()
	run_range(buf, 0, vim.api.nvim_buf_line_count(buf) - 1)
end

function M.clear()
	vim.api.nvim_buf_clear_namespace(0, ns_res, 0, -1)
end

local function last_or_warn()
	if not last or #last.lines == 0 then
		vim.notify('APL: no result yet', vim.log.levels.WARN)
		return nil
	end
	return last
end

function M.yank_result()
	local r = last_or_warn()
	if not r then return end
	local text = table.concat(r.lines, '\n')
	vim.fn.setreg('+', text, 'l')
	vim.fn.setreg('"', text, 'l')
	vim.notify(('APL: %d result line(s) yanked'):format(#r.lines))
end

function M.paste_result()
	local r = last_or_warn()
	if not r then return end
	local buf = vim.api.nvim_get_current_buf()
	local row = vim.api.nvim_win_get_cursor(0)[1] - 1
	if r.buf == buf then
		local pos = vim.api.nvim_buf_get_extmark_by_id(buf, ns_res, r.mark, {})
		if pos[1] then
			row = pos[1]
			vim.api.nvim_buf_del_extmark(buf, ns_res, r.mark)
		end
	end
	local lines = vim.tbl_map(function(l) return '⍝ ' .. l end, r.lines)
	vim.api.nvim_buf_set_lines(buf, row + 1, row + 1, false, lines)
end

---------------------------------------------------------------------------
-- REPL window
---------------------------------------------------------------------------

function M.toggle_repl()
	local buf = repl_buf()
	local wins = vim.fn.win_findbuf(buf)
	for _, w in ipairs(wins) do
		if vim.api.nvim_win_get_tabpage(w) == vim.api.nvim_get_current_tabpage() then
			return vim.api.nvim_win_close(w, false)
		end
	end
	ensure_job()
	vim.cmd 'botright 12split'
	vim.api.nvim_win_set_buf(0, buf)
	vim.wo.number = false
	vim.cmd 'startinsert'
end

---------------------------------------------------------------------------

function M.attach(buf, is_repl)
	-- C-style reindent (global `cindent`) fires on ] } : and eats leading
	-- spaces, which in the REPL destroys the prompt.
	for _, o in ipairs { 'cindent', 'smartindent', 'autoindent' } do vim.bo[buf][o] = false end
	vim.bo[buf].indentexpr = ''
	local function map(mode, lhs, fn, desc)
		vim.keymap.set(mode, lhs, fn, { buffer = buf, silent = true, desc = desc })
	end
	if not is_repl then
		map('n', '<leader>ae', M.run_line, 'APL run line')
		map('x', '<leader>ae', M.run_selection, 'APL run selection')
		map('n', '<leader>ab', M.run_buffer, 'APL run buffer')
		map('n', '<leader>ac', M.clear, 'APL clear results')
		map('n', '<leader>ap', M.paste_result, 'APL paste result as comments')
	end
	map('n', '<leader>ay', M.yank_result, 'APL yank result')
	map('n', '<leader>aR', M.restart, 'APL restart interpreter')
end

function M.setup(opts)
	opts = opts or {}
	M.prefix = opts.prefix or M.prefix
	M.cmd = opts.cmd or M.cmd

	vim.api.nvim_set_hl(0, 'AplGlyph', { link = 'Special', default = true })
	vim.api.nvim_set_hl(0, 'AplResult', { link = 'Comment', default = true })
	vim.api.nvim_set_hl(0, 'AplError', { link = 'DiagnosticError', default = true })

	vim.filetype.add { extension = { apl = 'apl', apls = 'apl', dyalog = 'apl', aplf = 'apl' } }

	local group = vim.api.nvim_create_augroup('apl', { clear = true })
	vim.api.nvim_create_autocmd('FileType', {
		pattern = 'apl',
		group = group,
		callback = function(ev)
			M.enable(ev.buf)
			M.attach(ev.buf, false)
		end,
	})
	vim.api.nvim_create_autocmd('VimLeavePre', {
		group = group,
		callback = function()
			if sess.job then vim.fn.jobstop(sess.job) end
		end,
	})

	vim.api.nvim_create_user_command('AplKeyboard', M.show_keyboard, {})
	vim.api.nvim_create_user_command('AplToggle', M.toggle, {})
	vim.api.nvim_create_user_command('AplRepl', M.toggle_repl, {})
	vim.api.nvim_create_user_command('AplRestart', M.restart, {})
	vim.keymap.set('n', '<leader>ak', M.show_keyboard, { desc = 'APL keyboard' })
	vim.keymap.set('n', '<leader>ai', M.toggle, { desc = 'APL input toggle' })
	vim.keymap.set('n', '<leader>ar', M.toggle_repl, { desc = 'APL REPL' })
end

M.setup()

return M
