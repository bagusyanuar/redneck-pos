.PHONY: help dev dev-release staging prod build-dev build-staging build-prod \
	widgetbook gen format format-check analyze test check verify get clean

.DEFAULT_GOAL := help

ENV_DEV := .env.dev.json
ENV_STAGING := .env.staging.json
ENV_PROD := .env.prod.json

define dart_define_flag
$(if $(wildcard $(1)),--dart-define-from-file=$(1),)
endef

help:
	@echo "redneck_pos Makefile targets:"
	@echo "  make dev            Run app in debug mode (uses $(ENV_DEV) if present)"
	@echo "  make dev-release    Run app in release mode (uses $(ENV_DEV) if present)"
	@echo "  make staging        Run app in staging mode (uses $(ENV_STAGING) if present)"
	@echo "  make prod           Run app in prod mode (uses $(ENV_PROD) if present)"
	@echo "  make build-dev      Build release APK (dev)"
	@echo "  make build-staging  Build release APK (staging)"
	@echo "  make build-prod     Build release AppBundle (.aab) for Play Store"
	@echo "  make widgetbook     Run R-kit Widgetbook preview"
	@echo "  make gen            Run build_runner (Drift SQLite codegen)"
	@echo "  make format         Format Dart code"
	@echo "  make analyze        Run flutter analyze"
	@echo "  make test           Run flutter test"
	@echo "  make check          Run format + analyze + test"
	@echo "  make verify         Strict pre-commit check (format-check + analyze + test)"
	@echo "  make get            Run flutter pub get"
	@echo "  make clean          Run flutter clean"

dev:
	flutter run $(call dart_define_flag,$(ENV_DEV))

dev-release:
	flutter run --release $(call dart_define_flag,$(ENV_DEV))

staging:
	flutter run $(call dart_define_flag,$(ENV_STAGING))

prod:
	flutter run $(call dart_define_flag,$(ENV_PROD))

build-dev:
	flutter build apk --release $(call dart_define_flag,$(ENV_DEV))

build-staging:
	flutter build apk --release $(call dart_define_flag,$(ENV_STAGING))

build-prod:
	flutter build appbundle --release $(call dart_define_flag,$(ENV_PROD))

widgetbook:
	flutter run -t widgetbook/main.dart

gen:
	dart run build_runner build --delete-conflicting-outputs

format:
	dart format .

format-check:
	dart format --output=none --set-exit-if-changed .

analyze:
	flutter analyze

test:
	flutter test

check: format analyze test

verify: format-check analyze test

get:
	flutter pub get

clean:
	flutter clean
