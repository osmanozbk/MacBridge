#import "MBVirtualDisplay.h"
#import <CoreGraphics/CoreGraphics.h>
#import <objc/runtime.h>

// Private system selectors are isolated here. No private class is linked directly.
// These declarations match the local runtime ABI; compatibility is checked below.
@interface MBDisplayDescriptorABI : NSObject
@property(nonatomic, strong) id queue;
@property(nonatomic, copy) NSString *name;
@property(nonatomic) CGSize sizeInMillimeters;
@property(nonatomic) unsigned int maxPixelsWide;
@property(nonatomic) unsigned int maxPixelsHigh;
@property(nonatomic) unsigned int vendorID;
@property(nonatomic) unsigned int productID;
@property(nonatomic) unsigned int serialNum;
@property(nonatomic) unsigned int serialNumber;
@property(nonatomic) CGPoint redPrimary;
@property(nonatomic) CGPoint greenPrimary;
@property(nonatomic) CGPoint bluePrimary;
@property(nonatomic) CGPoint whitePoint;
@end

@interface MBDisplayModeABI : NSObject
- (instancetype)initWithWidth:(unsigned int)width
                       height:(unsigned int)height
                  refreshRate:(double)refreshRate;
@end

@interface MBDisplaySettingsABI : NSObject
@property(nonatomic, strong) NSArray *modes;
@property(nonatomic) unsigned int hiDPI;
@end

@interface MBDisplayABI : NSObject
@property(nonatomic, readonly) unsigned int displayID;
- (instancetype)initWithDescriptor:(id)descriptor;
- (BOOL)applySettings:(id)settings;
@end

static BOOL MBTypeMatches(const char *actual, const char *expected) {
    return actual && (expected[0] == '@' ? actual[0] == '@' : strcmp(actual, expected) == 0);
}

static BOOL MBSignature(Class cls, NSString *selector, const char *result, NSArray<NSString *> *arguments) {
    NSMethodSignature *signature = [cls instanceMethodSignatureForSelector:NSSelectorFromString(selector)];
    if (!signature || signature.numberOfArguments != arguments.count + 2 ||
        !MBTypeMatches(signature.methodReturnType, result)) return NO;
    for (NSUInteger index = 0; index < arguments.count; index++) {
        if (!MBTypeMatches([signature getArgumentTypeAtIndex:index + 2], arguments[index].UTF8String)) return NO;
    }
    return YES;
}

@implementation MBVirtualDisplay {
    MBDisplayABI *_display;
    NSString *_lastError;
    CGRect _mainBounds;
}

- (uint32_t)displayID { return _display ? _display.displayID : 0; }
- (NSString *)lastError { return _lastError; }

