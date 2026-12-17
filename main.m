#import <Carbon/Carbon.h>
#import "Swipe.h"

static const UInt32 signature = 'QSpc';

static OSStatus registerArrows(UInt32 modifiers, EventHotKeyRef keys[2]) {
    UInt32 codes[] = {kVK_LeftArrow, kVK_RightArrow};
    for (UInt32 i = 0; i < 2; i++) {
        EventHotKeyID hotKey = {signature, i};
        OSStatus status = RegisterEventHotKey(codes[i], modifiers,
            hotKey, GetApplicationEventTarget(), 0, &keys[i]);
        if (status != noErr) {
            if (i) UnregisterEventHotKey(keys[0]);
            return status;
        }
    }
    return noErr;
}

static OSStatus switchSpace(EventHandlerCallRef call, EventRef event, void *context) {
    (void)call;
    (void)context;
    EventHotKeyID key;
    OSStatus status = GetEventParameter(event, kEventParamDirectObject, typeEventHotKeyID,
                                       NULL, sizeof key, NULL, &key);
    if (status || key.signature != signature || key.id > 1) return eventNotHandledErr;

    NSNumber *natural = [NSUserDefaults.standardUserDefaults objectForKey:@"com.apple.swipescrolldirection"];
    BOOL modern = NSProcessInfo.processInfo.operatingSystemVersion.majorVersion >= 27;
    NSArray *events = swipeEvents(key.id ? Right : Left, modern, !natural || natural.boolValue);
    for (id swipe in events) CGEventPost(kCGSessionEventTap, (__bridge CGEventRef)swipe);
    return noErr;
}

#ifndef TESTING
static int alert(NSString *message) {
    NSAlert *alert = [NSAlert new];
    alert.messageText = @"QuickSpaces";
    alert.informativeText = message;
    [alert addButtonWithTitle:@"Quit"];
    [NSApp activateIgnoringOtherApps:YES];
    [alert runModal];
    return 1;
}

int main(void) {
    @autoreleasepool {
        [NSApplication sharedApplication];
        if (!CGPreflightPostEventAccess() && !CGRequestPostEventAccess())
            return alert(@"Allow QuickSpaces in System Settings under Privacy & Security → Accessibility, then reopen the app.");

        EventTypeSpec pressed = {kEventClassKeyboard, kEventHotKeyPressed};
        if (InstallApplicationEventHandler(switchSpace, 1, &pressed, NULL, NULL))
            return alert(@"Couldn’t start keyboard shortcuts. Reopen QuickSpaces.");
        EventHotKeyRef keys[2];
        OSStatus status = registerArrows(controlKey, keys);
        if (status == eventHotKeyExistsErr)
            return alert(@"Another app has exclusive use of a Control + Arrow shortcut. Quit that app and reopen QuickSpaces.");
        if (status)
            return alert([NSString stringWithFormat:@"macOS couldn’t register Control + Arrow (error %d). Reopen QuickSpaces.", (int)status]);

        NSStatusItem *item = [NSStatusBar.systemStatusBar statusItemWithLength:NSVariableStatusItemLength];
        item.button.image = [NSImage imageWithSystemSymbolName:@"rectangle.on.rectangle"
                                     accessibilityDescription:@"QuickSpaces"];
        item.button.toolTip = @"Switch Spaces with ⌃← or ⌃→";
        item.menu = [NSMenu new];
        [item.menu addItemWithTitle:@"Quit QuickSpaces" action:@selector(terminate:) keyEquivalent:@"q"];
        [NSApp run];
    }
    return 0;
}
#endif
