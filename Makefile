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

# Stop everything: close the virtual phone (this also ends the app that runs in it), then the
# backend. The data stays. Every step skips what is not running, so it is safe to run twice.
down: mobile-down backend-down

# Stop everything and delete the data of the backend (the database is lost).
clean: mobile-down backend-clean

# Same as clean, plus: `docker system prune -af` and the build files of the app.
# (The prune deletes ALL the unused Docker data of the computer, see plan.md gap C3.)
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
		    .env.example > .env && echo ".env made from .env.example, with a new SECRET_KEY and DB_PASSWORD."; \
	fi

.PHONY: all up down clean fclean re env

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

# Same as backend-clean, plus `docker system prune -af` (all the unused Docker data).
backend-fclean: backend-clean
	$(DOCKER) system prune -af

# Delete the backend and its data, then build and start it again.
backend-re: backend-fclean backend-up

backend-migrate:
	$(COMPOSE) exec backend python manage.py makemigrations
	$(COMPOSE) exec backend python manage.py migrate

# The demo data (alice, bob, a live room, a playlist). Do not run it on a real server.
backend-seed:
	$(COMPOSE) exec backend python manage.py seed_data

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
# The port of the page in Chrome (http://localhost:5000). We fix it on purpose: a browser
# keeps the saved settings (like the server address) for one address AND one port, and
# a random port would lose them at every run. If 5000 is busy:  make mobile-run WEB_PORT=5001
WEB_PORT ?= 5001
# The name of the virtual Android phone (made in mini phase 0.10).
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

.PHONY: check-flutter mobile-deps mobile-run mobile-emulator phone-start mobile-run-phone mobile-down mobile-clean mobile-test mobile-analyze
