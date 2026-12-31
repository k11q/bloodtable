// Puts the menus of `ui.Menu` (its wire format is in Blood's pkg/ui/menu.blood) into the menu bar that the toolkit made.
#import <AppKit/AppKit.h>
#import <Security/Security.h>
#import <LocalAuthentication/LocalAuthentication.h>
#include <fcntl.h>
#include <objc/runtime.h>
#include <unistd.h>

static int g_pipe[2] = {-1, -1};

// Keys are only shown. What they do depends on where the user is, so the window handles them.
@interface BloodMenu : NSMenu
@end
@implementation BloodMenu
- (BOOL)performKeyEquivalent:(NSEvent *)event {
    (void)event;
    return NO;
}
@end

static NSMutableArray<NSString *> *g_dropped;

static NSDragOperation files_over(id self, SEL name, id<NSDraggingInfo> info) {
    (void)self, (void)name;
    return info.draggingSourceOperationMask & NSDragOperationCopy;
}

// The paths wait until the app asks for them.
static BOOL files_dropped(id self, SEL name, id<NSDraggingInfo> info) {
    (void)self, (void)name;
    NSArray<NSURL *> *urls = [info.draggingPasteboard readObjectsForClasses:@[NSURL.class] options:@{NSPasteboardURLReadingFileURLsOnlyKey: @YES}];
    if (urls.count == 0) return NO;
    if (!g_dropped) g_dropped = [NSMutableArray new];
    // The title of the window comes first.
    if (g_dropped.count == 0) [g_dropped addObject:info.draggingDestinationWindow.title ?: @""];
    for (NSURL *url in urls) [g_dropped addObject:url.path];
    uint32_t none = 0;
    (void)!write(g_pipe[1], &none, sizeof none);
    return YES;
}

static NSMutableArray<NSString *> *g_opened;

// Only one link can wait, so that a web page cannot pile them up.
static void open_urls(id self, SEL name, NSApplication *app, NSArray<NSURL *> *urls) {
    (void)self, (void)name, (void)app;
    if (!g_opened) g_opened = [NSMutableArray new];
    for (NSURL *url in urls) {
        NSString *one = url.fileURL ? url.path : url.absoluteString;
        if (!url.fileURL) [g_opened filterUsingPredicate:[NSPredicate predicateWithFormat:@"SELF BEGINSWITH '/'"]];
        if (one) [g_opened addObject:one];
    }
    uint32_t none = 0;
    (void)!write(g_pipe[1], &none, sizeof none);
}

@interface BloodMenuTarget : NSObject <NSMenuItemValidation>
@end
@implementation BloodMenuTarget
- (void)choose:(NSMenuItem *)item {
    uint32_t id = (uint32_t)item.tag;
    // A full pipe means that nobody reads, so nothing is lost.
    (void)!write(g_pipe[1], &id, sizeof id);
}
// Only wakes the app.
- (void)colorsChanged:(NSNotification *)note {
    (void)note;
    uint32_t none = 0;
    (void)!write(g_pipe[1], &none, sizeof none);
}
// Its delegate gets what none of the window's views takes, and learns that here.
- (void)windowShown:(NSNotification *)note {
    NSWindow *window = note.object;
    // Not the panels of macOS.
    if (![window isMemberOfClass:NSWindow.class] || !window.delegate) return;
    class_addMethod([window.delegate class], @selector(draggingEntered:), (IMP)files_over, "Q@:@");
    class_addMethod([window.delegate class], @selector(performDragOperation:), (IMP)files_dropped, "B@:@");
    [window registerForDraggedTypes:@[NSPasteboardTypeFileURL]];
}
- (BOOL)validateMenuItem:(NSMenuItem *)item {
    return [item.representedObject boolValue];
}
@end

static BloodMenuTarget *g_target;
static NSMutableArray<NSMenuItem *> *g_added;

// A button this narrow is only a symbol, and nobody can read what it does.
static const CGFloat SYMBOL_W = 44;
static const NSTimeInterval TIP_AFTER = 0.6;
static NSPanel *g_tip;
static NSTimer *g_tip_wait;

// What VoiceOver would say about the symbol at this point of the screen.
static NSString *symbol_at(NSWindow *window, NSPoint at, NSRect *frame) {
    id part = [window.contentView accessibilityHitTest:at];
    if (![part respondsToSelector:@selector(accessibilityValue)] || ![part respondsToSelector:@selector(accessibilityFrame)]) return nil;
    *frame = [part accessibilityFrame];
    BOOL small = frame->size.width > 0 && frame->size.width <= SYMBOL_W && frame->size.height <= SYMBOL_W;
    if (!small || !NSPointInRect(at, *frame)) return nil;
    // The toolkit keeps there what `describe` says.
    id text = [[part accessibilityRole] isEqualToString:NSAccessibilityButtonRole] ? [part accessibilityValue] : nil;
    return [text isKindOfClass:NSString.class] ? [text stringByReplacingOccurrencesOfString:@"  " withString:@" "] : nil;
}

