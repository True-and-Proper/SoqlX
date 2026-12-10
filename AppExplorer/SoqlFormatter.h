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

// How Beautify lays code out. +fromDefaults reads the Settings, Query, Beautify choices.
@interface SoqlFormatOptions : NSObject
@property (copy) NSString *indent;              // one level: @"    ", @"  " or @"\t"
@property (assign) BOOL fieldPerLine;           // each SELECT, GROUP BY and ORDER BY item on its own line
@property (assign) BOOL conditionPerLine;       // a new line at each AND and OR of WHERE and HAVING
@property (assign) BOOL uppercaseKeywords;      // clause keywords, AND and OR in capitals; NO keeps them as typed
+(instancetype)defaultOptions;                  // 4 spaces, everything on
+(instancetype)fromDefaults;
+(NSString *)indentFromDefaults;
@end

// Lays a SOQL query out over several lines, one clause per line. It works from its own small
// lexer (strings, parentheses, commas, words), not the full parser, so a query that would not
// run yet can still be tidied. Text that is not a SELECT, or has unbalanced quotes or
// parentheses, comes back unchanged.
@interface SoqlFormatter : NSObject
+(NSString *)format:(NSString *)soql options:(SoqlFormatOptions *)options;
@end

NS_ASSUME_NONNULL_END
