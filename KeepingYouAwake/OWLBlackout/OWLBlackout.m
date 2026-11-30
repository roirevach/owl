//
//  OWLBlackout.m
//  Owl
//

#import "OWLBlackout.h"
#import <Carbon/Carbon.h>
#import <KYAApplicationSupport/KYAApplicationSupport.h>

static NSString * const OWLShortcutDefaultsKeyFormat = @"owl.shortcut.%u"; // {code, mods, label}
static const NSTimeInterval OWLGracePeriod = 1.0; // ignore the input that started the blackout
static const OSType OWLHotKeySignature = 'OWL!';

#pragma mark - Black Window

@interface OWLBlackWindow : NSWindow
@end

@implementation OWLBlackWindow
- (BOOL)canBecomeKeyWindow { return YES; }
- (BOOL)canBecomeMainWindow { return YES; }
@end

#pragma mark - Controller

@interface OWLBlackoutController ()
@property (nonatomic) NSMutableArray<OWLBlackWindow *> *windows;
@property (nonatomic, nullable) id eventMonitor;
@property (nonatomic, nullable) NSTimer *inputTimer;
@property (nonatomic) CFAbsoluteTime startTime;
@property (nonatomic, nullable) NSRunningApplication *previousApp;
@end

@implementation OWLBlackoutController
{
    EventHotKeyRef _hotKeyRefs[3];
}

+ (OWLBlackoutController *)sharedController
{
    static OWLBlackoutController *shared;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ shared = [OWLBlackoutController new]; });
    return shared;
}

+ (void)registerDefaults
{
    [NSUserDefaults.standardUserDefaults registerDefaults:@{
        KYAUserDefaultsKeyActivateOnLaunch: @YES,
    }];
}

- (instancetype)init
{
    self = [super init];
    if(self)
    {
        _windows = [NSMutableArray new];
    }
    return self;
}

- (BOOL)isBlackedOut
{
    return self.windows.count > 0;
}

- (void)blackOut
{
    if(self.isBlackedOut) { return; }

    if(self.willBlackOut) { self.willBlackOut(); }

    NSRunningApplication *front = NSWorkspace.sharedWorkspace.frontmostApplication;
    self.previousApp = [front isEqual:NSRunningApplication.currentApplication] ? nil : front;

    for(NSScreen *screen in NSScreen.screens)
    {
        OWLBlackWindow *window = [[OWLBlackWindow alloc] initWithContentRect:screen.frame
                                                                   styleMask:NSWindowStyleMaskBorderless
                                                                     backing:NSBackingStoreBuffered
                                                                       defer:NO];
        [window setFrame:screen.frame display:YES];
        window.backgroundColor = NSColor.blackColor;
        window.level = NSScreenSaverWindowLevel;
        window.collectionBehavior = NSWindowCollectionBehaviorCanJoinAllSpaces
                                  | NSWindowCollectionBehaviorFullScreenAuxiliary
                                  | NSWindowCollectionBehaviorStationary;
        window.releasedWhenClosed = NO;
        window.acceptsMouseMovedEvents = YES;
        [window orderFrontRegardless];
        [self.windows addObject:window];
    }
    [self.windows.firstObject makeKeyWindow];

    // Activate so keystrokes are swallowed here instead of reaching the app behind the black screen.
    // The deprecated call still takes focus where the cooperative `activate` is refused.
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
    [NSApp activateIgnoringOtherApps:YES];
#pragma clang diagnostic pop
    [NSCursor hide];

    self.startTime = CFAbsoluteTimeGetCurrent();
    __weak typeof(self) weakSelf = self;
    NSEventMask mask = NSEventMaskMouseMoved | NSEventMaskLeftMouseDown | NSEventMaskRightMouseDown
                     | NSEventMaskOtherMouseDown | NSEventMaskScrollWheel | NSEventMaskKeyDown
                     | NSEventMaskFlagsChanged | NSEventMaskLeftMouseDragged | NSEventMaskRightMouseDragged;
    self.eventMonitor = [NSEvent addLocalMonitorForEventsMatchingMask:mask handler:^NSEvent *(NSEvent *event) {
        [weakSelf restoreIfPastGracePeriod];
        return nil; // swallow: no beeps, nothing leaks to other apps
    }];

    // Fallback that works even when macOS does not let Owl become active:
    // the system-wide idle time needs no permissions.
    self.inputTimer = [NSTimer scheduledTimerWithTimeInterval:0.1 repeats:YES block:^(NSTimer *timer) {
        CFTimeInterval idle = CGEventSourceSecondsSinceLastEventType(kCGEventSourceStateCombinedSessionState, kCGAnyInputEventType);
        if(idle < 0.3) { [weakSelf restoreIfPastGracePeriod]; }
    }];
}