static void hide_tip(void) {
    [g_tip_wait invalidate];
    g_tip_wait = nil;
    [g_tip orderOut:nil];
}

static void show_tip(NSWindow *window, NSPoint at) {
    NSRect frame;
    NSString *text = window.isVisible ? symbol_at(window, at, &frame) : nil;
    if (text.length == 0) return;
    if (!g_tip) {
        g_tip = [[NSPanel alloc] initWithContentRect:NSZeroRect styleMask:NSWindowStyleMaskBorderless | NSWindowStyleMaskNonactivatingPanel backing:NSBackingStoreBuffered defer:YES];
        g_tip.level = NSStatusWindowLevel;
        g_tip.ignoresMouseEvents = YES;
        g_tip.opaque = NO;
        g_tip.backgroundColor = NSColor.clearColor;
        g_tip.hasShadow = YES;
        g_tip.releasedWhenClosed = NO;
    }
    NSTextField *label = [NSTextField labelWithString:text];
    label.font = [NSFont toolTipsFontOfSize:0];
    NSSize size = label.fittingSize;
    CGFloat w = ceil(size.width) + 16, h = ceil(size.height) + 8;
    NSVisualEffectView *back = [[NSVisualEffectView alloc] initWithFrame:NSMakeRect(0, 0, w, h)];
    back.material = NSVisualEffectMaterialToolTip;
    back.state = NSVisualEffectStateActive;
    back.wantsLayer = YES;
    back.layer.cornerRadius = 5;
    label.frame = NSMakeRect(8, 4, ceil(size.width), ceil(size.height));
    [back addSubview:label];
    g_tip.appearance = window.effectiveAppearance;
    NSRect screen = window.screen.visibleFrame;
    CGFloat x = MAX(NSMinX(screen), MIN(NSMidX(frame) - w / 2, NSMaxX(screen) - w));
    CGFloat y = NSMinY(frame) - h - 4;
    if (y < NSMinY(screen)) y = NSMaxY(frame) + 4;
    [g_tip setFrame:NSMakeRect(x, y, w, h) display:NO];
    g_tip.contentView = back;
    [g_tip orderFrontRegardless];
}

// The names of symbols appear once the pointer rests on them.
static void watch_pointer(void) {
    NSEventMask all = NSEventMaskMouseMoved | NSEventMaskLeftMouseDown | NSEventMaskRightMouseDown | NSEventMaskScrollWheel | NSEventMaskKeyDown | NSEventMaskMouseExited;
    [NSEvent addLocalMonitorForEventsMatchingMask:all handler:^NSEvent *(NSEvent *event) {
        hide_tip();
        NSWindow *window = event.window;
        if (event.type != NSEventTypeMouseMoved || !window || window == g_tip) return event;
        NSPoint at = [window convertPointToScreen:event.locationInWindow];
        g_tip_wait = [NSTimer scheduledTimerWithTimeInterval:TIP_AFTER repeats:NO block:^(NSTimer *timer) {
            (void)timer;
            g_tip_wait = nil;
            show_tip(window, at);
        }];
        return event;
    }];
    [NSNotificationCenter.defaultCenter addObserverForName:NSApplicationDidResignActiveNotification object:nil queue:nil usingBlock:^(NSNotification *note) { (void)note; hide_tip(); }];
}

int32_t blood_macshell_fd(void) {
    if (g_pipe[0] < 0 && pipe(g_pipe) == 0) {
        for (int i = 0; i < 2; i++) {
            fcntl(g_pipe[i], F_SETFL, O_NONBLOCK);
            fcntl(g_pipe[i], F_SETFD, FD_CLOEXEC);
        }
        g_target = [BloodMenuTarget new];
        [NSDistributedNotificationCenter.defaultCenter addObserver:g_target selector:@selector(colorsChanged:) name:@"AppleInterfaceThemeChangedNotification" object:nil suspensionBehavior:NSNotificationSuspensionBehaviorDeliverImmediately];
        [NSNotificationCenter.defaultCenter addObserver:g_target selector:@selector(windowShown:) name:NSWindowDidChangeOcclusionStateNotification object:nil];
        watch_pointer();
        // The toolkit's delegate does not know this. macOS asks for it when the delegate is set, so it learns it before.
        class_addMethod(NSClassFromString(@"UiAppDelegate"), @selector(application:openURLs:), (IMP)open_urls, "v@:@@");
    }
    return g_pipe[0];
}

// From any thread. Before there is a pipe, or once it is full, nobody needs it.
void blood_macshell_wake(void) {
    uint32_t none = 0;
    (void)!write(g_pipe[1], &none, sizeof none);
}

