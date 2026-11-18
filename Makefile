SHELL := /bin/bash
export PATH := /Applications/Docker.app/Contents/Resources/bin:/usr/local/bin:$(PATH)

DOCKER ?= $(shell which docker 2>/dev/null || echo /Applications/Docker.app/Contents/Resources/bin/docker)
COMPOSE = PATH="/Applications/Docker.app/Contents/Resources/bin:/usr/local/bin:$$PATH" $(DOCKER) compose -p $(NAME)

# ----------------------------------------------------
# 42 School Music Room Makefile
# ----------------------------------------------------
# Three groups of rules:
#
#   all up down clean fclean re   the general rules: they work on the WHOLE project, the
#                                 backend (in Docker) and the app (in the Android emulator)
#   backend-*                     only the backend (Django, Postgres, Redis and Mailhog)
#   mobile-*                      only the phone app (Flutter)
#
# The usual days:
#   make up      start the backend, open the virtual phone and run the app in it
#   make web     start the backend and serve the app to any browser (any window size)
#   make ios     start the backend and run the app in the iOS Simulator (a Mac with Xcode)
#   make down    close the phone and stop the backend
#   make env     (once) make .env from .env.example

NAME = musicroom

# ----------------------------------------------------
# The general rules (the whole project)
# ----------------------------------------------------

all: up

# Start the backend, then the virtual phone, then run the app in the phone.
# The app runs in this terminal: press r to reload, q to stop it. The backend stays on after q
# (stop it with   make down   from another terminal, or here after q).
# Only the backend:  make backend-up      The app in Chrome:  make mobile-run
up: backend-up
	@$(MAKE) --no-print-directory mobile-run-phone

# The app in a browser (bonus VI.1: the app adapts to any size of window, from a small phone to a
# big screen). Start the backend, then serve the app at http://localhost:$(WEB_PORT): open that
# address in any tab of the browser you already use, and make the window narrow or wide (or try the
# phone and tablet sizes of the developer tools). Press r here to reload the app, q to stop it (the
# backend stays on: make down).
web: backend-up
	@echo "The app will be at http://localhost:$(WEB_PORT) (open it in your browser)."
	@$(MAKE) --no-print-directory mobile-run DEVICE=web-server

# The app in the iPhone Simulator of Xcode. It checks Xcode first (nothing starts without it), then
# starts the backend, then the Simulator, then the app. The Simulator reaches the backend at
# http://localhost:8000. Press r here to reload, q to stop the app (the backend stays on: make down).
# Only the app:  make mobile-run-ios      In Xcode itself:  make mobile-xcode
ios: check-xcode backend-up
	@$(MAKE) --no-print-directory mobile-run-ios

# Stop everything: close the virtual phone (this also ends the app that runs in it), then the
# backend. The data stays. Every step skips what is not running, so it is safe to run twice.
down: mobile-down backend-down

# Stop everything and delete the data of the backend (the database is lost).
clean: mobile-down backend-clean

# Same as clean, plus the image of the backend that this project built, and the build files of the app.
# Only this project: the other Docker data of the computer is never touched (plan.md gap C3).
fclean: clean backend-fclean mobile-clean

re: fclean all

# Make .env from .env.example, with a new random SECRET_KEY and DB_PASSWORD (6.11). It does
# nothing when .env exists already (it holds your keys: it is never replaced).
env:
	@if [ -f .env ]; then \
		echo ".env exists already: nothing changed."; \
	else \
		sed -e "s|^SECRET_KEY=.*|SECRET_KEY=$$(python3 -c 'import secrets; print(secrets.token_urlsafe(50))')|" \
		    -e "s|^DB_PASSWORD=.*|DB_PASSWORD=$$(python3 -c 'import secrets; print(secrets.token_urlsafe(24))')|" \
		    -e "s|^SEED_USER_PASSWORD=.*|SEED_USER_PASSWORD=$$(python3 -c 'import secrets; print(secrets.token_urlsafe(12))')|" \
		    -e "s|^SEED_ADMIN_PASSWORD=.*|SEED_ADMIN_PASSWORD=$$(python3 -c 'import secrets; print(secrets.token_urlsafe(12))')|" \
		    .env.example > .env && echo ".env made from .env.example, with a new SECRET_KEY, DB_PASSWORD and demo passwords."; \
	fi

