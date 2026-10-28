SHELL := /bin/bash
export PATH := /Applications/Docker.app/Contents/Resources/bin:/usr/local/bin:$(PATH)

DOCKER ?= $(shell which docker 2>/dev/null || echo /Applications/Docker.app/Contents/Resources/bin/docker)
COMPOSE = PATH="/Applications/Docker.app/Contents/Resources/bin:/usr/local/bin:$$PATH" $(DOCKER) compose

# ----------------------------------------------------
# 42 School Music Room Makefile
# ----------------------------------------------------

NAME = musicroom

all: up

# Make .env from .env.example, with a new random SECRET_KEY and DB_PASSWORD (6.11). It does
# nothing when .env exists already (it holds your keys: it is never replaced).
env:
	@if [ -f .env ]; then \
		echo ".env exists already: nothing changed."; \
	else \
		sed -e "s|^SECRET_KEY=.*|SECRET_KEY=$$(python3 -c 'import secrets; print(secrets.token_urlsafe(50))')|" \
		    -e "s|^DB_PASSWORD=.*|DB_PASSWORD=$$(python3 -c 'import secrets; print(secrets.token_urlsafe(24))')|" \
		    .env.example > .env && echo ".env made from .env.example, with a new SECRET_KEY and DB_PASSWORD."; \
	fi

up:
	$(COMPOSE) up -d --build

down:
	$(COMPOSE) down

clean:
	$(COMPOSE) down -v

fclean: clean
	$(DOCKER) system prune -af

migrate:
	$(COMPOSE) exec backend python manage.py makemigrations
	$(COMPOSE) exec backend python manage.py migrate

seed:
	$(COMPOSE) exec backend python manage.py seed_data

createsuperuser:
	$(COMPOSE) exec backend python manage.py createsuperuser

shell:
	$(COMPOSE) exec backend python manage.py shell

test:
	$(COMPOSE) exec backend python manage.py test apps/authentication apps/users apps/music apps/events apps/playlists apps/audit_logs apps/devices --noinput

logs:
	$(COMPOSE) logs -f backend

re: fclean all

.PHONY: all env up down clean fclean migrate seed createsuperuser shell test logs re

# ----------------------------------------------------
# The phone app (Flutter, in mobile/)
# ----------------------------------------------------
# Flutter is looked for in your PATH, then in ~/develop/flutter/bin.
# To use another Flutter:   make mobile-test FLUTTER=/path/to/flutter
FLUTTER ?= $(shell which flutter 2>/dev/null || echo $(HOME)/develop/flutter/bin/flutter)
# The device for `make mobile-run`. chrome = the browser.
# To use another one:       make mobile-run DEVICE=<device id>   (list them: flutter devices)
DEVICE ?= chrome
# The port of the page in Chrome (http://localhost:5000). We fix it on purpose: a browser
# keeps the saved settings (like the server address) for one address AND one port, and
# a random port would lose them at every run. If 5000 is busy:  make mobile-run WEB_PORT=5001
WEB_PORT ?= 5000
# The name of the virtual Android phone (made in mini phase 0.10).
AVD ?= musicroom_pixel
# `adb` talks to the virtual phone. The first virtual phone is always called emulator-5554.
ADB ?= $(shell which adb 2>/dev/null || echo $(HOME)/Android/Sdk/platform-tools/adb)
PHONE ?= emulator-5554
# The OAuth client ID of Google (a *web* client, see plan.md 5.1): it turns on the real
# Google sign-in. Write  GOOGLE_CLIENT_ID=...  in .env (best), or give it here:
#   make mobile-run GOOGLE_CLIENT_ID=...
# Empty = the app uses the dev token instead (and the release app says "not available").
GOOGLE_CLIENT_ID ?= $(shell sed -n 's/^GOOGLE_CLIENT_ID=//p' .env 2>/dev/null | head -n 1 | tr -d "\"'[:space:]")
DART_DEFINES = $(if $(GOOGLE_CLIENT_ID),--dart-define=GOOGLE_CLIENT_ID=$(GOOGLE_CLIENT_ID))

# Stops with a clear message when Flutter is not installed.
check-flutter:
	@command -v "$(FLUTTER)" >/dev/null 2>&1 || { echo "Flutter was not found: $(FLUTTER)"; echo "Install Flutter, or run:  make <target> FLUTTER=/path/to/flutter"; exit 1; }

# Download the Dart packages of the app (like "npm install").
mobile-deps: check-flutter
	cd mobile && $(FLUTTER) pub get

# Run the app (in Chrome: http://localhost:5000). Press q in the terminal to stop it.
mobile-run: check-flutter
	cd mobile && $(FLUTTER) run -d $(DEVICE) $(if $(filter chrome web-server,$(DEVICE)),--web-port=$(WEB_PORT)) $(DART_DEFINES)

# Start the virtual Android phone (the emulator) and wait until Android is ready (15 to 40
# seconds). It only starts the phone: to see the app in it, run   make mobile-run-phone
# (`make mobile-run` alone opens Chrome, the default device).
# If the phone is already running it says so. Android cannot open the same phone twice,
# and Flutter hides that error, so a second `make mobile-emulator` used to do nothing.
# In the emulator the computer is `10.0.2.2`, and the app already knows it.
# If the window closes by itself after a second, see plan.md section 2.5
# (the graphics setting of the virtual phone).
mobile-emulator: phone-start
	@echo "To run the app in the phone:  make mobile-run-phone"

# The part of the two phone commands that starts the phone and waits for it.
phone-start: check-flutter
	@if "$(ADB)" -s $(PHONE) get-state >/dev/null 2>&1; then \
		echo "The phone is already running (its window may be behind other windows)."; \
	else \
		echo "Starting the phone $(AVD) ..."; \
		( cd mobile && $(FLUTTER) emulators --launch $(AVD) ) || exit 1; \
		ready=no; \
		for i in $$(seq 1 90); do \
			if [ "$$("$(ADB)" -s $(PHONE) shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = "1" ]; then ready=yes; break; fi; \
			sleep 2; \
		done; \
		if [ "$$ready" = yes ]; then echo "The phone is ready."; else echo "The phone is still starting: wait for its home screen."; fi; \
	fi

# Run the app in the virtual phone. It starts the phone first when it is not running.
# (The same as   make mobile-run DEVICE=emulator-5554   after   make mobile-emulator.)
mobile-run-phone: phone-start
	@$(MAKE) --no-print-directory mobile-run DEVICE=$(PHONE)

# Run the tests of the app.
mobile-test: check-flutter
	cd mobile && $(FLUTTER) test

# Look for mistakes and style problems in the code.
mobile-analyze: check-flutter
	cd mobile && $(FLUTTER) analyze

.PHONY: check-flutter mobile-deps mobile-run mobile-emulator phone-start mobile-run-phone mobile-test mobile-analyze
