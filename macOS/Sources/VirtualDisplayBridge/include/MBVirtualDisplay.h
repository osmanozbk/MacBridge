#import <Foundation/Foundation.h>
#import <CoreGraphics/CoreGraphics.h>

NS_ASSUME_NONNULL_BEGIN

/// Owns one experimental 1080p display. Call only from the main thread.
@interface MBVirtualDisplay : NSObject
@property(nonatomic, readonly) uint32_t displayID;
@property(nonatomic, copy, readonly, nullable) NSString *lastError;
- (BOOL)createDisplay NS_SWIFT_NAME(createDisplay());
- (BOOL)extendDisplay NS_SWIFT_NAME(extendDisplay());
- (BOOL)extendDisplayAtOrigin:(CGPoint)origin NS_SWIFT_NAME(extendDisplay(at:));
- (BOOL)synchronizeDisplayList NS_SWIFT_NAME(synchronizeDisplayList());
- (void)removeDisplay NS_SWIFT_NAME(removeDisplay());
@end

NS_ASSUME_NONNULL_END