int32_t blood_macshell_dark(void) {
    return [[NSUserDefaults.standardUserDefaults stringForKey:@"AppleInterfaceStyle"] isEqualToString:@"Dark"];
}

// The families with a line break between them. Those that no longer fit are left out.
uint64_t blood_macshell_fonts(uint8_t *out, uint64_t cap) {
    @autoreleasepool {
        NSMutableSet<NSString *> *found = [NSMutableSet new];
        for (NSString *name in [NSFontManager.sharedFontManager availableFontNamesWithTraits:NSFixedPitchFontMask]) {
            NSFont *font = [NSFont fontWithName:name size:13];
            // Some have only pictures or other signs. A dot marks the system's own ones, which cannot be asked for.
            if (font.familyName && ![font.familyName hasPrefix:@"."] && [font.coveredCharacterSet characterIsMember:'a'] && !(font.fontDescriptor.symbolicTraits & NSFontDescriptorTraitItalic)) [found addObject:font.familyName];
        }
        uint64_t len = 0;
        for (NSString *family in [found.allObjects sortedArrayUsingSelector:@selector(localizedCaseInsensitiveCompare:)]) {
            NSData *text = [family dataUsingEncoding:NSUTF8StringEncoding];
            if (len + text.length + 1 > cap) break;
            if (len > 0) out[len++] = '\n';
            memcpy(out + len, text.bytes, text.length);
            len += text.length;
        }
        return len;
    }
}

// One path at a time, and zero after the last.
static uint64_t take_first(NSMutableArray<NSString *> *all, uint8_t *out, uint64_t cap) {
    @autoreleasepool {
        while (all.count > 0) {
            NSData *path = [all.firstObject dataUsingEncoding:NSUTF8StringEncoding];
            [all removeObjectAtIndex:0];
            if (path.length == 0 || path.length > cap) continue;
            memcpy(out, path.bytes, path.length);
            return path.length;
        }
        return 0;
    }
}

uint64_t blood_macshell_dropped(uint8_t *out, uint64_t cap) { return take_first(g_dropped, out, cap); }

uint64_t blood_macshell_opened(uint8_t *out, uint64_t cap) { return take_first(g_opened, out, cap); }

// Zero if nothing was chosen.
uint32_t blood_macshell_take(void) {
    uint32_t id = 0;
    return read(g_pipe[0], &id, sizeof id) == (ssize_t)sizeof id ? id : 0;
}

static NSMenu *g_dock;

static NSMenu *dock_menu(id self, SEL name, NSApplication *app) {
    (void)self, (void)name, (void)app;
    return g_dock;
}

// The toolkit's delegate has no menu for the Dock, so it learns to answer.
static void add_dock_menu(void) {
    g_dock = [[BloodMenu alloc] initWithTitle:@"Dock"];
    if (NSApp.delegate) class_addMethod([NSApp.delegate class], @selector(applicationDockMenu:), (IMP)dock_menu, "@@:@");
}

static NSMenu *menu_named(NSString *title) {
    if ([title isEqualToString:@"Dock"]) return g_dock;
    NSMenu *bar = NSApp.mainMenu;
    if ([title isEqualToString:@"App"]) return bar.itemArray.firstObject.submenu;
    for (NSMenuItem *top in bar.itemArray) if (!top.hidden && [top.submenu.title isEqualToString:title]) return top.submenu;
    return nil;
}

// Makes a menu of ours, in the usual order: File first, Help last, others before Window.
static NSMenu *add_menu(NSString *title) {
    NSMenu *bar = NSApp.mainMenu;
    NSMenu *menu = [[BloodMenu alloc] initWithTitle:title];
    NSMenuItem *top = [[NSMenuItem alloc] initWithTitle:title action:nil keyEquivalent:@""];
    top.submenu = menu;
    NSInteger at = bar.numberOfItems;
    if ([title isEqualToString:@"File"]) at = 1;
    else if ([title isEqualToString:@"Help"]) NSApp.helpMenu = menu;
    else for (NSInteger i = 0; i < bar.numberOfItems; i++) if ([bar itemAtIndex:i].submenu == NSApp.windowsMenu) at = i;
    [bar insertItem:top atIndex:at];
    return menu;
}

static NSString *key_text(uint32_t code) {
    // The toolkit's own codes, from `KEY_INSERT` to `KEY_END`, and from `KEY_F1`.
    static const uint32_t moves[] = {NSInsertFunctionKey, NSDeleteFunctionKey, NSLeftArrowFunctionKey, NSRightArrowFunctionKey, NSUpArrowFunctionKey, NSDownArrowFunctionKey, NSPageUpFunctionKey, NSPageDownFunctionKey, NSHomeFunctionKey, NSEndFunctionKey};
    if (code == 127) code = NSBackspaceCharacter;
    else if (code >= 57348 && code <= 57357) code = moves[code - 57348];
    else if (code >= 57364 && code <= 57398) code = NSF1FunctionKey + code - 57364;
    return [[NSString alloc] initWithBytes:&code length:4 encoding:NSUTF32LittleEndianStringEncoding] ?: @"";
}

