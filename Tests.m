#import <Cocoa/Cocoa.h>
#import <Carbon/Carbon.h>
#include <assert.h>

static int posted;
static void recordSwipe(CGEventTapLocation location, CGEventRef event) {
    assert(location == kCGSessionEventTap && event);
    posted++;
}

#define TESTING
#define CGEventPost recordSwipe
#import "main.m"

static void checkSwipe(Direction direction, bool modern, bool natural) {
    NSArray *events = swipeEvents(direction, modern, natural);
    int stride = modern ? 2 : 1;
    int sign = modern && natural ? -direction : direction;
    assert(events.count == (NSUInteger)(3 * stride));
    for (int i = 0; i < 3; i++) {
        CGEventRef event = (__bridge CGEventRef)events[i * stride];
        assert(CGEventGetIntegerValueField(event, 55) == 30);
        assert(CGEventGetIntegerValueField(event, 132) == (1 << i));
        double progress = CGEventGetDoubleValueField(event, 124) * sign;
        if (modern || i == 0) assert(progress > 0 && progress < 0.001);
        else assert(progress == 1.0);
        double speed = CGEventGetDoubleValueField(event, 129) * sign;
        assert(speed == (modern ? (i == 2 ? 9999 : 0) : 2000));
        if (modern) {
            CGEventRef companion = (__bridge CGEventRef)events[i * stride + 1];
            assert(CGEventGetIntegerValueField(companion, 55) == 29);
        }
    }
}

static void checkHotKey(UInt32 id, OSStatus expected) {
    EventRef event;
    assert(!CreateEvent(NULL, kEventClassKeyboard, kEventHotKeyPressed, 0, 0, &event));
    EventHotKeyID key = {signature, id};
    assert(!SetEventParameter(event, kEventParamDirectObject, typeEventHotKeyID, sizeof key, &key));
    posted = 0;
    assert(SendEventToEventTarget(event, GetApplicationEventTarget()) == expected);
    NSDictionary *display = cursorDisplay();
    bool blocked = display && !hasNeighbor(display, id ? Right : Left);
    assert((expected || blocked) ? posted == 0 : (posted == 3 || posted == 6));
    ReleaseEvent(event);
}

int main(void) {
    @autoreleasepool {
        [NSApplication sharedApplication];
        for (int i = 0; i < 4; i++) {
            checkSwipe(Left, i & 1, i & 2);
            checkSwipe(Right, i & 1, i & 2);
        }
        NSArray *spaces = @[@{@"id64": @10}, @{@"id64": @42}, @{@"id64": @7}];
        for (NSUInteger i = 0; i < spaces.count; i++) {
            NSDictionary *display = @{@"Spaces": spaces, @"Current Space": spaces[i]};
            assert(hasNeighbor(display, Left) == (i > 0));
            assert(hasNeighbor(display, Right) == (i < 2));
        }
        // Keep Mission Control's default shortcuts available during the test.
        SpacesMenu *menu = [SpacesMenu new];
        NSMenuItem *toggle = [menu.item.menu itemAtIndex:0];
        assert(toggle.state == NSControlStateValueOff);
        assert(menu.item.button.image);
        UInt32 modifiers = controlKey | optionKey | cmdKey | shiftKey;
        assert(!EnableSecureEventInput());
        assert(IsSecureEventInputEnabled());
        assert([menu setSwitching:YES modifiers:modifiers] == noErr);
        assert(toggle.state == NSControlStateValueOn);
        assert(menu.item.button.image);
        assert([menu setSwitching:NO modifiers:modifiers] == noErr);
        assert(toggle.state == NSControlStateValueOff);
        assert([menu setSwitching:YES modifiers:modifiers] == noErr);
        EventTypeSpec pressed = {kEventClassKeyboard, kEventHotKeyPressed};
        assert(!InstallApplicationEventHandler(switchSpace, 1, &pressed, NULL, NULL));
        checkHotKey(0, noErr);
        checkHotKey(1, noErr);
        checkHotKey(2, eventNotHandledErr);
        assert([menu setSwitching:NO modifiers:modifiers] == noErr);
        assert(!DisableSecureEventInput());
        puts("Swipe events, shortcut handling and Secure Input registration passed.");
    }
}
