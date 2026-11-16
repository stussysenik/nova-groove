# NOVA GROOVE — Fennel → Lua AOT build for Defold
# Usage: make          (build all)
#       make watch    (rebuild on change, requires entr)
#       make clean    (remove generated .lua)

FENNEL    := fennel
SRC_DIR   := fnl
OUT_DIR   := main

SRC_FILES := $(wildcard $(SRC_DIR)/*.fnl)
OUT_FILES := $(patsubst $(SRC_DIR)/%.fnl,$(OUT_DIR)/%.lua,$(SRC_FILES))

.PHONY: all clean watch test

all: $(OUT_FILES)
	@echo "→ Fennel build complete ($(words $(OUT_FILES)) files)"

$(OUT_DIR)/%.lua: $(SRC_DIR)/%.fnl
	@mkdir -p $(OUT_DIR)
	$(FENNEL) --compile $< > $@

clean:
	rm -f $(OUT_DIR)/game.lua $(OUT_DIR)/upgrades.lua $(OUT_DIR)/meta.lua

watch:
	@which entr >/dev/null 2>&1 || (echo "Install entr: brew install entr" && exit 1)
	@echo "Watching $(SRC_DIR)/*.fnl ..."
	@ls $(SRC_DIR)/*.fnl | entr -c make all

test:
	lua tests/test_game.lua
