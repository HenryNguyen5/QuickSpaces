#import <ServiceManagement/ServiceManagement.h>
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

extern int CGSMainConnectionID(void) __attribute__((weak_import));
extern CFArrayRef CGSCopyManagedDisplaySpaces(int) __attribute__((weak_import));

static bool hasNeighbor(NSDictionary *display, Direction direction) {
    NSArray *spaces = display[@"Spaces"];
    NSNumber *current = display[@"Current Space"][@"id64"];
    if (!current || !spaces.count) return false;
    for (NSUInteger i = 0; i < spaces.count; i++) {
        if ([current isEqual:spaces[i][@"id64"]])
            return direction == Left ? i > 0 : i + 1 < spaces.count;
    }
    return false;
}

static NSDictionary *cursorDisplay(void) {
    if (!CGSMainConnectionID || !CGSCopyManagedDisplaySpaces) return nil;
    NSArray *displays = CFBridgingRelease(CGSCopyManagedDisplaySpaces(CGSMainConnectionID()));
    if (displays.count <= 1) return displays.firstObject;

    for (NSScreen *screen in NSScreen.screens) {
        if (!NSPointInRect(NSEvent.mouseLocation, screen.frame)) continue;
        NSNumber *number = screen.deviceDescription[@"NSScreenNumber"];
        CFUUIDRef uuid = CGDisplayCreateUUIDFromDisplayID(number.unsignedIntValue);
        if (!uuid) return nil;
        NSString *identifier = CFBridgingRelease(CFUUIDCreateString(NULL, uuid));
        CFRelease(uuid);
        for (NSDictionary *display in displays)
            if ([identifier isEqual:display[@"Display Identifier"]]) return display;
    }
    return nil;
}

static OSStatus switchSpace(EventHandlerCallRef call, EventRef event, void *context) {
    (void)call;
    (void)context;
    EventHotKeyID key;
    OSStatus status = GetEventParameter(event, kEventParamDirectObject, typeEventHotKeyID,
                                       NULL, sizeof key, NULL, &key);
    if (status || key.signature != signature || key.id > 1) return eventNotHandledErr;

    Direction direction = key.id ? Right : Left;
    NSDictionary *display = cursorDisplay();
    if (display && !hasNeighbor(display, direction)) return noErr;

    NSNumber *natural = [NSUserDefaults.standardUserDefaults objectForKey:@"com.apple.swipescrolldirection"];
    BOOL modern = NSProcessInfo.processInfo.operatingSystemVersion.majorVersion >= 27;
    NSArray *events = swipeEvents(direction, modern, !natural || natural.boolValue);
    for (id swipe in events) CGEventPost(kCGSessionEventTap, (__bridge CGEventRef)swipe);
    return noErr;
}

static void showError(NSString *message) {
    NSAlert *alert = [NSAlert new];
    alert.messageText = @"QuickSpaces";
    alert.informativeText = message;
    [NSApp activateIgnoringOtherApps:YES];
    [alert runModal];
}

@interface SpacesMenu : NSObject <NSMenuDelegate> {
    NSMenuItem *login;
}
@property(strong) NSStatusItem *item;
@end

@implementation SpacesMenu

- (void)refresh {
    SMAppServiceStatus status = SMAppService.mainAppService.status;
    login.state = status == SMAppServiceStatusEnabled ? NSControlStateValueOn :
        status == SMAppServiceStatusRequiresApproval ? NSControlStateValueMixed : NSControlStateValueOff;
}

- (void)menuWillOpen:(NSMenu *)menu {
    [self refresh];
}

- (void)toggleLogin:(id)sender {
    SMAppService *service = SMAppService.mainAppService;
    NSError *error = nil;
    if (service.status == SMAppServiceStatusEnabled)
        [service unregisterAndReturnError:&error];
    else if (service.status != SMAppServiceStatusRequiresApproval)
        [service registerAndReturnError:&error];
    [self refresh];
    if (service.status == SMAppServiceStatusRequiresApproval)
        [SMAppService openSystemSettingsLoginItems];
    else if (error)
        showError([NSString stringWithFormat:@"Check Login Items in System Settings. %@", error.localizedDescription]);
}

- (instancetype)init {
    if (!(self = [super init])) return nil;
    self.item = [NSStatusBar.systemStatusBar statusItemWithLength:NSVariableStatusItemLength];
    NSMenu *menu = [NSMenu new];
    menu.delegate = self;
    self.item.button.image = [NSImage imageWithSystemSymbolName:@"rectangle.on.rectangle"
                                     accessibilityDescription:@"QuickSpaces"];
    self.item.button.toolTip = @"Switch Spaces with ⌃← or ⌃→";
    login = [menu addItemWithTitle:@"Launch at Login" action:@selector(toggleLogin:) keyEquivalent:@""];
    login.target = self;
    [menu addItem:NSMenuItem.separatorItem];
    [menu addItemWithTitle:@"Quit QuickSpaces" action:@selector(terminate:) keyEquivalent:@"q"];
    self.item.menu = menu;
    [self refresh];
    return self;
}
@end

#ifndef TESTING
int main(void) {
    @autoreleasepool {
        [NSApplication sharedApplication];
        if (!CGPreflightPostEventAccess() && !CGRequestPostEventAccess()) {
            showError(@"Allow QuickSpaces in System Settings → Privacy & Security → Accessibility, then reopen QuickSpaces.");
            return 1;
        }
        EventTypeSpec pressed = {kEventClassKeyboard, kEventHotKeyPressed};
        if (InstallApplicationEventHandler(switchSpace, 1, &pressed, NULL, NULL)) {
            showError(@"Couldn’t start keyboard shortcuts. Reopen QuickSpaces.");
            return 1;
        }
        EventHotKeyRef keys[2];
        OSStatus status = registerArrows(controlKey, keys);
        if (status == eventHotKeyExistsErr) {
            showError(@"Another app has exclusive use of a Control + Arrow shortcut. Quit that app and reopen QuickSpaces.");
            return 1;
        }
        if (status) {
            showError([NSString stringWithFormat:@"macOS couldn’t register Control + Arrow (error %d). Reopen QuickSpaces.", (int)status]);
            return 1;
        }
        __attribute__((objc_precise_lifetime)) SpacesMenu *menu = [SpacesMenu new];
        (void)menu;
        [NSApp run];
    }
    return 0;
}
#endif
