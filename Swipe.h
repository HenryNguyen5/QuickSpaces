// Dock swipe format adapted from jurplel/InstantSpaceSwitcher (MIT).
#import <Cocoa/Cocoa.h>
#import <mach/mach_time.h>

typedef enum { Left = -1, Right = 1 } Direction;
typedef enum { Began = 1, Changed = 2, Ended = 4 } Phase;

// macOS 27 reads the gesture from a packed IOHID queue entry.
// Positions and velocities use signed 16.16 fixed point.
#pragma pack(push, 1)
typedef struct {
    uint32_t size, type, options;
    uint8_t depth, reserved[3];
} HIDHeader;

typedef struct {
    uint64_t timestamp, sender;
    uint32_t options, attributes, count;
    HIDHeader touch;
    int32_t x, y, z;
    uint32_t mask;
    uint16_t motion, flavor;
    int32_t progress;
    HIDHeader velocity;
    int32_t vx, vy, vz;
} DockSwipe;
#pragma pack(pop)
_Static_assert(sizeof(DockSwipe) == 96, "Check the IOHID queue layout");

static CGEventRef attachSwipe(CGEventRef event, Phase phase, int sign) {
    NSData *bytes = CFBridgingRelease(CGEventCreateData(NULL, event));
    const uint8_t version[] = {0, 0, 0, 2};
    if (bytes.length < sizeof version || memcmp(bytes.bytes, version, sizeof version)) return NULL;

    DockSwipe swipe = {
        .timestamp = CGEventGetTimestamp(event) ?: mach_absolute_time(),
        .count = phase == Ended ? 2 : 1,
        .touch = {.size = 40, .type = 23, .options = (uint32_t)phase << 24},
        .x = 6553, .motion = 1, .flavor = 3, .progress = sign,
        .velocity = {.size = 28, .type = 9, .depth = 1},
        .vx = sign * 9999 * 65536,
    };
    uint16_t length = phase == Ended ? sizeof swipe : offsetof(DockSwipe, velocity);
    uint16_t tag[] = {htons(length), htons(4205)};
    NSMutableData *data = [bytes mutableCopy];
    [data appendBytes:tag length:sizeof tag];
    [data appendBytes:&swipe length:length];
    return CGEventCreateFromData(NULL, (__bridge CFDataRef)data);
}

static CGEventRef dockEvent(Phase phase, int sign, bool modern) {
    CGEventRef event = CGEventCreate(NULL);
    if (!event) return NULL;
    CGEventSetIntegerValueField(event, 55, 30);   // Dock control
    CGEventSetIntegerValueField(event, 110, 23);  // Fluid touch
    CGEventSetIntegerValueField(event, 123, 1);   // Horizontal
    CGEventSetIntegerValueField(event, 132, phase);
    // On macOS 26, near-zero travel can leave the destination windows blank.
    double progress = modern || phase == Began ? 0.000016 : 1.0;
    CGEventSetDoubleValueField(event, 124, sign * progress);
    if (!modern) {
        CGEventSetDoubleValueField(event, 129, sign * 2000);
        CGEventSetDoubleValueField(event, 130, sign * 2000);
        return event;
    }
    CGEventSetIntegerValueField(event, 134, phase);
    CGEventSetDoubleValueField(event, 138, 3);
    CGEventSetDoubleValueField(event, 169, mach_absolute_time());
    CGEventSetDoubleValueField(event, 125, 0.1);
    if (phase == Ended) CGEventSetDoubleValueField(event, 129, sign * 9999);
    CGEventRef result = attachSwipe(event, phase, sign);
    CFRelease(event);
    return result;
}

static NSArray *swipeEvents(Direction direction, bool modern, bool natural) {
    int sign = modern && natural ? -direction : direction;
    NSMutableArray *events = [NSMutableArray array];
    // Mission Control needs all three phases, even for a single keystroke.
    for (Phase phase = Began; phase <= Ended; phase *= 2) {
        CGEventRef event = dockEvent(phase, sign, modern);
        if (!event) return nil;
        [events addObject:CFBridgingRelease(event)];
        if (modern) {
            CGEventRef companion = CGEventCreate(NULL);
            if (!companion) return nil;
            CGEventSetIntegerValueField(companion, 55, 29);
            [events addObject:CFBridgingRelease(companion)];
        }
    }
    return events;
}
