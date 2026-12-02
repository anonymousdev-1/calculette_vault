@import UniformTypeIdentifiers;
#import "LCSharedUtils.h"
#import "UIKitPrivate.h"
#import "../LiveContainer/utils.h"
#import "../LiveContainer/FoundationPrivate.h"

BOOL fixFilePicker;
__attribute__((constructor))
static void NSFMGuestHooksInit() {
    if(!NSUserDefaults.cv_lcGuestAppId) return;
    fixFilePicker = [NSUserDefaults.cv_guestAppInfo[@"doSymlinkInbox"] boolValue];
    
    swizzle(UIDocumentPickerViewController.class, @selector(initForOpeningContentTypes:asCopy:), @selector(cvhook_initForOpeningContentTypes:asCopy:));
    swizzle(UIDocumentPickerViewController.class, @selector(initWithDocumentTypes:inMode:), @selector(cvhook_initWithDocumentTypes:inMode:));
    swizzle(UIDocumentBrowserViewController.class, @selector(initForOpeningContentTypes:), @selector(cvhook_initForOpeningContentTypes));
    swizzleClassMethod(UTType.class, @selector(typeWithIdentifier:), @selector(cvhook_typeWithIdentifier:));
    if (fixFilePicker) {
        swizzle(NSURL.class, @selector(startAccessingSecurityScopedResource), @selector(cvhook_startAccessingSecurityScopedResource));
        swizzle(UIDocumentPickerViewController.class, @selector(setAllowsMultipleSelection:), @selector(cvhook_setAllowsMultipleSelection:));
    }
    if ([NSUserDefaults.cv_guestAppInfo[@"fixFilePickerNew"] boolValue] || NSUserDefaults.cv_isSideStore) {
        swizzle(DOCConfiguration.class, @selector(setHostIdentifier:), @selector(cvhook_setHostIdentifier:));
    }

}

@implementation UIDocumentPickerViewController(LiveContainerHook)

- (instancetype)cvhook_initForOpeningContentTypes:(NSArray<UTType *> *)contentTypes asCopy:(BOOL)asCopy {
    
    // prevent crash when selecting only folder
    BOOL shouldMultiselect = NO;
    if (fixFilePicker && [contentTypes count] == 1 && contentTypes[0] == UTTypeFolder) {
        shouldMultiselect = YES;
    }
    
    // if app is going to choose any unrecognized file type, then we replace it with @[UTTypeItem, UTTypeFolder];
    NSArray<UTType *> * contentTypesNew = @[UTTypeItem, UTTypeFolder];
    

    
    if(fixFilePicker) {
        UIDocumentPickerViewController* ans = [self cvhook_initForOpeningContentTypes:contentTypesNew asCopy:YES];
        if(shouldMultiselect) {
            [ans cvhook_setAllowsMultipleSelection:YES];
        }
        return ans;
    } else {
        return [self cvhook_initForOpeningContentTypes:contentTypesNew asCopy:asCopy];
    }
}

- (instancetype)cvhook_initWithDocumentTypes:(NSArray<UTType *> *)contentTypes inMode:(NSUInteger)mode {
    return [self initForOpeningContentTypes:contentTypes asCopy:(mode == 1 ? NO : YES)];
}

- (void)cvhook_setAllowsMultipleSelection:(BOOL)allowsMultipleSelection {
    if([self allowsMultipleSelection]) {
        return;
    }
    [self cvhook_setAllowsMultipleSelection:YES];
}

@end


@implementation UIDocumentBrowserViewController(LiveContainerHook)

- (instancetype)cvhook_initForOpeningContentTypes:(NSArray<UTType *> *)contentTypes {
    NSArray<UTType *> * contentTypesNew = @[UTTypeItem, UTTypeFolder];
    return [self cvhook_initForOpeningContentTypes:contentTypesNew];
}

@end


@implementation NSURL(LiveContainerHook)

- (BOOL)cvhook_startAccessingSecurityScopedResource {
    [self cvhook_startAccessingSecurityScopedResource];
    return YES;
}

@end

@implementation UTType(LiveContainerHook)

+(instancetype)cvhook_typeWithIdentifier:(NSString*)identifier {
    UTType* ans = [UTType cvhook_typeWithIdentifier:identifier];
    // imported / exported TypeWithIdentifier calls ___UTGetDeclarationStatusFromInfoPlist which directly creates types without tags from Info.plist
    if(ans) {
        return ans;
    } else if((ans = [UTType exportedTypeWithIdentifier:identifier])) {
        return ans;
    } else {
        return [UTType importedTypeWithIdentifier:identifier];
    }
}

@end


@implementation DOCConfiguration(LiveContainerHook)

- (void)cvhook_setHostIdentifier:(NSString *)ignored {
    CFErrorRef error = NULL;
    void* taskSelf = SecTaskCreateFromSelf(NULL);
    CFTypeRef value = SecTaskCopyValueForEntitlement(taskSelf, CFSTR("application-identifier"), &error);
    CFRelease(taskSelf);
    if (value) {
        NSString *entStr = (__bridge NSString *)value;
        CFRelease(value);
        NSRange dotRange = [entStr rangeOfString:@"."];
        if (dotRange.location != NSNotFound) {
               NSString *result = [entStr substringFromIndex:dotRange.location + 1];
            [self cvhook_setHostIdentifier:result];
        } else {
            [self cvhook_setHostIdentifier:entStr];
        }
    } else if (error) {
        NSLog(@"Error fetching entitlement: %@", error);
        CFRelease(error);
        [self cvhook_setHostIdentifier:ignored];
    }
}

@end