- (BOOL)createDisplay {
    NSAssert(NSThread.isMainThread, @"Display lifecycle must run on the main thread.");
    if (_display) return YES;
    _lastError = nil;
    Class displayClass = NSClassFromString(@"CGVirtualDisplay");
    Class descriptorClass = NSClassFromString(@"CGVirtualDisplayDescriptor");
    Class modeClass = NSClassFromString(@"CGVirtualDisplayMode");
    Class settingsClass = NSClassFromString(@"CGVirtualDisplaySettings");
    if (!displayClass || !descriptorClass || !modeClass || !settingsClass) {
        _lastError = @"The virtual display API is unavailable on this macOS version.";
        return NO;
    }

    BOOL compatible = MBSignature(displayClass, @"initWithDescriptor:", @encode(id), @[@"@"])
        && MBSignature(displayClass, @"applySettings:", @encode(BOOL), @[@"@"])
        && MBSignature(displayClass, @"displayID", @encode(unsigned int), @[])
        && MBSignature(modeClass, @"initWithWidth:height:refreshRate:", @encode(id), @[@"I", @"I", @"d"])
        && MBSignature(settingsClass, @"init", @encode(id), @[])
        && MBSignature(settingsClass, @"setModes:", @encode(void), @[@"@"])
        && MBSignature(settingsClass, @"setHiDPI:", @encode(void), @[@"I"])
        && MBSignature(descriptorClass, @"init", @encode(id), @[]);
    for (NSString *selector in @[@"setMaxPixelsWide:", @"setMaxPixelsHigh:", @"setVendorID:",
                                 @"setProductID:", @"setSerialNum:", @"setSerialNumber:"]) {
        compatible &= MBSignature(descriptorClass, selector, @encode(void), @[@"I"]);
    }
    for (NSString *selector in @[@"setQueue:", @"setName:"]) {
        compatible &= MBSignature(descriptorClass, selector, @encode(void), @[@"@"]);
    }
    for (NSString *selector in @[@"setRedPrimary:", @"setGreenPrimary:", @"setBluePrimary:", @"setWhitePoint:"]) {
        compatible &= MBSignature(descriptorClass, selector, @encode(void), @[@(@encode(CGPoint))]);
    }
    compatible &= MBSignature(descriptorClass, @"setSizeInMillimeters:", @encode(void), @[@(@encode(CGSize))]);
    if (!compatible) {
        _lastError = @"The virtual display API signature is incompatible with this version.";
        return NO;
    }

    _mainBounds = CGDisplayBounds(CGMainDisplayID());
    @try { @autoreleasepool {
        MBDisplayDescriptorABI *descriptor = [[descriptorClass alloc] init];
        descriptor.name = @"MacBridge";
        descriptor.queue = dispatch_get_main_queue();
        descriptor.maxPixelsWide = 1920;
        descriptor.maxPixelsHigh = 1080;
        descriptor.sizeInMillimeters = CGSizeMake(508, 285.75); // 96 ppi, 1x
        descriptor.vendorID = 0x4D42; // Local experimental identity, not a registered vendor.
        descriptor.productID = 1;
        // Each experimental session gets a distinct display identity.
        const uint32_t serial = arc4random_uniform(UINT32_MAX - 1) + 1;
        descriptor.serialNum = serial;
        descriptor.serialNumber = serial;
        descriptor.redPrimary = CGPointMake(0.64, 0.33);
        descriptor.greenPrimary = CGPointMake(0.30, 0.60);
        descriptor.bluePrimary = CGPointMake(0.15, 0.06);
        descriptor.whitePoint = CGPointMake(0.3127, 0.3290);

        MBDisplayModeABI *mode = [[modeClass alloc] initWithWidth:1920 height:1080 refreshRate:60];
        MBDisplaySettingsABI *settings = [[settingsClass alloc] init];
        if (!descriptor || !mode || !settings) {
            _lastError = @"Could not create the virtual display configuration.";
            return NO;
        }
        settings.hiDPI = 0;
        settings.modes = @[mode];
        MBDisplayABI *candidate = [[displayClass alloc] initWithDescriptor:descriptor];
        if (!candidate || ![candidate applySettings:settings] || candidate.displayID == 0) {
            _lastError = @"macOS could not create the virtual display. Check your graphical session and OS compatibility.";
            return NO;
        }
        _display = candidate;
        return YES;
    } } @catch (NSException *exception) {
        _display = nil;
        _lastError = @"macOS rejected the virtual display configuration.";
        return NO;
    }
}

- (BOOL)extendDisplay {
    return [self extendDisplayAtOrigin:CGPointMake(CGRectGetMaxX(_mainBounds), CGRectGetMinY(_mainBounds))];
}

- (BOOL)extendDisplayAtOrigin:(CGPoint)origin {
    NSAssert(NSThread.isMainThread, @"Display lifecycle must run on the main thread.");
    if (!_display) return NO;
    CGDisplayConfigRef configuration = NULL;
    CGError result = CGBeginDisplayConfiguration(&configuration);
    if (result == kCGErrorSuccess) {
        if (CGDisplayIsInMirrorSet(_display.displayID) == 1) {
            result = CGConfigureDisplayMirrorOfDisplay(configuration, _display.displayID, kCGNullDirectDisplay);
        }
        if (result == kCGErrorSuccess) {
            result = CGConfigureDisplayOrigin(configuration, _display.displayID,
                                              (int32_t)origin.x, (int32_t)origin.y);
        }
        if (result == kCGErrorSuccess) {
            result = CGCompleteDisplayConfiguration(configuration, kCGConfigureForAppOnly);
        } else {
            CGCancelDisplayConfiguration(configuration);
        }
    }
    if (result != kCGErrorSuccess) {
        _lastError = [NSString stringWithFormat:@"Could not apply the display layout (CoreGraphics %d).", result];
        return NO;
    }
    _lastError = nil;
    return YES;
}

- (void)removeDisplay {
    NSAssert(NSThread.isMainThread, @"Display lifecycle must run on the main thread.");
    if (!_display) return;
    _display = nil;
    [self synchronizeDisplayList];
}

- (BOOL)synchronizeDisplayList {
    NSAssert(NSThread.isMainThread, @"Display lifecycle must run on the main thread.");
    // A bounded transition-only public transaction refreshes CoreGraphics' cache.
    CGDisplayConfigRef configuration = NULL;
    if (CGBeginDisplayConfiguration(&configuration) != kCGErrorSuccess) return NO;
    return CGCompleteDisplayConfiguration(configuration, kCGConfigureForAppOnly) == kCGErrorSuccess;
}
@end
