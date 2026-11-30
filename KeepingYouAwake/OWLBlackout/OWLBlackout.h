//
//  OWLBlackout.h
//  Owl
//
//  Blacks out every display without sleeping the Mac, plus the global shortcuts
//  for blackout and keep-awake and their settings tab.
//

#import <Cocoa/Cocoa.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(UInt32, OWLHotKeyAction) {
    OWLHotKeyActionBlackOut = 1,
    OWLHotKeyActionToggleAwake = 2,
};

@interface OWLBlackoutController : NSObject

@property (class, nonatomic, readonly) OWLBlackoutController *sharedController;

/// Called right before the screens go black / right after they come back.
@property (nonatomic, copy, nullable) void (^willBlackOut)(void);
@property (nonatomic, copy, nullable) void (^didRestore)(void);
/// Called by the keep-awake shortcut.
@property (nonatomic, copy, nullable) void (^toggleAwake)(void);

@property (nonatomic, readonly, getter=isBlackedOut) BOOL blackedOut;

/// Covers every screen with black. Any mouse or keyboard input restores them.
- (void)blackOut;
- (void)restore;

/// Registers both global shortcuts from user defaults. Returns noErr, or the first failure.
- (OSStatus)registerHotKeys;
/// Human-readable shortcut, e.g. "⌃⌥⌘B".
- (NSString *)labelForAction:(OWLHotKeyAction)action;
/// Returns NO and keeps the old shortcut when macOS refuses the new one.
- (BOOL)setShortcutForAction:(OWLHotKeyAction)action keyCode:(UInt32)keyCode modifiers:(UInt32)modifiers label:(NSString *)label;

/// Registers Owl's own defaults (e.g. keep awake on launch). Call before KYA reads defaults.
+ (void)registerDefaults;

@end

@interface OWLShortcutsSettingsViewController : NSViewController
+ (NSTabViewItem *)preferredTabViewItem;
@end

NS_ASSUME_NONNULL_END
