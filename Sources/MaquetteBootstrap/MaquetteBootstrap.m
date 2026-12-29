#import "MaquetteBootstrap.h"

#import <Foundation/Foundation.h>
#import <TargetConditionals.h>
#import <stdlib.h>

#if TARGET_OS_OSX
#import <AppKit/AppKit.h>
#else
#import <UIKit/UIKit.h>
#endif

/// The class in Maquette that exports the maquettes. This library can't import
/// Maquette, which depends on it, so the class is looked up by name.
@protocol MaquetteLaunchExporting <NSObject>
+ (void)exportAndExit;
@end

void MaquetteBootstrapLink(void) {}

/// Starts the export when the app was launched for it.
///
/// Swift has no code that runs by itself when an app starts. `+load` does, which is
/// why this small library is written in Objective-C. Without the environment
/// variable it does nothing at all.
@interface MaquetteBootstrap : NSObject
@end

@implementation MaquetteBootstrap

+ (void)load {
    const char *value = getenv("MAQUETTE_EXPORT_ON_LAUNCH");
    if (value == NULL || value[0] == '\0' || value[0] == '0') {
        return;
    }

#if TARGET_OS_OSX
    NSNotificationName name = NSApplicationDidFinishLaunchingNotification;
#else
    NSNotificationName name = UIApplicationDidFinishLaunchingNotification;
#endif
    [NSNotificationCenter.defaultCenter addObserverForName:name
                                                    object:nil
                                                     queue:NSOperationQueue.mainQueue
                                                usingBlock:^(NSNotification *notification) {
        Class exporter = NSClassFromString(@"MaquetteLaunchExporter");
        if ([exporter respondsToSelector:@selector(exportAndExit)]) {
            [exporter exportAndExit];
        } else {
            fputs("Maquette export failed: MaquetteLaunchExporter was not found.\n", stderr);
            exit(EXIT_FAILURE);
        }
    }];
}

@end
