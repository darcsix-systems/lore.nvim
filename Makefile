NVIM ?= nvim

.PHONY: test integration lint adr trace check
test:
	timeout -k 10 300 $(NVIM) --headless --noplugin -u tests/minimal_init.lua -c "lua MiniTest.run()" </dev/null

# Against a real lore (not in CI: it needs lore installed). LORE_NVIM_LORE is the lore launcher, default `lore` on PATH.
integration:
	LORE_TESTS=integration LORE_REQUIRE_INTEGRATION=1 timeout -k 10 300 $(NVIM) --headless --noplugin -u tests/minimal_init.lua -c "lua MiniTest.run()" </dev/null

lint:
	@command -v stylua >/dev/null && stylua --check lua plugin tests lsp || echo "stylua not installed, skipped"
	@command -v luacheck >/dev/null && luacheck lua plugin tests lsp || echo "luacheck not installed, skipped"

adr:
	python3 tools/adr/scripts/adr.py check --immutable

trace:
	python3 tools/traceability/check_traceability.py

check: adr trace test
