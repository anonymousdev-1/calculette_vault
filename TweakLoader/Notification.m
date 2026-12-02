//
//  Notification.m
//  LiveContainer
//
//  Created by s s on 2025/7/21.
//

#import "UserNotifications/UserNotifications.h"
#import "../LiveContainer/utils.h"
@interface UNUserNotificationCenter(private)
@property (nonatomic, copy) NSString *bundleIdentifier;
@end

__attribute__((constructor))
static void UNHooksInit(void) {
    if(!NSUserDefaults.cv_lcGuestAppId) return;
    if([NSUserDefaults.cv_guestAppInfo[@"fixLocalNotification"] boolValue] || NSUserDefaults.cv_isSideStore) {
        [UNUserNotificationCenter.currentNotificationCenter setBundleIdentifier:[NSUserDefaults.cv_lcMainBundle bundleIdentifier]];
    }
}
