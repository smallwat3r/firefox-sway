SRC_DIR     := $(dir $(abspath $(lastword $(MAKEFILE_LIST))))
EXT_DIR     := $(SRC_DIR)extensions/tabs-to-windows
EXT_ID      := {ad9d4d3f-e4f3-4736-9dee-a3be62270429}
AMO_SLUG    := 6164e14e709b4ee5a368
BIN_DIR     := $(HOME)/.local/bin

# Sites that keep their own fonts, subdomains included, separated by
# spaces. An environment variable of the same name replaces the list.
FONT_EXCLUDE ?= smallwat3r.com

# The list as a regexp in a CSS string: a.com b.org is a\\.com|b\\.org,
# with each backslash doubled again for sed.
empty :=
space := $(empty) $(empty)
FONT_EXCLUDE_RE := $(subst $(space),|,$(subst .,\\\\.,$(strip \
  $(FONT_EXCLUDE))))

# The default profile, found as the launchers find it. The path can hold
# spaces (macOS), keep it quoted in the recipes.
PROFILE_DIR := $(shell bash -c '. "$$0" && ff_profile_dir' \
  "$(SRC_DIR)scripts/ff-launcher-lib.sh" 2>/dev/null)

.PHONY: install uninstall sign

install:
	@[ -d "$(PROFILE_DIR)" ] || \
	  { echo "No default profile found" >&2; exit 1; }
	@! printf '%s' '$(FONT_EXCLUDE)' | grep -q '[^a-z0-9. -]' || \
	  { echo "FONT_EXCLUDE takes lowercase domains separated by" \
	    "spaces, such as example.com" >&2; exit 1; }
	mkdir -p "$(PROFILE_DIR)/chrome"
	ln -sfv "$(SRC_DIR)chrome/userChrome.css" \
	  "$(PROFILE_DIR)/chrome/userChrome.css"
	@# Not a link, and remove the one of an earlier install, or this
	@# would write through it.
	rm -f "$(PROFILE_DIR)/chrome/userContent.css"
	sed 's/@FONT_EXCLUDE@/$(FONT_EXCLUDE_RE)/' \
	  "$(SRC_DIR)chrome/userContent.css" \
	  > "$(PROFILE_DIR)/chrome/userContent.css"
	ln -sfv "$(SRC_DIR)user.js" "$(PROFILE_DIR)/user.js"
	@mkdir -p "$(PROFILE_DIR)/extensions"
	@if [ -n "$$WEB_EXT_API_KEY" ] && \
	    [ -n "$$WEB_EXT_API_SECRET" ]; then \
	  python3 "$(SRC_DIR)scripts/fetch-amo-xpi.py" \
	    "$(AMO_SLUG)" \
	    "$(PROFILE_DIR)/extensions/$(EXT_ID).xpi"; \
	else \
	  echo ""; \
	  echo "Set WEB_EXT_API_KEY and" \
	    "WEB_EXT_API_SECRET to install the" \
	    "extension from AMO."; \
	fi
	mkdir -p "$(BIN_DIR)"
	ln -sfv "$(SRC_DIR)scripts/ff-launcher-bookmarks" \
	  "$(BIN_DIR)/ff-launcher-bookmarks"
	ln -sfv "$(SRC_DIR)scripts/ff-launcher-history" \
	  "$(BIN_DIR)/ff-launcher-history"
	ln -sfv "$(SRC_DIR)scripts/ff-launcher-search" \
	  "$(BIN_DIR)/ff-launcher-search"
	@echo ""
	@echo "Done. Restart Firefox to apply changes."

uninstall:
	@[ -d "$(PROFILE_DIR)" ] || \
	  { echo "No default profile found" >&2; exit 1; }
	rm -fv "$(PROFILE_DIR)/chrome/userChrome.css"
	rm -fv "$(PROFILE_DIR)/chrome/userContent.css"
	rm -fv "$(PROFILE_DIR)/user.js"
	rm -fv "$(PROFILE_DIR)/extensions/$(EXT_ID).xpi"
	rm -fv "$(BIN_DIR)/ff-launcher-bookmarks"
	rm -fv "$(BIN_DIR)/ff-launcher-history"
	rm -fv "$(BIN_DIR)/ff-launcher-search"
	@echo "Removed."

sign:
	@[ -n "$$WEB_EXT_API_KEY" ] && [ -n "$$WEB_EXT_API_SECRET" ] || \
	  { echo "Set WEB_EXT_API_KEY and WEB_EXT_API_SECRET" \
	    "to sign the extension." >&2; exit 1; }
	cd "$(EXT_DIR)" && web-ext sign --channel unlisted
