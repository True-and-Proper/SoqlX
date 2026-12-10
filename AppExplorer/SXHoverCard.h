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
//

#import <Cocoa/Cocoa.h>

NS_ASSUME_NONNULL_BEGIN

// The hover card: the app's own tooltip for objects, fields and builder rows. A raised surface
// with a teal outline, so it stands out from the dark panels the system tooltip blends into.
// One card is shared by the whole app.
@interface SXHoverCard : NSObject

// Shows text near the pointer after a short delay (at once when a card is already up). key names
// the thing hovered; calling again with an equal key and the same view does nothing, so callers
// can call this on every mouse move. nil or empty text hides the card.
+(void)showText:(nullable NSString *)text forView:(NSView *)view key:(nullable id)key;

// Hides the card and cancels a pending one.
+(void)hide;

// The styled text the card shows: the first line strong, "Name:" prefixes muted. For tests.
+(NSAttributedString *)styledText:(NSString *)text;

@end

NS_ASSUME_NONNULL_END