static NSEventModifierFlags key_flags(uint16_t mods) {
    return (mods & 1 ? NSEventModifierFlagShift : 0) | (mods & 2 ? NSEventModifierFlagOption : 0)
        | (mods & 4 ? NSEventModifierFlagControl : 0) | (mods & 8 ? NSEventModifierFlagCommand : 0);
}

static void keep(NSMenuItem *item) { [g_added addObject:item]; }

// The toolkit's own menu runs its keys, so it is hidden and only answers to them.
static NSMenu *replace(NSString *title) {
    NSMenu *old = menu_named(title);
    if (!old || [old isKindOfClass:BloodMenu.class]) return nil;
    for (NSMenuItem *top in NSApp.mainMenu.itemArray) if (top.submenu == old) top.hidden = YES;
    return add_menu(title);
}

static void replace_menus(void) {
    NSMenu *edit = replace(@"Edit");
    [edit addItemWithTitle:@"Cut" action:@selector(cut:) keyEquivalent:@"x"];
    [edit addItemWithTitle:@"Copy" action:@selector(copy:) keyEquivalent:@"c"];
    [edit addItemWithTitle:@"Paste" action:@selector(paste:) keyEquivalent:@"v"];
    [edit addItemWithTitle:@"Select All" action:@selector(selectAll:) keyEquivalent:@"a"];
    NSMenu *menu = replace(@"View");
    NSMenuItem *full = [menu addItemWithTitle:@"Enter Full Screen" action:@selector(toggleFullScreen:) keyEquivalent:@"f"];
    full.keyEquivalentModifierMask = NSEventModifierFlagCommand | NSEventModifierFlagControl;
}

// What the toolkit's own menus leave out.
static void complete_menus(void) {
    NSMenu *app = menu_named(@"App");
    NSString *about = [NSString stringWithFormat:@"About %@", app.title];
    [app insertItemWithTitle:about action:@selector(orderFrontStandardAboutPanel:) keyEquivalent:@"" atIndex:0];
    [app insertItem:NSMenuItem.separatorItem atIndex:1];
    [NSApp.windowsMenu addItem:NSMenuItem.separatorItem];
    [NSApp.windowsMenu addItemWithTitle:@"Bring All to Front" action:@selector(arrangeInFront:) keyEquivalent:@""];
}

// `wire` comes from `Menu.encode_bytes`, which is always well formed and little endian.
void blood_macshell_set(const uint8_t *wire, uint64_t len) {
    @autoreleasepool {
        if (!NSApp.mainMenu) return;
        if (!g_added) { g_added = [NSMutableArray new]; replace_menus(); complete_menus(); add_dock_menu(); }
        for (NSMenuItem *item in g_added) [item.menu removeItem:item];
        [g_added removeAllObjects];
        // `outer` is the menu around `menu`, if that is in another one.
        NSMenu *menu = nil, *outer = nil;
        NSInteger at = 0, outer_at = 0;
        uint64_t i = 1;
        while (i < len) {
            uint8_t tag = wire[i++];
            if (tag == 1) {
                uint8_t flags = wire[i];
                uint32_t id; uint16_t n; uint32_t code = 0; uint16_t mods = 0;
                memcpy(&id, wire + i + 1, 4);
                memcpy(&n, wire + i + 5, 2);
                NSString *label = [[NSString alloc] initWithBytes:wire + i + 7 length:n encoding:NSUTF8StringEncoding];
                i += 7u + n;
                if (flags & 4) { memcpy(&code, wire + i, 4); memcpy(&mods, wire + i + 4, 2); i += 6; }
                NSMenuItem *item = [[NSMenuItem alloc] initWithTitle:label ?: @"" action:@selector(choose:) keyEquivalent:code ? key_text(code) : @""];
                item.keyEquivalentModifierMask = key_flags(mods);
                item.target = g_target;
                item.tag = (NSInteger)id;
                item.representedObject = @((flags & 1) != 0);
                item.state = flags & 2 ? NSControlStateValueOn : NSControlStateValueOff;
                if (menu) { [menu insertItem:item atIndex:at++]; keep(item); }
            } else if (tag == 2) {
                NSMenuItem *item = [NSMenuItem separatorItem];
                if (menu) { [menu insertItem:item atIndex:at++]; keep(item); }
            } else if (tag == 3) {
                uint16_t n;
                memcpy(&n, wire + i, 2);
                NSString *title = [[NSString alloc] initWithBytes:wire + i + 2 length:n encoding:NSUTF8StringEncoding];
                i += 2u + n;
                if (menu) {
                    NSMenuItem *item = [[NSMenuItem alloc] initWithTitle:title ?: @"" action:nil keyEquivalent:@""];
                    item.submenu = [[BloodMenu alloc] initWithTitle:title ?: @""];
                    [menu insertItem:item atIndex:at++];
                    keep(item);
                    outer = menu;
                    outer_at = at;
                    menu = item.submenu;
                } else menu = menu_named(title) ?: add_menu(title);
                // Below "About".
                at = !outer && [title isEqualToString:@"App"] ? 2 : 0;
            } else if (outer) {
                menu = outer;
                at = outer_at;
                outer = nil;
            } else {
                // Away from what the menu had already.
                if (at > 0 && at < menu.numberOfItems) { NSMenuItem *line = [NSMenuItem separatorItem]; [menu insertItem:line atIndex:at]; keep(line); }
                menu = nil;
            }
        }
    }
}

