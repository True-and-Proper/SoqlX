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

// Tidies anonymous Apex: one statement per line, each line indented by how many blocks it is
// inside, blank lines kept to one at a time. It follows braces, parentheses, strings and comments;
// it is not an Apex parser, and it never changes the text inside a line beyond its spacing at the
// ends. Code with unbalanced braces or an open string or comment comes back unchanged.
@interface ApexFormatter : NSObject
+(NSString *)format:(NSString *)apex indent:(NSString *)indent;
// The same, but nil when the code can't be tidied (something is left open).
+(nullable NSString *)formatted:(NSString *)apex indent:(NSString *)indent;
@end

NS_ASSUME_NONNULL_END
