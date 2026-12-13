NVIM ?= nvim

.PHONY: test lint adr trace check
test:
	timeout -k 10 300 $(NVIM) --headless --noplugin -u tests/minimal_init.lua -c "lua MiniTest.run()" </dev/null

lint:
	@command -v stylua >/dev/null && stylua --check lua plugin tests || echo "stylua not installed, skipped"
	@command -v luacheck >/dev/null && luacheck lua plugin tests || echo "luacheck not installed, skipped"

adr:
	python3 tools/adr/scripts/adr.py check --immutable

trace:
	python3 tools/traceability/check_traceability.py

check: adr trace test
