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

#import "RecentScripts.h"
#import "Prefs.h"

NSString *const RecentScriptsDidChangeNotification = @"RecentScriptsDidChangeNotification";

static NSUserDefaults *sRecentScriptsDefaults = nil;

static NSUserDefaults *RSDefaults(void) {
    return sRecentScriptsDefaults ?: [NSUserDefaults standardUserDefaults];
}

static NSString *RSKey(NSString *userId) {
    return userId.length > 0 ? [userId stringByAppendingString:@"-recentApexScripts"] : @"recentApexScripts";
}

@implementation RecentScripts

+(void)useDefaults:(NSUserDefaults *)defaults {
    sRecentScriptsDefaults = defaults;
}

+(NSArray<NSString *> *)allForUser:(NSString *)userId {
    id raw = [RSDefaults() objectForKey:RSKey(userId)];
    NSMutableArray<NSString *> *out = [NSMutableArray array];
    if (![raw isKindOfClass:[NSArray class]]) return out;
    for (id item in (NSArray *)raw) {
        if ([item isKindOfClass:[NSString class]] && [item length] > 0) [out addObject:item];
    }
    return out;
}

+(void)add:(NSString *)apex forUser:(NSString *)userId {
    NSString *text = [apex ?: @"" stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (text.length == 0) return;
    NSMutableArray<NSString *> *all = [[self allForUser:userId] mutableCopy];
    [all removeObject:text];
    [all insertObject:text atIndex:0];
    NSInteger max = [RSDefaults() integerForKey:PREF_MAX_RECENT_QUERIES];
    if (max <= 0) max = 10;
    while ((NSInteger)all.count > max) [all removeLastObject];
    [RSDefaults() setObject:all forKey:RSKey(userId)];
    [[NSNotificationCenter defaultCenter] postNotificationName:RecentScriptsDidChangeNotification object:nil];
}

@end
