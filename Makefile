# NOVA GROOVE — Fennel → Lua AOT build for Defold
# Usage: make          (build all)
#       make watch    (rebuild on change, requires entr)
#       make clean    (remove generated .lua)

FENNEL    := fennel
SRC_DIR   := src
OUT_DIR   := main

# Defold uses Lua 5.1 / LuaJIT. Tell Fennel to target 5.1 compat.
FNL_FLAGS := --target=5.1

# Map each src/<x>.fnl → main/<x>.lua
SRC_FILES := $(wildcard $(SRC_DIR)/*.fnl)
OUT_FILES := $(patsubst $(SRC_DIR)/%.fnl,$(OUT_DIR)/%.lua,$(SRC_FILES))

.PHONY: all clean watch test

all: $(OUT_FILES)
	@echo "→ Fennel build complete ($(words $(OUT_FILES)) files)"

$(OUT_DIR)/%.lua: $(SRC_DIR)/%.fnl
	@mkdir -p $(OUT_DIR)
	$(FENNEL) $(FNL_FLAGS) --compile $< > $@

clean:
	rm -f $(OUT_DIR)/game.lua $(OUT_DIR)/upgrades.lua $(OUT_DIR)/meta.lua $(OUT_DIR)/main.lua $(OUT_DIR)/hud.lua

watch:
	@which entr >/dev/null 2>&1 || (echo "Install entr: brew install entr" && exit 1)
	@echo "Watching $(SRC_DIR)/*.fnl ..."
	@ls $(SRC_DIR)/*.fnl | entr -c make all

test:
	lua tests/test_game.lua
