#import <Cocoa/Cocoa.h>
#import <AVFoundation/AVFoundation.h>
#import <CoreImage/CoreImage.h>
#include <QtGui/qwindowdefs.h>
#include <functional>
#include <string>
#include <vector>

int macTopSafeAreaInset(WId winId)
{
    NSView* view = reinterpret_cast<NSView*>(winId);
    NSScreen* screen = (view && [view window]) ? [[view window] screen] : [NSScreen mainScreen];
    if (!screen) {
        screen = [NSScreen mainScreen];
    }
    if (@available(macOS 12.0, *)) {
        if (screen) {
            int inset = static_cast<int>(screen.safeAreaInsets.top);
            if (inset > 0) {
                return inset;
            }
        }
    }
    return 0;
}

void macConfigureQuickMenuOverlayWindow(WId winId, bool fullscreenCover)
{
    NSView* view = reinterpret_cast<NSView*>(winId);
    if (!view) {
        return;
    }
    NSWindow* window = [view window];
    if (!window) {
        return;
    }

    [window setOpaque:NO];
    [window setBackgroundColor:[NSColor clearColor]];
    [window setHasShadow:NO];

    NSWindowCollectionBehavior behavior = [window collectionBehavior];
    behavior &= ~(NSWindowCollectionBehaviorMoveToActiveSpace |
                  NSWindowCollectionBehaviorFullScreenPrimary |
                  NSWindowCollectionBehaviorFullScreenNone);
    behavior |= NSWindowCollectionBehaviorCanJoinAllSpaces | NSWindowCollectionBehaviorFullScreenAuxiliary;
    @try {
        [window setCollectionBehavior:behavior];
    } @catch (NSException*) {
        // Fallback safely if AppKit rejects any combination
    }

    // Float above the macOS menu bar & notch while staying inside the current fullscreen Space
    [window setLevel:NSMainMenuWindowLevel + 2];

    if (fullscreenCover) {
        NSScreen* screen = [window screen] ?: [NSScreen mainScreen];
        if (screen) {
            [window setFrame:[screen frame] display:YES];
        }
    }
}

void macRequestCameraPermission(std::function<void(bool)> callback)
{
    AVAuthorizationStatus status = [AVCaptureDevice authorizationStatusForMediaType:AVMediaTypeVideo];
    if (status == AVAuthorizationStatusAuthorized) {
        callback(true);
        return;
    }
    if (status == AVAuthorizationStatusNotDetermined) {
        [AVCaptureDevice requestAccessForMediaType:AVMediaTypeVideo completionHandler:^(BOOL granted) {
            callback(granted == YES);
        }];
        return;
    }
    callback(false);
}

void macRequestMicrophonePermission(std::function<void(bool)> callback)
{
    AVAuthorizationStatus status = [AVCaptureDevice authorizationStatusForMediaType:AVMediaTypeAudio];
    if (status == AVAuthorizationStatusAuthorized) {
        callback(true);
        return;
    }
    if (status == AVAuthorizationStatusNotDetermined) {
        [AVCaptureDevice requestAccessForMediaType:AVMediaTypeAudio completionHandler:^(BOOL granted) {
            callback(granted == YES);
        }];
        return;
    }
    callback(false);
}

// --- Native macOS AVFoundation Camera Capture (lights up Mac LED reliably) ---

@interface OrcraftMacCameraDelegate : NSObject <AVCaptureVideoDataOutputSampleBufferDelegate>
@property (nonatomic, assign) std::function<void(const uint8_t*, size_t)>* frameCallback;
@property (nonatomic, strong) CIContext* ciContext;
@property (nonatomic, assign) NSTimeInterval lastFrameTime;
@end

@implementation OrcraftMacCameraDelegate

- (instancetype)init {
    self = [super init];
    if (self) {
        _ciContext = [[CIContext contextWithOptions:nil] retain];
        _lastFrameTime = 0;
    }
    return self;
}

- (void)dealloc {
    [_ciContext release];
    _ciContext = nil;
    [super dealloc];
}

