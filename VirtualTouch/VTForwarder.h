#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// A touchscreen digitizer that is connected to this Mac.
@interface VTPanel : NSObject
@property (readonly) NSString *name;
@property (readonly) NSInteger vendorID;
@property (readonly) NSInteger productID;
@property (readonly) NSInteger locationID;
/// Stable across launches while the panel stays on the same port.
@property (readonly) NSString *identifier;
@end

/// What the system says about a consent the app needs.
typedef NS_ENUM(NSInteger, VTConsent) {
    VTConsentAllowed,
    VTConsentDenied,
    VTConsentNotAsked,
};

/// Passes the raw touch reports of a real panel on to a virtual touchscreen that carries the
/// `displayUUID` property, which is what lets macOS bind it to a display and treat it as native touch.
@interface VTForwarder : NSObject

@property (readonly, getter=isRunning) BOOL running;
@property (readonly) NSInteger forwardedCount;
@property (readonly) NSInteger droppedCount;
@property (readonly, nullable) VTPanel *panel;
@property (readonly, nullable) NSString *displayUUID;

/// Where fingers are touching the panel right now: NSPoint values from 0 to 1 across it, with y
/// growing downwards. Empty while nothing touches, and for a panel whose reports do not say.
@property (readonly) NSArray<NSValue *> *touchPoints;
/// Called on the main thread when `touchPoints` has changed, at most eight times a second;
/// the last change is always told.
@property (copy, nullable) void (^touchPointsChangedHandler)(void);

/// Called on the main thread when forwarding stops on its own, e.g. the panel was unplugged.
@property (copy, nullable) void (^stoppedHandler)(NSString *reason);

+ (NSArray<VTPanel *> *)connectedPanels;

/// Creating a virtual HID device needs the user's "post event" consent. It is given in the
/// Privacy & Security list that was called Accessibility up to macOS 26 (see `PrivacyList`).
/// A process that started without it does not see it arrive: the app has to be reopened.
+ (BOOL)hasPostEventAccess;
/// Makes the app show up in the system's list and asks for the consent.
+ (void)requestPostEventAccess;

/// Opening the real panel for the app alone needs the user's Input Monitoring consent, which
/// is a second one: the first does not bring it along. This only looks; it asks for nothing.
+ (VTConsent)inputMonitoringConsent;
/// The reason `startWithPanel:displayUUID:reason:` gives when the system refused that.
@property (class, readonly) NSString *inputMonitoringDeniedReason;

/// Fails fast: returns NO and a reason instead of waiting for a permission or a device.
- (BOOL)startWithPanel:(VTPanel *)panel
           displayUUID:(NSString *)displayUUID
                reason:(NSString * _Nullable * _Nullable)reason;

/// Releases the panel and removes the virtual touchscreen.
- (void)stop;

@end

NS_ASSUME_NONNULL_END
