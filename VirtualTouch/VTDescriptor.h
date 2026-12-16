#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// The part of a HID report descriptor that describes a touchscreen.
@interface VTTouchDescriptor : NSObject

/// The top-level Touch Screen application collection, cut out of the panel's descriptor unchanged.
@property (readonly) NSData *data;

/// Length in bytes of each input report of that collection as the panel sends it, by report ID.
/// Includes the leading report ID byte when the panel uses report IDs.
@property (readonly) NSDictionary<NSNumber *, NSNumber *> *inputReportLengths;

/// Number of finger slots whose layout was understood; 0 when reports cannot be tidied.
@property (readonly) NSUInteger fingerSlotCount;

/// Rewrites the unused finger slots of an input report in place, so that they cannot be mistaken
/// for a real contact. Panels leave slots beyond Contact Count zeroed, which reads as "contact 0,
/// not touching"; macOS acts on that and lifts the real contact 0 for a moment, which leaves
/// multi-finger system gestures stuck. Each unused slot gets a contact identifier that no
/// touching finger uses. Does nothing when the layout was not understood.
- (void)tidyUnusedSlotsInReport:(uint8_t *)report length:(NSUInteger)length reportID:(uint32_t)reportID;

/// A variant of `data` in which every finger also reports In Range and Confidence, in the two
/// bits after its Tip Switch; the reports keep their length. For use with `shapeHandInReport:`.
/// Nil when the descriptor does not have the shape this relies on (one tip switch bit per finger
/// followed by at least three padding bits).
@property (readonly, nullable) NSData *handShapedData;

/// For a device created with `handShapedData`: rewrites a report in place so that macOS builds the
/// touch event the way Apple's own touchscreens send it, a hand that contains fingers. The system
/// driver marks a contact as a finger only when its Confidence is 1 (otherwise as a hand), and the
/// event as a whole as a hand only when it holds more than one finger. The Dock, which also draws
/// Mission Control, ignores every touch event that is not a hand of fingers. So each reported
/// finger gets In Range and Confidence, and while fingers are down one extra contact is added
/// that is in range, a finger, and never touches; the window server never turns it into a touch.
/// A finger that lifts stays in range in the report; `followUp` (as long as the report) then
/// receives the copy to send right after it, in which that finger, and after the last finger the
/// extra contact too, has left the range.
/// Returns YES when the follow-up must be sent; without it they would stay in range forever.
- (BOOL)shapeHandInReport:(uint8_t *)report followUp:(uint8_t *)followUp
                   length:(NSUInteger)length reportID:(uint32_t)reportID;

/// Whether the descriptor also says where each finger's position sits in a report.
@property (readonly) BOOL understandsPositions;

/// Reads where the touching fingers are from a report as the panel sent it, each coordinate
/// from 0 to 1 across the panel, with y growing downwards. Only looks; the report is not changed.
/// Returns the number of points written (at most `capacity`); 0 also for a frame whose contact
/// count is 0. NSNotFound when the report says nothing about fingers: positions not understood,
/// another report, or a frame that is not understood.
- (NSUInteger)touchingPoints:(CGPoint *)points capacity:(NSUInteger)capacity
                    inReport:(const uint8_t *)report length:(NSUInteger)length reportID:(uint32_t)reportID;

/// One line describing the understood layout, for the self-test.
@property (readonly) NSString *layoutDescription;

/// Returns nil when the descriptor has no touchscreen collection, or has one that cannot be cut
/// out without changing its meaning.
+ (nullable instancetype)touchDescriptorFromReportDescriptor:(NSData *)descriptor
                                                      reason:(NSString * _Nullable * _Nullable)reason;

@end

NS_ASSUME_NONNULL_END
