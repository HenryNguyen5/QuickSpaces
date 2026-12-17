APP = build/QuickSpaces.app
FLAGS = -Wall -Wextra -fobjc-arc -mmacosx-version-min=14.0 -framework Cocoa -framework Carbon

$(APP): main.m Swipe.h Info.plist Makefile
	mkdir -p $@/Contents/MacOS
	cp Info.plist $@/Contents/
	clang $(FLAGS) -O2 main.m -o $@/Contents/MacOS/QuickSpaces
	codesign --force --sign - $@
	touch $@

.PHONY: test
test: $(APP)
	plutil -lint $(APP)/Contents/Info.plist
	codesign --verify --strict $(APP)
	clang $(FLAGS) Tests.m -o build/tests
	./build/tests