// Rows of a table in a drop, on a square with round corners as macOS has them.
static void draw_icon(NSColor *back) {
    [back setFill];
    [[NSBezierPath bezierPathWithRoundedRect:NSMakeRect(100, 100, 824, 824) xRadius:185 yRadius:185] fill];
    NSBezierPath *drop = [NSBezierPath bezierPath];
    [drop moveToPoint:NSMakePoint(512, 812)];
    [drop curveToPoint:NSMakePoint(732, 432) controlPoint1:NSMakePoint(572, 692) controlPoint2:NSMakePoint(732, 572)];
    [drop appendBezierPathWithArcWithCenter:NSMakePoint(512, 432) radius:220 startAngle:0 endAngle:180 clockwise:YES];
    [drop curveToPoint:NSMakePoint(512, 812) controlPoint1:NSMakePoint(292, 572) controlPoint2:NSMakePoint(452, 692)];
    [[NSColor colorWithSRGBRed:0.84 green:0.12 blue:0.18 alpha:1] setFill];
    [drop fill];
    [drop addClip];
    [back setFill];
    for (int i = 0; i < 3; i++) NSRectFill(NSMakeRect(100, 312 + i * 110, 824, 26));
    NSRectFill(NSMakeRect(424, 100, 26, 824));
}

void blood_macshell_icon(uint32_t which) {
    @autoreleasepool {
        NSColor *back = which == 1 ? NSColor.whiteColor : [NSColor colorWithSRGBRed:0.09 green:0.09 blue:0.10 alpha:1];
        NSApp.applicationIconImage = which == 0 ? nil : [NSImage imageWithSize:NSMakeSize(1024, 1024) flipped:NO drawingHandler:^BOOL(NSRect all) {
            (void)all;
            draw_icon(back);
            return YES;
        }];
    }
}

static NSEvent *mouse_event(NSEventType type, NSWindow *window, NSPoint at) {
    return [NSEvent mouseEventWithType:type location:at modifierFlags:0 timestamp:NSProcessInfo.processInfo.systemUptime windowNumber:window.windowNumber context:nil eventNumber:0 clickCount:1 pressure:0];
}

@interface BloodDragSource : NSObject <NSDraggingSource>
@property(weak) NSWindow *window;
@end
@implementation BloodDragSource
- (NSDragOperation)draggingSession:(NSDraggingSession *)session sourceOperationMaskForDraggingContext:(NSDraggingContext)context {
    (void)session;
    return context == NSDraggingContextOutsideApplication ? NSDragOperationCopy : NSDragOperationNone;
}
// macOS keeps the release for itself, and without it the toolkit would think that the button is still down.
- (void)draggingSession:(NSDraggingSession *)session endedAtPoint:(NSPoint)point operation:(NSDragOperation)operation {
    (void)session, (void)operation;
    NSWindow *window = self.window;
    if (window) [NSApp postEvent:mouse_event(NSEventTypeLeftMouseUp, window, [window convertPointFromScreen:point]) atStart:NO];
}
@end

int32_t blood_macshell_drag(const uint8_t *text, uint64_t len) {
    @autoreleasepool {
        static BloodDragSource *source;
        NSWindow *window = NSApp.currentEvent.window ?: NSApp.keyWindow;
        NSString *string = [[NSString alloc] initWithBytes:text length:len encoding:NSUTF8StringEncoding];
        if (!window || !string || !(NSEvent.pressedMouseButtons & 1)) return 0;
        if (!source) source = [BloodDragSource new];
        source.window = window;
        NSPoint at = window.mouseLocationOutsideOfEventStream;
        NSView *view = window.contentView;
        NSPoint in_view = [view convertPoint:at fromView:nil];
        NSImage *image = [NSImage imageWithSystemSymbolName:@"tablecells" accessibilityDescription:nil];
        NSDraggingItem *item = [[NSDraggingItem alloc] initWithPasteboardWriter:string];
        [item setDraggingFrame:NSMakeRect(in_view.x, in_view.y, 32, 26) contents:image];
        return [view beginDraggingSessionWithItems:@[item] event:mouse_event(NSEventTypeLeftMouseDragged, window, at) source:source] != nil;
    }
}

