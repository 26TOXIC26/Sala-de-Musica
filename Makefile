SHELL := /bin/bash
export PATH := /Applications/Docker.app/Contents/Resources/bin:/usr/local/bin:$(PATH)

DOCKER ?= $(shell which docker 2>/dev/null || echo /Applications/Docker.app/Contents/Resources/bin/docker)
COMPOSE = PATH="/Applications/Docker.app/Contents/Resources/bin:/usr/local/bin:$$PATH" $(DOCKER) compose

# ----------------------------------------------------
# 42 School Music Room Makefile
# ----------------------------------------------------

NAME = musicroom

all: up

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
	$(COMPOSE) exec backend python manage.py test apps/authentication apps/users apps/music apps/events apps/playlists apps/audit_logs --noinput

logs:
	$(COMPOSE) logs -f backend

re: fclean all

.PHONY: all up down clean fclean migrate seed createsuperuser shell test logs re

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

# Start the virtual Android phone (the emulator). Wait until you see its home
# screen, then run the app in it:   make mobile-run DEVICE=emulator-5554
# In the emulator the computer is `10.0.2.2`, and the app already knows it.
# If the window closes by itself after a second, see plan.md section 2.5
# (the graphics setting of the virtual phone).
mobile-emulator: check-flutter
	cd mobile && $(FLUTTER) emulators --launch $(AVD)

# Run the tests of the app.
mobile-test: check-flutter
	cd mobile && $(FLUTTER) test

# Look for mistakes and style problems in the code.
mobile-analyze: check-flutter
	cd mobile && $(FLUTTER) analyze

.PHONY: check-flutter mobile-deps mobile-run mobile-emulator mobile-test mobile-analyze
