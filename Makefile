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

# Stops with a clear message when Flutter is not installed.
check-flutter:
	@command -v "$(FLUTTER)" >/dev/null 2>&1 || { echo "Flutter was not found: $(FLUTTER)"; echo "Install Flutter, or run:  make <target> FLUTTER=/path/to/flutter"; exit 1; }

# Download the Dart packages of the app (like "npm install").
mobile-deps: check-flutter
	cd mobile && $(FLUTTER) pub get

# Run the app. Press q in the terminal to stop it.
mobile-run: check-flutter
	cd mobile && $(FLUTTER) run -d $(DEVICE)

# Run the tests of the app.
mobile-test: check-flutter
	cd mobile && $(FLUTTER) test

# Look for mistakes and style problems in the code.
mobile-analyze: check-flutter
	cd mobile && $(FLUTTER) analyze

.PHONY: check-flutter mobile-deps mobile-run mobile-test mobile-analyze
