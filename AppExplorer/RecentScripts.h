// Copyright (c) 2026 SoqlX contributors
//
// Permission is hereby granted, free of charge, to any person obtaining a
// copy of this software and associated documentation files (the "Software"),
// to deal in the Software without restriction, including without limitation
// the rights to use, copy, modify, merge, publish, distribute, sublicense,
// and/or sell copies of the Software, and to permit persons to whom the
// Software is furnished to do so, subject to the following conditions:
//
// The above copyright notice and this permission notice shall be included
// in all copies or substantial portions of the Software.
//
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS
// OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
// AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
// OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
// THE SOFTWARE.
#import "SavedQueries.h"

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

// Posted (object nil) after the recent Apex scripts change.
extern NSString *const RecentScriptsDidChangeNotification;

// The anonymous Apex scripts run lately, newest first, kept per Salesforce user under the
// defaults key "<userId>-recentApexScripts" (just "recentApexScripts" before the user is known).
// The list is as long as Settings, Query, "Recent queries to keep" allows.
@interface RecentScripts : NSObject
// For tests. nil restores standardUserDefaults.
+(void)useDefaults:(nullable NSUserDefaults *)defaults;
+(NSArray<NSString *> *)allForUser:(nullable NSString *)userId;
// Trims the script and puts it first; a script already in the list moves up. Empty text is ignored.
+(void)add:(NSString *)apex forUser:(nullable NSString *)userId;
@end

NS_ASSUME_NONNULL_END