int32_t blood_macshell_foreground(int32_t fd) { return tcgetpgrp(fd); }

void blood_macshell_raise(const uint8_t *title, uint64_t len) {
    NSString *wanted = [[NSString alloc] initWithBytes:title length:len encoding:NSUTF8StringEncoding];
    for (NSWindow *w in NSApp.windows) if (w.visible && [w.title isEqualToString:wanted]) { [w makeKeyAndOrderFront:nil]; return; }
}

void blood_macshell_beep(void) {
    if (NSApp == nil) return;
    if (NSApp.isActive) NSBeep(); else [NSApp requestUserAttention:NSInformationalRequest];
}

int32_t blood_macshell_notice_settings(void) {
    return [NSWorkspace.sharedWorkspace openURL:[NSURL URLWithString:@"x-apple.systempreferences:com.apple.Notifications-Settings.extension"]];
}

int32_t blood_macshell_trash(const uint8_t *path, uint64_t len) {
    @autoreleasepool {
        NSString *p = [[NSString alloc] initWithBytes:path length:len encoding:NSUTF8StringEncoding];
        return p != nil && [NSFileManager.defaultManager trashItemAtURL:[NSURL fileURLWithPath:p] resultingItemURL:nil error:nil];
    }
}

// Draws an SVG with `side` as its longer side: four bytes each for the width and the height, then the pixels, whose colours
// are multiplied with their alpha. Zero if it is damaged, and -1 if it takes too long. macOS loads nothing that it links to.
// shortcut: one that takes too long goes on in the background until the app ends. Draw in another process if that is a problem.
int32_t blood_macshell_svg(const uint8_t *svg, uint64_t len, uint8_t *out, uint64_t out_len, uint64_t side) {
    NSData *data = [NSData dataWithBytes:svg length:len];
    __block NSData *pixels = nil;
    __block uint32_t w = 0, h = 0;
    dispatch_semaphore_t done = dispatch_semaphore_create(0);
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        @autoreleasepool {
            NSImage *image = [[NSImage alloc] initWithData:data];
            NSSize size = image.size;
            if (size.width >= 1 && size.height >= 1) {
                double scale = side / MAX(size.width, size.height);
                size_t pw = (size_t)MAX(size.width * scale, 1), ph = (size_t)MAX(size.height * scale, 1);
                NSMutableData *made = [NSMutableData dataWithLength:pw * ph * 4];
                CGColorSpaceRef space = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
                CGContextRef to = CGBitmapContextCreate(made.mutableBytes, pw, ph, 8, pw * 4, space, (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
                CGColorSpaceRelease(space);
                if (to) {
                    [NSGraphicsContext saveGraphicsState];
                    NSGraphicsContext.currentContext = [NSGraphicsContext graphicsContextWithCGContext:to flipped:NO];
                    [image drawInRect:NSMakeRect(0, 0, pw, ph)];
                    [NSGraphicsContext restoreGraphicsState];
                    CGContextRelease(to);
                    w = (uint32_t)pw; h = (uint32_t)ph; pixels = made;
                }
            }
        }
        dispatch_semaphore_signal(done);
    });
    if (dispatch_semaphore_wait(done, dispatch_time(DISPATCH_TIME_NOW, 2 * NSEC_PER_SEC)) != 0) return -1;
    if (!pixels || pixels.length + 8 > out_len) return 0;
    memcpy(out, &w, 4); memcpy(out + 4, &h, 4); memcpy(out + 8, pixels.bytes, pixels.length);
    return 1;
}

// Draws an SVG into a PDF with one page of its size, where texts and lines stay such. Only for those that this app made.
int32_t blood_macshell_pdf(const uint8_t *svg, uint64_t len, const uint8_t *path, uint64_t path_len) {
    @autoreleasepool {
        NSImage *image = [[NSImage alloc] initWithData:[NSData dataWithBytes:svg length:len]];
        NSString *p = [[NSString alloc] initWithBytes:path length:path_len encoding:NSUTF8StringEncoding];
        if (image == nil || p == nil || image.size.width < 1 || image.size.height < 1) return 0;
        CGRect page = CGRectMake(0, 0, image.size.width, image.size.height);
        NSMutableData *made = [NSMutableData data];
        CGDataConsumerRef into = CGDataConsumerCreateWithCFData((__bridge CFMutableDataRef)made);
        CGContextRef to = CGPDFContextCreate(into, &page, NULL);
        CGDataConsumerRelease(into);
        if (to == NULL) return 0;
        CGPDFContextBeginPage(to, NULL);
        [NSGraphicsContext saveGraphicsState];
        NSGraphicsContext.currentContext = [NSGraphicsContext graphicsContextWithCGContext:to flipped:NO];
        [image drawInRect:page];
        [NSGraphicsContext restoreGraphicsState];
        CGPDFContextEndPage(to);
        CGPDFContextClose(to);
        CGContextRelease(to);
        return [made writeToFile:p atomically:YES];
    }
}