- (void)restoreIfPastGracePeriod
{
    if(CFAbsoluteTimeGetCurrent() - self.startTime > OWLGracePeriod)
    {
        [self restore];
    }
}

- (void)restore
{
    if(!self.isBlackedOut) { return; }

    [self.inputTimer invalidate];
    self.inputTimer = nil;
    if(self.eventMonitor) { [NSEvent removeMonitor:self.eventMonitor]; self.eventMonitor = nil; }

    for(NSWindow *window in self.windows) { [window orderOut:nil]; }
    [self.windows removeAllObjects];
    [NSCursor unhide];

    // Hand focus back to whatever the user was in.
    if(self.previousApp) { [self.previousApp activateWithOptions:0]; }
    else { [NSApp hide:nil]; }
    self.previousApp = nil;

    if(self.didRestore) { self.didRestore(); }
}

#pragma mark Hot Keys

static OSStatus OWLHotKeyHandler(EventHandlerCallRef next, EventRef event, void *userData)
{
    EventHotKeyID hotKeyID;
    GetEventParameter(event, kEventParamDirectObject, typeEventHotKeyID, NULL, sizeof(hotKeyID), NULL, &hotKeyID);
    dispatch_async(dispatch_get_main_queue(), ^{
        OWLBlackoutController *controller = OWLBlackoutController.sharedController;
        if(hotKeyID.id == OWLHotKeyActionBlackOut) { [controller blackOut]; }
        else if(hotKeyID.id == OWLHotKeyActionToggleAwake && controller.toggleAwake) { controller.toggleAwake(); }
    });
    return noErr;
}

- (NSDictionary *)shortcutForAction:(OWLHotKeyAction)action
{
    NSString *key = [NSString stringWithFormat:OWLShortcutDefaultsKeyFormat, action];
    NSDictionary *saved = [NSUserDefaults.standardUserDefaults dictionaryForKey:key];
    if(saved[@"code"] && saved[@"mods"] && saved[@"label"]) { return saved; }

    UInt32 mods = controlKey | optionKey | cmdKey;
    return action == OWLHotKeyActionBlackOut
        ? @{ @"code": @(kVK_ANSI_B), @"mods": @(mods), @"label": @"⌃⌥⌘B" }
        : @{ @"code": @(kVK_ANSI_A), @"mods": @(mods), @"label": @"⌃⌥⌘A" };
}

- (NSString *)labelForAction:(OWLHotKeyAction)action
{
    return [self shortcutForAction:action][@"label"];
}

- (OSStatus)registerAction:(OWLHotKeyAction)action
{
    if(_hotKeyRefs[action]) { UnregisterEventHotKey(_hotKeyRefs[action]); _hotKeyRefs[action] = NULL; }
    NSDictionary *shortcut = [self shortcutForAction:action];
    EventHotKeyID hotKeyID = { .signature = OWLHotKeySignature, .id = action };
    return RegisterEventHotKey([shortcut[@"code"] unsignedIntValue], [shortcut[@"mods"] unsignedIntValue],
                               hotKeyID, GetApplicationEventTarget(), 0, &_hotKeyRefs[action]);
}

- (OSStatus)registerHotKeys
{
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        EventTypeSpec spec = { .eventClass = kEventClassKeyboard, .eventKind = kEventHotKeyPressed };
        InstallApplicationEventHandler(&OWLHotKeyHandler, 1, &spec, NULL, NULL);
    });
    OSStatus blackOut = [self registerAction:OWLHotKeyActionBlackOut];
    OSStatus awake = [self registerAction:OWLHotKeyActionToggleAwake];
    return blackOut != noErr ? blackOut : awake;
}

- (BOOL)setShortcutForAction:(OWLHotKeyAction)action keyCode:(UInt32)keyCode modifiers:(UInt32)modifiers label:(NSString *)label
{
    NSString *key = [NSString stringWithFormat:OWLShortcutDefaultsKeyFormat, action];
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    id old = [defaults objectForKey:key];
    [defaults setObject:@{ @"code": @(keyCode), @"mods": @(modifiers), @"label": label } forKey:key];
    if([self registerAction:action] == noErr) { return YES; }

    if(old) { [defaults setObject:old forKey:key]; } else { [defaults removeObjectForKey:key]; }
    [self registerAction:action];
    return NO;
}

@end

#pragma mark - Shortcuts Settings

@interface OWLShortcutsSettingsViewController ()
@property (nonatomic) NSButton *blackOutButton;
@property (nonatomic) NSButton *awakeButton;
@property (nonatomic, nullable) id recordMonitor;
@end

@implementation OWLShortcutsSettingsViewController