# An .env made before the demo passwords were moved there: add the two missing lines (random
# values). It never changes a line that is there.
env-seed:
	@test -f .env || { echo ".env is missing: run   make env"; exit 1; }
	@for name in SEED_USER_PASSWORD SEED_ADMIN_PASSWORD; do \
		if ! grep -q "^$$name=" .env; then \
			[ -z "$$(tail -c1 .env)" ] || echo >> .env; \
			echo "$$name=$$(python3 -c 'import secrets; print(secrets.token_urlsafe(12))')" >> .env; \
			echo "$$name added to .env."; \
		fi; \
	done

.PHONY: all up web ios down clean fclean re env env-seed

# ----------------------------------------------------
# The backend (Django, Postgres, Redis and Mailhog, in Docker)
# ----------------------------------------------------
# These rules need Docker, and they touch the backend only.

# Build and start the backend (in the background).
backend-up:
	$(COMPOSE) up -d --build

# Stop the backend. The data stays.
backend-down:
	$(COMPOSE) down

# Stop the backend and delete its data (the database is lost).
backend-clean:
	$(COMPOSE) down -v

# Same as backend-clean, plus the image of the backend that this project built (`--rmi local`: not the
# images of Postgres, Redis and Mailhog, which other projects may use). It touches nothing else of
# Docker: until 2026-11-18 it ran `docker system prune -af`, which deleted the unused Docker data of the
# WHOLE computer (gap C3), a bad surprise on the computer of an evaluator.
backend-fclean:
	$(COMPOSE) down -v --rmi local --remove-orphans

# Delete the backend and its data, then build and start it again.
backend-re: backend-fclean backend-up

backend-migrate:
	$(COMPOSE) exec backend python manage.py makemigrations
	$(COMPOSE) exec backend python manage.py migrate

# The demo data (alice, bob, a live room, a playlist). Do not run it on a real server.
# The passwords of the demo accounts are in .env (SEED_USER_PASSWORD, SEED_ADMIN_PASSWORD): they are
# handed to the command here, so a backend that started before they were added still has them.
backend-seed: env-seed
	@SEED_USER_PASSWORD="$$(grep '^SEED_USER_PASSWORD=' .env | cut -d= -f2-)" \
	 SEED_ADMIN_PASSWORD="$$(grep '^SEED_ADMIN_PASSWORD=' .env | cut -d= -f2-)" \
	 $(COMPOSE) exec -e SEED_USER_PASSWORD -e SEED_ADMIN_PASSWORD backend python manage.py seed_data

backend-createsuperuser:
	$(COMPOSE) exec backend python manage.py createsuperuser

backend-shell:
	$(COMPOSE) exec backend python manage.py shell

# The tests of the backend (the backend must run: make backend-up).
backend-test:
	$(COMPOSE) exec backend python manage.py test apps/authentication apps/users apps/music apps/events apps/playlists apps/audit_logs apps/devices --noinput

backend-logs:
	$(COMPOSE) logs -f backend

.PHONY: backend-up backend-down backend-clean backend-fclean backend-re backend-migrate backend-seed backend-createsuperuser backend-shell backend-test backend-logs