// Quitting and closing arrive as the same event, but only one of them comes from the frame of the window or from Shift-Command-W.
int32_t blood_macshell_closing(void) {
    NSEvent *e = NSApp.currentEvent;
    if (e == nil) return 0;
    if (e.type == NSEventTypeKeyDown) return [e.charactersIgnoringModifiers.lowercaseString isEqualToString:@"w"];
    if (e.type != NSEventTypeLeftMouseDown && e.type != NSEventTypeLeftMouseUp) return 0;
    NSWindow *window = e.window;
    return window != nil && (window.styleMask & NSWindowStyleMaskClosable) && e.locationInWindow.y > window.contentLayoutRect.size.height - 40;
}

int32_t blood_macshell_swap(const uint8_t *one, uint64_t one_len, const uint8_t *other, uint64_t other_len) {
    @autoreleasepool {
        NSString *a = [[NSString alloc] initWithBytes:one length:one_len encoding:NSUTF8StringEncoding];
        NSString *b = [[NSString alloc] initWithBytes:other length:other_len encoding:NSUTF8StringEncoding];
        return a != nil && b != nil && renamex_np(a.fileSystemRepresentation, b.fileSystemRepresentation, RENAME_SWAP) == 0;
    }
}

// Which apps may read a password without a question is only in the older functions for the Keychain, which macOS still has.
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"

static NSDictionary *item(NSString *service, NSString *account) {
    return @{(id)kSecClass: (id)kSecClassGenericPassword, (id)kSecAttrService: service, (id)kSecAttrAccount: account};
}

static NSDictionary *with(NSDictionary *query, NSDictionary *more) {
    NSMutableDictionary *all = [query mutableCopy];
    [all addEntriesFromDictionary:more];
    return all;
}

static OSStatus forget(NSString *service, NSString *account) {
    NSData *s = [service dataUsingEncoding:NSUTF8StringEncoding], *a = [account dataUsingEncoding:NSUTF8StringEncoding];
    SecKeychainItemRef found = NULL;
    OSStatus status = SecKeychainFindGenericPassword(NULL, (UInt32)s.length, s.bytes, (UInt32)a.length, a.bytes, NULL, NULL, &found);
    if (status != errSecSuccess) return status;
    status = SecKeychainItemDelete(found);
    CFRelease(found);
    return status;
}

// `SecItemDelete` refuses if another version of the app saved the password, but this does not. Whether it is gone.
int32_t blood_macshell_forget(const uint8_t *service, uint64_t service_len, const uint8_t *account, uint64_t account_len) {
    @autoreleasepool {
        NSString *s = [[NSString alloc] initWithBytes:service length:service_len encoding:NSUTF8StringEncoding];
        NSString *a = [[NSString alloc] initWithBytes:account length:account_len encoding:NSUTF8StringEncoding];
        return s != nil && a != nil && forget(s, a) == errSecSuccess;
    }
}

static NSMutableDictionary<NSString *, NSData *> *g_secrets;
static NSString *const COPY = @" (update)";

// Without an Apple certificate, macOS knows an app only by its exact contents, and lets only the one that saved a password read
// it. So after an update it would ask for each of them. Instead, the old version reads them here, and gives them to the new one,
// which saves them again as its own. This never asks: those that this version cannot read stay as they are. Returns how many there are.
int32_t blood_macshell_gather(const uint8_t *service_name, uint64_t len) {
    @autoreleasepool {
        NSString *service = [[NSString alloc] initWithBytes:service_name length:len encoding:NSUTF8StringEncoding];
        CFTypeRef found = NULL;
        g_secrets = [NSMutableDictionary new];
        SecKeychainSetUserInteractionAllowed(false);
        SecItemCopyMatching((__bridge CFDictionaryRef)@{(id)kSecClass: (id)kSecClassGenericPassword, (id)kSecAttrService: service, (id)kSecMatchLimit: (id)kSecMatchLimitAll, (id)kSecReturnAttributes: @YES}, &found);
        for (NSDictionary *one in (__bridge_transfer NSArray *)found) {
            NSString *account = one[(id)kSecAttrAccount];
            // An update that was cut off left this. It is the only one, unless its name is taken.
            if ([account isKindOfClass:NSString.class] && [account hasSuffix:COPY]) {
                NSString *was = [account substringToIndex:account.length - COPY.length];
                if (SecItemUpdate((__bridge CFDictionaryRef)item(service, account), (__bridge CFDictionaryRef)@{(id)kSecAttrAccount: was}) != errSecSuccess) { forget(service, account); continue; }
                account = was;
            }
            CFTypeRef secret = NULL;
            if ([account isKindOfClass:NSString.class] && SecItemCopyMatching((__bridge CFDictionaryRef)with(item(service, account), @{(id)kSecReturnData: @YES}), &secret) == errSecSuccess)
                g_secrets[account] = (__bridge_transfer NSData *)secret;
        }
        SecKeychainSetUserInteractionAllowed(true);
        return (int32_t)g_secrets.count;
    }
}

