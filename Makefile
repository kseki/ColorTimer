.PHONY: generate build test lint format format-check check clean

SCHEME := ColorTimer
DERIVED := build
SOURCES := ColorTimer ColorTimerTests

generate:
	xcodegen generate

build: generate
	xcodebuild -scheme $(SCHEME) -configuration Debug -derivedDataPath $(DERIVED) build

test: generate
	xcodebuild -scheme $(SCHEME) -derivedDataPath $(DERIVED) test

lint:
	swiftlint lint --strict
	xcrun swift-format lint --strict --recursive $(SOURCES)

format:
	xcrun swift-format format --in-place --recursive $(SOURCES)
	swiftlint lint --fix --quiet

format-check:
	xcrun swift-format lint --strict --recursive $(SOURCES)

check: lint test

clean:
	rm -rf $(DERIVED) $(SCHEME).xcodeproj