# ----------------------------------------------------
# The phone app (Flutter, in mobile/)
# ----------------------------------------------------
# Flutter is looked for in your PATH, then in ~/develop/flutter/bin.
# To use another Flutter:   make mobile-test FLUTTER=/path/to/flutter
FLUTTER ?= $(shell which flutter 2>/dev/null || echo $(HOME)/develop/flutter/bin/flutter)
# The device for `make mobile-run`. chrome = the browser.
# To use another one:       make mobile-run DEVICE=<device id>   (list them: flutter devices)
DEVICE ?= chrome
# The port of the page in the browser (http://localhost:5001; on a Mac, 5000 is taken by the
# AirPlay receiver). We fix it on purpose: a browser keeps the saved settings (like the server
# address) for one address AND one port, and a random port would lose them at every run.
# If 5001 is busy:  make mobile-run WEB_PORT=5002
WEB_PORT ?= 5001
# The name of the virtual Android phone (made in mini phase 0.10). A computer that has no phone with
# this name starts its first virtual Android phone instead (mobile/tool/phone.sh), and one with no
# phone at all says how to make one.
AVD ?= musicroom_pixel
# `adb` talks to the virtual phone. The first virtual phone is always called emulator-5554.
ADB ?= $(shell which adb 2>/dev/null || echo $(HOME)/Android/Sdk/platform-tools/adb)
PHONE ?= emulator-5554
# The phone can crash by itself: the Android emulator has a bug in its graphics code that
# kills it now and then (plan.md, section 2.5). So the phone rules start it again, from zero,
# and run the app again. Settings:
#   make up PHONE_TRIES=5     how many tries in all (3)
#   make up PHONE_COLD=1      start the phone from zero from the first try (no saved state)
PHONE_TRIES ?= 3
PHONE_COLD ?=
# The phone rules do their work in mobile/tool/phone.sh, with the settings above.
PHONE_SCRIPT = ADB="$(ADB)" FLUTTER="$(FLUTTER)" AVD="$(AVD)" PHONE="$(PHONE)" PHONE_TRIES="$(PHONE_TRIES)" PHONE_COLD="$(PHONE_COLD)" MAKE="$(MAKE)" sh mobile/tool/phone.sh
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

# Run the app (in Chrome: http://localhost:$(WEB_PORT)). Press q in the terminal to stop it.
mobile-run: check-flutter
	cd mobile && $(FLUTTER) run -d $(DEVICE) $(if $(filter chrome web-server,$(DEVICE)),--web-port=$(WEB_PORT)) $(DART_DEFINES)

# Start the virtual Android phone (the emulator) and wait until Android is ready (15 to 40
# seconds). It only starts the phone: to see the app in it, run   make mobile-run-phone
# (`make mobile-run` alone opens Chrome, the default device).
# If the phone is already running it says so. Android cannot open the same phone twice,
# and Flutter hides that error, so a second `make mobile-emulator` used to do nothing.
# In the emulator the computer is `10.0.2.2`, and the app already knows it.
# If the window closes by itself after a second, see plan.md section 2.5
# (the graphics setting of the virtual phone). If the phone crashes while it starts, run the
# command again (PHONE_COLD=1 starts it from zero).
mobile-emulator: phone-start
	@echo "To run the app in the phone:  make mobile-run-phone"

# The part of the two phone commands that starts the phone and waits for it.
phone-start: check-flutter
	@$(PHONE_SCRIPT) start

# Run the app in the virtual phone. It starts the phone first when it is not running.
# (The same as   make mobile-run DEVICE=emulator-5554   after   make mobile-emulator.)
# When the phone crashes (the bug of the emulator), it starts the phone from zero and runs
# the app again, up to PHONE_TRIES tries in all. When the phone is still on, the failure is
# not the phone (a mistake in the code, for example), so it is not tried again.
mobile-run-phone: check-flutter
	@$(PHONE_SCRIPT) run

# Close the virtual phone, and stop the Gradle daemon that built the app (it keeps about 1 GB
# of memory). The app that runs in the phone ends by itself when the phone closes. It never
# fails: when the phone is off, or adb or Gradle are not there, it only says so.
# (An app in Chrome is not touched: press q in its terminal.)
mobile-down:
	@if "$(ADB)" -s $(PHONE) get-state >/dev/null 2>&1; then \
		echo "Closing the phone $(PHONE) ..."; \
		"$(ADB)" -s $(PHONE) emu kill >/dev/null 2>&1 || true; \
		for i in $$(seq 1 15); do "$(ADB)" -s $(PHONE) get-state >/dev/null 2>&1 || break; sleep 1; done; \
	else \
		echo "The phone is not running."; \
	fi
	@if pgrep -f "[G]radleDaemon" >/dev/null 2>&1; then \
		echo "Stopping the Gradle daemon ..."; \
		( cd mobile/android && ./gradlew --stop >/dev/null 2>&1 ) || true; \
	fi

