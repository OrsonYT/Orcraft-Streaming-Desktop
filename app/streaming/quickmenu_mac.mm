#import <Cocoa/Cocoa.h>
#import <AVFoundation/AVFoundation.h>
#include <QtGui/qwindowdefs.h>
#include <functional>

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
