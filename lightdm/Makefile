.PHONY: install install-greeter-theme install-user-avatar build-greeter print-config

LIGHTDM_DIR = $(DESTDIR)/etc/lightdm
LIGHTDM_CONF = $(LIGHTDM_DIR)/lightdm.conf
PIXMAPS_DIR = $(DESTDIR)/usr/share/pixmaps
THEMES_DIR = $(DESTDIR)/usr/share/themes
LIGHTDM_HOME = $(DESTDIR)/var/lib/lightdm
ACCOUNTS_DIR = $(DESTDIR)/var/lib/AccountsService
USER ?= rahul
GREETER_THEME_OWNER ?= $(or $(SUDO_USER),root)
LIGHTDM_SEAT_SECTION ?= Seat:*
LIGHTDM_GREETER_SESSION ?= lightdm-gtk-greeter
LIGHTDM_USER_SESSION ?= dwm
LIGHTDM_SESSION_WRAPPER ?=
LIGHTDM_LOGIND_CHECK ?= true

print-config:
	@if [ "$(LIGHTDM_LOGIND_CHECK)" = true ]; then \
		printf '%s\n' '[LightDM]'; \
		printf '%s\n' 'logind-check-graphical=true'; \
		printf '\n'; \
	fi; \
	printf '[%s]\n' "$(LIGHTDM_SEAT_SECTION)"; \
	printf 'greeter-session=%s\n' "$(LIGHTDM_GREETER_SESSION)"; \
	printf 'user-session=%s\n' "$(LIGHTDM_USER_SESSION)"; \
	if [ -n "$(LIGHTDM_SESSION_WRAPPER)" ]; then \
		printf 'session-wrapper=%s\n' "$(LIGHTDM_SESSION_WRAPPER)"; \
	fi

install:
	tmp=$$(mktemp); \
	trap 'rm -f "$$tmp"' EXIT; \
	$(MAKE) --no-print-directory print-config >"$$tmp"; \
	if [ -f $(LIGHTDM_CONF) ] && ! cmp -s "$$tmp" $(LIGHTDM_CONF); then \
		cp -a $(LIGHTDM_CONF) $(LIGHTDM_CONF).dwm-titus.$$(date +%Y%m%d%H%M%S).bak; \
	fi; \
	install -Dm644 "$$tmp"                           $(LIGHTDM_CONF)
	install -Dm644 slick-greeter.conf                $(LIGHTDM_DIR)/slick-greeter.conf
	install -Dm644 wallpaper.jpg                     $(PIXMAPS_DIR)/dwm-titus.jpg
	install -Dm644 ../dwm-titus.png                  $(PIXMAPS_DIR)/dwm-titus-logo.png
	$(MAKE) --no-print-directory install-greeter-theme

install-greeter-theme:
	# Generated theme files live in a directory owned by the desktop user, so
	# theme-apply can refresh them without privilege. The greeter only reads.
	install -d -m 755 $(LIGHTDM_HOME)/dwm-theme
	# Repo default first (guarantees files), then the owner's active theme over it.
	python3 ../scripts/dwm-greeter-theme --themes ../config/themes.toml --out $(LIGHTDM_HOME)/dwm-theme
	u=$$(getent passwd '$(GREETER_THEME_OWNER)' | cut -d: -f6)/.config/dwm-titus/themes.toml; \
	if [ -f "$$u" ]; then python3 ../scripts/dwm-greeter-theme --themes "$$u" --out $(LIGHTDM_HOME)/dwm-theme; fi
	[ -n "$(DESTDIR)" ] || chown -R $(GREETER_THEME_OWNER):$(GREETER_THEME_OWNER) $(LIGHTDM_HOME)/dwm-theme
	install -Dm644 gtk-greeter.conf                  $(LIGHTDM_DIR)/lightdm-gtk-greeter.conf
	install -Dm644 dwm-titus-bare.jpg                $(PIXMAPS_DIR)/dwm-titus-bare.jpg
	install -Dm644 dwm-default-user.png              $(PIXMAPS_DIR)/dwm-default-user.png
	install -Dm644 dwm-default-user-dark.png         $(PIXMAPS_DIR)/dwm-default-user-dark.png
	# Same font as the Quickshell bar. Optional: without it the CSS falls back to Cantarell.
	f=$$(getent passwd '$(GREETER_THEME_OWNER)' | cut -d: -f6)/.local/share/fonts/Meslo; \
	if [ -f "$$f/MesloLGSNerdFontMono-Regular.ttf" ]; then \
		install -Dm644 "$$f/MesloLGSNerdFontMono-Regular.ttf" $(DESTDIR)/usr/local/share/fonts/dwm-titus/MesloLGSNerdFontMono-Regular.ttf; \
		install -Dm644 "$$f/MesloLGSNerdFontMono-Bold.ttf" $(DESTDIR)/usr/local/share/fonts/dwm-titus/MesloLGSNerdFontMono-Bold.ttf; \
		[ -n "$(DESTDIR)" ] || { fc-cache -f /usr/local/share/fonts/dwm-titus >/dev/null 2>&1 || true; restorecon -R /usr/local/share/fonts/dwm-titus >/dev/null 2>&1 || true; }; \
	fi
	install -Dm644 themes/Dwm-login/index.theme      $(THEMES_DIR)/Dwm-login/index.theme
	install -Dm644 themes/Dwm-login/gtk-3.0/gtk.css  $(THEMES_DIR)/Dwm-login/gtk-3.0/gtk.css
	# lightdm-gtk-greeter loads its own CSS above theme priority; the greeter
	# user's gtk.css has user priority, so the dwm-titus look wins.
	install -Dm644 themes/Dwm-login/gtk-3.0/gtk.css  $(LIGHTDM_HOME)/.config/gtk-3.0/gtk.css
	# Stock greeter fallback: its user tooltip is a black box without a compositor.
	install -Dm644 greeter-settings.ini              $(LIGHTDM_HOME)/.config/gtk-3.0/settings.ini

# Personal photo (dev only): AccountsService icon for one user, others get the
# dwm logo from default-user-image.
install-user-avatar:
	install -Dm644 dwm-titus-user.png                $(ACCOUNTS_DIR)/icons/$(USER)
	install -d -m755 $(ACCOUNTS_DIR)/users
	f=$(ACCOUNTS_DIR)/users/$(USER); \
	[ -f "$$f" ] || printf '[User]\n' >"$$f"; \
	chmod 600 "$$f"; \
	if grep -q '^Icon=' "$$f"; then \
		sed -i 's|^Icon=.*|Icon=/var/lib/AccountsService/icons/$(USER)|' "$$f"; \
	else \
		sed -i '/^\[User\]/a Icon=/var/lib/AccountsService/icons/$(USER)' "$$f"; \
	fi

# Unprivileged: rebuild the patched lightdm-gtk RPM (avatar on top) in
# $(TOPDIR), default ~/rpmbuild-dwm-greeter. Needs rpm-build and build deps.
build-greeter:
	./greeter-patch/build-greeter.sh