# Delete the build files of the app. The next run builds the app again (the first build is slow).
mobile-clean: check-flutter
	cd mobile && $(FLUTTER) clean

# Run the tests of the app.
mobile-test: check-flutter
	cd mobile && $(FLUTTER) test

# Look for mistakes and style problems in the code.
mobile-analyze: check-flutter
	cd mobile && $(FLUTTER) analyze

# ----------------------------------------------------
# The iPhone and the iPad (a Mac with Xcode)
# ----------------------------------------------------
# Xcode (free, in the App Store) holds the iOS Simulator and the tools that build an iOS app.
# Without it nothing below can work, so every rule checks it first and says what to do.
# To pick another Simulator or a real iPhone:  make mobile-run-ios IOS_DEVICE=<id or name>
# (list them: flutter devices). Empty = the Simulator that is already running, or else the first
# iPhone that Xcode has.
IOS_DEVICE ?=

# Stops with a clear message when Xcode is not installed or not set up.
check-xcode:
	@xcrun --find simctl >/dev/null 2>&1 || { \
		echo "Xcode was not found (the iOS Simulator is part of it)."; \
		echo "  1. Install Xcode from the App Store, and open it once."; \
		echo "  2. sudo xcode-select -s /Applications/Xcode.app/Contents/Developer"; \
		echo "  3. sudo xcodebuild -runFirstLaunch"; \
		echo "Then run this command again. (The app also runs in a browser without Xcode:  make web)"; \
		exit 1; }

# Run the app in the iOS Simulator. With no Simulator running it starts one (IOS_DEVICE, or the first
# iPhone that Xcode has; a name like "iPhone 17e" works too), waits until it is ready (about 40
# seconds) and shows its screen. The boot is tried twice: a Simulator that is shut down while it
# starts (it happens the first time) is started again. Press r to reload, q to stop the app (the Simulator stays open). The app finds the backend
# by itself: in the Simulator the computer is `localhost`.
# The Simulator is started with simctl, not with `open -a Simulator`: Xcode 27 has no Simulator.app
# any more (its screen is shown by DeviceHub.app), and simctl works with every Xcode.
mobile-run-ios: check-flutter check-xcode
	@device="$(IOS_DEVICE)"; \
	if [ -z "$$device" ]; then \
		device=$$(xcrun simctl list devices booted | grep -Eo '[0-9A-F]{8}-([0-9A-F]{4}-){3}[0-9A-F]{12}' | head -n 1); \
	fi; \
	if [ -z "$$device" ]; then \
		device=$$(xcrun simctl list devices available | grep iPhone | grep -Eo '[0-9A-F]{8}-([0-9A-F]{4}-){3}[0-9A-F]{12}' | head -n 1); \
	fi; \
	[ -n "$$device" ] || { echo "No iPhone Simulator was found. Add one in Xcode (Window > Devices and Simulators)."; exit 1; }; \
	xcrun simctl list devices booted | grep -q "$$device" || echo "Starting the iOS Simulator ..."; \
	for attempt in 1 2; do \
		xcrun simctl list devices booted | grep -q "$$device" || xcrun simctl boot "$$device" || exit 1; \
		xcrun simctl bootstatus "$$device" >/dev/null 2>&1; \
	done; \
	tools="$$(xcode-select -p)"; \
	for screen in "$$tools/Applications/Simulator.app" "$$tools/../Applications/DeviceHub.app"; do \
		if [ -d "$$screen" ]; then open "$$screen"; break; fi; \
	done; \
	echo "Running the app on $$device ..."; \
	cd mobile && $(FLUTTER) run -d "$$device" $(DART_DEFINES)

# Open the project in Xcode, to use its own Run button (or to run on a real iPhone: choose your
# team in Signing & Capabilities first). It makes the Flutter files that Xcode needs before it opens.
mobile-xcode: check-flutter check-xcode
	cd mobile && $(FLUTTER) pub get && $(FLUTTER) build ios --config-only --no-codesign
	open mobile/ios/Runner.xcworkspace

.PHONY: check-flutter check-xcode mobile-run-ios mobile-xcode mobile-deps mobile-run mobile-emulator phone-start mobile-run-phone mobile-down mobile-clean mobile-test mobile-analyze