- (void)captureOutput:(AVCaptureOutput*)output
didOutputSampleBuffer:(CMSampleBufferRef)sampleBuffer
       fromConnection:(AVCaptureConnection*)connection
{
    (void)output;
    (void)connection;
    if (!self.frameCallback || !(*self.frameCallback)) {
        return;
    }

    NSTimeInterval now = [[NSDate date] timeIntervalSinceReferenceDate];
    if (now - self.lastFrameTime < 0.065) {  // ~15 fps cap
        return;
    }
    self.lastFrameTime = now;

    CVPixelBufferRef pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer);
    if (!pixelBuffer) {
        return;
    }

    @autoreleasepool {
        @try {
            CIImage* ciImage = [CIImage imageWithCVPixelBuffer:pixelBuffer];
            CGRect extent = [ciImage extent];
            if (extent.size.width > 960.0) {
                CGFloat scale = 960.0 / extent.size.width;
                ciImage = [ciImage imageByApplyingTransform:CGAffineTransformMakeScale(scale, scale)];
                extent = [ciImage extent];
            }
            CGImageRef cgImage = [self.ciContext createCGImage:ciImage fromRect:extent];
            if (!cgImage) {
                return;
            }
            NSBitmapImageRep* rep = [[[NSBitmapImageRep alloc] initWithCGImage:cgImage] autorelease];
            CGImageRelease(cgImage);
            NSData* jpeg = [rep representationUsingType:NSBitmapImageFileTypeJPEG
                                             properties:@{NSImageCompressionFactor: @(0.70)}];
            if (jpeg && jpeg.length > 0) {
                (*self.frameCallback)(static_cast<const uint8_t*>(jpeg.bytes), static_cast<size_t>(jpeg.length));
            }
        } @catch (NSException*) {
        }
    }
}

@end

static AVCaptureSession* g_macCamSession = nil;
static OrcraftMacCameraDelegate* g_macCamDelegate = nil;
static dispatch_queue_t g_macCamQueue = nil;
static std::function<void(const uint8_t*, size_t)> g_macCamCallback;

void macStopCameraCapture()
{
    if (g_macCamSession) {
        [g_macCamSession stopRunning];
        [g_macCamSession release];
        g_macCamSession = nil;
    }
    if (g_macCamDelegate) {
        g_macCamDelegate.frameCallback = nullptr;
        [g_macCamDelegate release];
        g_macCamDelegate = nil;
    }
    g_macCamCallback = nullptr;
}

bool macStartCameraCapture(const std::string& preferredNameOrId, std::function<void(const uint8_t*, size_t)> onJpegFrame)
{
    macStopCameraCapture();

    AVCaptureDevice* device = nil;
    NSArray<AVCaptureDevice*>* devices = [AVCaptureDevice devicesWithMediaType:AVMediaTypeVideo];
    if (!preferredNameOrId.empty()) {
        NSString* wanted = [NSString stringWithUTF8String:preferredNameOrId.c_str()];
        for (AVCaptureDevice* d in devices) {
            if ([d.uniqueID isEqualToString:wanted] || [d.localizedName isEqualToString:wanted]) {
                device = d;
                break;
            }
        }
    }
    if (!device) {
        device = [AVCaptureDevice defaultDeviceWithMediaType:AVMediaTypeVideo];
    }
    if (!device) {
        return false;
    }

    NSError* error = nil;
    AVCaptureDeviceInput* input = [AVCaptureDeviceInput deviceInputWithDevice:device error:&error];
    if (!input || error) {
        return false;
    }

    AVCaptureSession* session = [[AVCaptureSession alloc] init];
    if ([session canSetSessionPreset:AVCaptureSessionPreset1280x720]) {
        session.sessionPreset = AVCaptureSessionPreset1280x720;
    } else if ([session canSetSessionPreset:AVCaptureSessionPreset640x480]) {
        session.sessionPreset = AVCaptureSessionPreset640x480;
    }

    if (![session canAddInput:input]) {
        return false;
    }
    [session addInput:input];

    AVCaptureVideoDataOutput* output = [[[AVCaptureVideoDataOutput alloc] init] autorelease];
    output.alwaysDiscardsLateVideoFrames = YES;
    output.videoSettings = @{(id)kCVPixelBufferPixelFormatTypeKey: @(kCVPixelFormatType_32BGRA)};

    if (![session canAddOutput:output]) {
        return false;
    }
    [session addOutput:output];

    g_macCamCallback = std::move(onJpegFrame);
    g_macCamDelegate = [[OrcraftMacCameraDelegate alloc] init];
    g_macCamDelegate.frameCallback = &g_macCamCallback;
    if (!g_macCamQueue) {
        g_macCamQueue = dispatch_queue_create("net.orcraft.camera.capture", DISPATCH_QUEUE_SERIAL);
    }
    [output setSampleBufferDelegate:g_macCamDelegate queue:g_macCamQueue];

    g_macCamSession = session;
    [g_macCamSession startRunning];
    return [g_macCamSession isRunning];
}

std::string macPickImageFile()
{
    @autoreleasepool {
        NSOpenPanel* panel = [NSOpenPanel openPanel];
        panel.canChooseFiles = YES;
        panel.canChooseDirectories = NO;
        panel.allowsMultipleSelection = NO;
        panel.title = @"Choisir un fond d'écran";
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
        panel.allowedFileTypes = @[@"png", @"jpg", @"jpeg", @"webp", @"heic", @"bmp"];
#pragma clang diagnostic pop
        if ([panel runModal] == NSModalResponseOK && panel.URL != nil) {
            NSString* p = panel.URL.path;
            if (p) {
                return std::string([p UTF8String]);
            }
        }
    }
    return {};
}
