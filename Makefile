SHELL := /bin/bash
export PATH := /Applications/Docker.app/Contents/Resources/bin:/usr/local/bin:$(PATH)

DOCKER ?= $(shell which docker 2>/dev/null || echo /Applications/Docker.app/Contents/Resources/bin/docker)
COMPOSE = PATH="/Applications/Docker.app/Contents/Resources/bin:/usr/local/bin:$$PATH" $(DOCKER) compose -p $(NAME)

NAME = musicroom

all: up

up: backend-up
	@$(MAKE) --no-print-directory mobile-run-phone

web: backend-up
	@echo "The app will be at http://localhost:$(WEB_PORT) (open it in your browser)."
	@$(MAKE) --no-print-directory mobile-run DEVICE=web-server

ios: check-xcode backend-up
	@$(MAKE) --no-print-directory mobile-run-ios

down: mobile-down backend-down

clean: mobile-down backend-clean

fclean: clean backend-fclean mobile-clean
	@find backend -name __pycache__ -type d -prune -exec rm -rf {} +

re: fclean all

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

backend-up:
	$(COMPOSE) up -d --build

backend-down:
	$(COMPOSE) down

backend-clean:
	$(COMPOSE) down -v

backend-fclean:
	$(COMPOSE) down -v --rmi all --remove-orphans
	@images="$$($(COMPOSE) config --images 2>/dev/null)"; \
	if [ -n "$$images" ]; then $(DOCKER) image rm -f $$images >/dev/null 2>&1 || true; fi

backend-re: backend-fclean backend-up

backend-migrate:
	$(COMPOSE) exec backend python manage.py makemigrations
	$(COMPOSE) exec backend python manage.py migrate

backend-seed: env-seed
	@SEED_USER_PASSWORD="$$(grep '^SEED_USER_PASSWORD=' .env | cut -d= -f2-)" \
	 SEED_ADMIN_PASSWORD="$$(grep '^SEED_ADMIN_PASSWORD=' .env | cut -d= -f2-)" \
	 $(COMPOSE) exec -e SEED_USER_PASSWORD -e SEED_ADMIN_PASSWORD backend python manage.py seed_data

backend-createsuperuser:
	$(COMPOSE) exec backend python manage.py createsuperuser

backend-shell:
	$(COMPOSE) exec backend python manage.py shell

backend-test:
	$(COMPOSE) exec backend python manage.py test apps/authentication apps/users apps/music apps/events apps/playlists apps/audit_logs apps/devices --noinput

backend-logs:
	$(COMPOSE) logs -f backend

.PHONY: backend-up backend-down backend-clean backend-fclean backend-re backend-migrate backend-seed backend-createsuperuser backend-shell backend-test backend-logs

FLUTTER ?= $(shell which flutter 2>/dev/null || echo $(HOME)/develop/flutter/bin/flutter)
DEVICE ?= chrome
WEB_PORT ?= 5001
AVD ?= musicroom_pixel
ADB ?= $(shell which adb 2>/dev/null || echo $(HOME)/Android/Sdk/platform-tools/adb)
PHONE ?= emulator-5554
PHONE_TRIES ?= 3
PHONE_COLD ?=
PHONE_SCRIPT = ADB="$(ADB)" FLUTTER="$(FLUTTER)" AVD="$(AVD)" PHONE="$(PHONE)" PHONE_TRIES="$(PHONE_TRIES)" PHONE_COLD="$(PHONE_COLD)" MAKE="$(MAKE)" sh mobile/tool/phone.sh
GOOGLE_CLIENT_ID ?= $(shell sed -n 's/^GOOGLE_CLIENT_ID=//p' .env 2>/dev/null | head -n 1 | tr -d "\"'[:space:]")
DART_DEFINES = $(if $(GOOGLE_CLIENT_ID),--dart-define=GOOGLE_CLIENT_ID=$(GOOGLE_CLIENT_ID))

check-flutter:
	@command -v "$(FLUTTER)" >/dev/null 2>&1 || { echo "Flutter was not found: $(FLUTTER)"; echo "Install Flutter, or run:  make <target> FLUTTER=/path/to/flutter"; exit 1; }

mobile-deps: check-flutter
	cd mobile && $(FLUTTER) pub get

mobile-run: check-flutter
	cd mobile && $(FLUTTER) run -d $(DEVICE) $(if $(filter chrome web-server,$(DEVICE)),--web-port=$(WEB_PORT)) $(DART_DEFINES)

mobile-emulator: phone-start
	@echo "To run the app in the phone:  make mobile-run-phone"

phone-start: check-flutter
	@$(PHONE_SCRIPT) start

mobile-run-phone: check-flutter
	@$(PHONE_SCRIPT) run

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

mobile-clean: check-flutter
	cd mobile && $(FLUTTER) clean

mobile-test: check-flutter
	cd mobile && $(FLUTTER) test

mobile-analyze: check-flutter
	cd mobile && $(FLUTTER) analyze

IOS_DEVICE ?=

check-xcode:
	@xcrun --find simctl >/dev/null 2>&1 || { \
		echo "Xcode was not found (the iOS Simulator is part of it)."; \
		echo "  1. Install Xcode from the App Store, and open it once."; \
		echo "  2. sudo xcode-select -s /Applications/Xcode.app/Contents/Developer"; \
		echo "  3. sudo xcodebuild -runFirstLaunch"; \
		echo "Then run this command again. (The app also runs in a browser without Xcode:  make web)"; \
		exit 1; }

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

mobile-xcode: check-flutter check-xcode
	cd mobile && $(FLUTTER) pub get && $(FLUTTER) build ios --config-only --no-codesign
	open mobile/ios/Runner.xcworkspace

.PHONY: check-flutter check-xcode mobile-run-ios mobile-xcode mobile-deps mobile-run mobile-emulator phone-start mobile-run-phone mobile-down mobile-clean mobile-test mobile-analyze