+ (NSTabViewItem *)preferredTabViewItem
{
    NSTabViewItem *item = [NSTabViewItem tabViewItemWithViewController:[self new]];
    item.label = @"Shortcuts";
    item.image = [NSImage imageWithSystemSymbolName:@"keyboard" accessibilityDescription:@"Shortcuts"];
    return item;
}

- (void)loadView
{
    self.title = @"Shortcuts";
    self.blackOutButton = [NSButton buttonWithTitle:@"" target:self action:@selector(record:)];
    self.blackOutButton.tag = OWLHotKeyActionBlackOut;
    self.awakeButton = [NSButton buttonWithTitle:@"" target:self action:@selector(record:)];
    self.awakeButton.tag = OWLHotKeyActionToggleAwake;
    [self refreshTitles];

    NSGridView *grid = [NSGridView gridViewWithViews:@[
        @[[NSTextField labelWithString:@"Black out screens:"], self.blackOutButton],
        @[[NSTextField labelWithString:@"Keep awake on/off:"], self.awakeButton],
    ]];
    grid.rowSpacing = 12;
    grid.columnSpacing = 10;
    [grid columnAtIndex:0].xPlacement = NSGridCellPlacementTrailing;
    [self.blackOutButton.widthAnchor constraintGreaterThanOrEqualToConstant:140].active = YES;
    [self.awakeButton.widthAnchor constraintGreaterThanOrEqualToConstant:140].active = YES;

    NSTextField *hint = [NSTextField wrappingLabelWithString:@"Click a shortcut, then press the new keys. Use at least one of ⌘ ⌥ ⌃. Esc cancels."];
    hint.textColor = NSColor.secondaryLabelColor;
    hint.font = [NSFont systemFontOfSize:NSFont.smallSystemFontSize];

    NSStackView *stack = [NSStackView stackViewWithViews:@[grid, hint]];
    stack.orientation = NSUserInterfaceLayoutOrientationVertical;
    stack.spacing = 16;
    stack.edgeInsets = NSEdgeInsetsMake(24, 24, 24, 24);
    [hint.widthAnchor constraintEqualToConstant:320].active = YES;
    self.view = stack;
}

- (void)viewWillDisappear
{
    [super viewWillDisappear];
    [self stopRecording];
    [self refreshTitles];
}

- (void)refreshTitles
{
    OWLBlackoutController *controller = OWLBlackoutController.sharedController;
    self.blackOutButton.title = [controller labelForAction:OWLHotKeyActionBlackOut];
    self.awakeButton.title = [controller labelForAction:OWLHotKeyActionToggleAwake];
}

- (void)stopRecording
{
    if(self.recordMonitor) { [NSEvent removeMonitor:self.recordMonitor]; self.recordMonitor = nil; }
}

- (void)record:(NSButton *)sender
{
    [self stopRecording];
    [self refreshTitles];
    sender.title = @"Press keys…";

    __weak typeof(self) weakSelf = self;
    OWLHotKeyAction action = (OWLHotKeyAction)sender.tag;
    self.recordMonitor = [NSEvent addLocalMonitorForEventsMatchingMask:NSEventMaskKeyDown handler:^NSEvent *(NSEvent *event) {
        if(event.keyCode == kVK_Escape)
        {
            [weakSelf stopRecording];
            [weakSelf refreshTitles];
            return nil;
        }
        NSEventModifierFlags flags = event.modifierFlags & (NSEventModifierFlagCommand | NSEventModifierFlagOption
                                                            | NSEventModifierFlagControl | NSEventModifierFlagShift);
        if(!(flags & (NSEventModifierFlagCommand | NSEventModifierFlagOption | NSEventModifierFlagControl)))
        {
            NSBeep(); // needs a real modifier
            return nil;
        }
        UInt32 mods = 0;
        NSMutableString *label = [NSMutableString new];
        if(flags & NSEventModifierFlagControl) { mods |= controlKey; [label appendString:@"⌃"]; }
        if(flags & NSEventModifierFlagOption)  { mods |= optionKey;  [label appendString:@"⌥"]; }
        if(flags & NSEventModifierFlagShift)   { mods |= shiftKey;   [label appendString:@"⇧"]; }
        if(flags & NSEventModifierFlagCommand) { mods |= cmdKey;     [label appendString:@"⌘"]; }
        [label appendString:(event.charactersIgnoringModifiers ?: @"?").uppercaseString];

        [weakSelf stopRecording];
        if(![OWLBlackoutController.sharedController setShortcutForAction:action keyCode:event.keyCode modifiers:mods label:label])
        {
            NSBeep();
        }
        [weakSelf refreshTitles];
        return nil;
    }];
}

@end
