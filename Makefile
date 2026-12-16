.PHONY: generate build test test-only coverage lint format format-check check clean

SCHEME := ColorTimer
DERIVED := build
SOURCES := ColorTimer ColorTimerTests
DEST := -destination "platform=macOS,arch=$(shell uname -m)"

generate:
	xcodegen generate

build: generate
	xcodebuild -scheme $(SCHEME) -configuration Debug -derivedDataPath $(DERIVED) build

RESULT := $(DERIVED)/TestResults.xcresult

test: generate
	rm -rf $(RESULT)
	xcodebuild -scheme $(SCHEME) -derivedDataPath $(DERIVED) $(DEST) -resultBundlePath $(RESULT) -quiet test

# 例: make test-only FILTER=ColorTimerTests/SetupTests
test-only: generate
	xcodebuild -scheme $(SCHEME) -derivedDataPath $(DERIVED) $(DEST) -quiet test -only-testing:$(FILTER)

coverage: test
	xcrun xccov view --report --only-targets $(RESULT)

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
