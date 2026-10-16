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


