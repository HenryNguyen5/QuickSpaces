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
        assert(CGEventGetDoubleValueField(event, 124) * sign > 0);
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
    assert(expected ? posted == 0 : (posted == 3 || posted == 6));
    ReleaseEvent(event);
}

int main(void) {
    @autoreleasepool {
        [NSApplication sharedApplication];
        for (int i = 0; i < 4; i++) {
            checkSwipe(Left, i & 1, i & 2);
            checkSwipe(Right, i & 1, i & 2);
        }
        // Keep Mission Control's default shortcuts available during the test.
        EventHotKeyRef keys[2];
        assert(!EnableSecureEventInput());
        assert(IsSecureEventInputEnabled());
        OSStatus status = registerArrows(controlKey | optionKey | cmdKey | shiftKey, keys);

        assert(status == noErr);
        for (int i = 0; i < 2; i++) assert(!UnregisterEventHotKey(keys[i]));
        EventTypeSpec pressed = {kEventClassKeyboard, kEventHotKeyPressed};
        assert(!InstallApplicationEventHandler(switchSpace, 1, &pressed, NULL, NULL));
        checkHotKey(0, noErr);
        checkHotKey(1, noErr);
        checkHotKey(2, eventNotHandledErr);
        assert(!DisableSecureEventInput());
        puts("Swipe events, shortcut handling and Secure Input registration passed.");
    }
}