// Gives what was gathered to the program at `path`, through a pipe that nobody else can read. Whether it took all.
int32_t blood_macshell_give(const uint8_t *path, uint64_t len) {
    @autoreleasepool {
        NSData *all = [NSPropertyListSerialization dataWithPropertyList:g_secrets ?: @{} format:NSPropertyListBinaryFormat_v1_0 options:0 error:nil];
        g_secrets = nil;
        NSTask *task = [NSTask new];
        NSPipe *pipe = [NSPipe pipe];
        task.executableURL = [NSURL fileURLWithPath:[[NSString alloc] initWithBytes:path length:len encoding:NSUTF8StringEncoding]];
        task.arguments = @[@"--keep-passwords"];
        task.standardInput = pipe;
        dispatch_semaphore_t done = dispatch_semaphore_create(0);
        task.terminationHandler = ^(NSTask *ended) { (void)ended; dispatch_semaphore_signal(done); };
        if (![task launchAndReturnError:nil]) return 0;
        fcntl(pipe.fileHandleForWriting.fileDescriptor, F_SETNOSIGPIPE, 1);
        BOOL sent = [pipe.fileHandleForWriting writeData:all error:nil] && [pipe.fileHandleForWriting closeAndReturnError:nil];
        if (dispatch_semaphore_wait(done, dispatch_time(DISPATCH_TIME_NOW, 20 * NSEC_PER_SEC)) != 0) { [task terminate]; return 0; }
        return sent && task.terminationStatus == 0;
    }
}

// The new version's side: saves each password that is still there again. There is always a whole one, also if this ends in between.
int32_t blood_macshell_keep(const uint8_t *service_name, uint64_t len) {
    @autoreleasepool {
        NSString *service = [[NSString alloc] initWithBytes:service_name length:len encoding:NSUTF8StringEncoding];
        NSDictionary *all = [NSPropertyListSerialization propertyListWithData:[NSFileHandle.fileHandleWithStandardInput readDataToEndOfFile] options:0 format:nil error:nil];
        if (![all isKindOfClass:NSDictionary.class]) return 0;
        int32_t whole = 1;
        SecKeychainSetUserInteractionAllowed(false);
        for (NSString *account in all) {
            if (SecItemCopyMatching((__bridge CFDictionaryRef)item(service, account), NULL) != errSecSuccess) continue;
            NSString *copy = [account stringByAppendingString:COPY];
            forget(service, copy);
            if (SecItemAdd((__bridge CFDictionaryRef)with(item(service, copy), @{(id)kSecValueData: all[account]}), NULL) != errSecSuccess) { whole = 0; continue; }
            if (forget(service, account) != errSecSuccess) { forget(service, copy); whole = 0; continue; }
            if (SecItemUpdate((__bridge CFDictionaryRef)item(service, copy), (__bridge CFDictionaryRef)@{(id)kSecAttrAccount: account}) != errSecSuccess) whole = 0;
        }
        return whole;
    }
}
#pragma clang diagnostic pop

uint64_t blood_macshell_idle(void) {
    double s = CGEventSourceSecondsSinceLastEventType(kCGEventSourceStateCombinedSessionState, kCGAnyInputEventType);
    return s > 0 ? (uint64_t)s : 0;
}

static LAContext *g_ask;
static BOOL g_unlocked;

void blood_macshell_ask(const uint8_t *reason, uint64_t len) {
    if (g_ask) return;
    @autoreleasepool {
        // Loaded only now, because it is seldom needed and would slow down every start.
        [[NSBundle bundleWithPath:@"/System/Library/Frameworks/LocalAuthentication.framework"] load];
        g_ask = [NSClassFromString(@"LAContext") new];
        NSString *why = [[NSString alloc] initWithBytes:reason length:len encoding:NSUTF8StringEncoding];
        [g_ask evaluatePolicy:LAPolicyDeviceOwnerAuthentication localizedReason:why reply:^(BOOL ok, NSError *error) {
            // Without a password, whoever is at this Mac may use all of it anyway.
            BOOL open = ok || error.code == LAErrorPasscodeNotSet;
            dispatch_async(dispatch_get_main_queue(), ^{
                g_ask = nil;
                g_unlocked = open;
                uint32_t none = 0;
                (void)!write(g_pipe[1], &none, sizeof none);
            });
        }];
    }
}

int32_t blood_macshell_unlocked(void) {
    BOOL was = g_unlocked;
    g_unlocked = NO;
    return was;
}
