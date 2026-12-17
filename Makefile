APP = build/QuickSpaces.app
DEVELOPMENT_ID := $(shell security find-identity -v -p codesigning | awk '/"Apple Development:/ {print $$2; exit}')
SIGN_IDENTITY ?= $(or $(DEVELOPMENT_ID),-)
FLAGS = -Wall -Wextra -fobjc-arc -mmacosx-version-min=14.0 -framework Cocoa -framework Carbon -framework ServiceManagement

$(APP): main.m Swipe.h Info.plist Makefile
	mkdir -p $@/Contents/MacOS
	cp Info.plist $@/Contents/
	clang $(FLAGS) $(ARCHS) -O2 main.m -o $@/Contents/MacOS/QuickSpaces
	codesign --options runtime --force --sign "$(SIGN_IDENTITY)" $@
	touch $@

.PHONY: test
test: $(APP)
	plutil -lint $(APP)/Contents/Info.plist
	codesign --verify --strict $(APP)
	clang $(FLAGS) Tests.m -o build/tests
	./build/tests
