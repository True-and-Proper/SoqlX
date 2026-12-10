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

#import "SXHoverCard.h"
#import "DesignTokens.h"

static const CGFloat kCardPadding = 10.0;
static const CGFloat kCardBorder = 1.5;
static const CGFloat kCardMaxTextWidth = 360.0;
static const NSTimeInterval kCardDelay = 0.45;
static const NSUInteger kCardMaxChars = 1200;

// Draws the rounded surface and its teal outline; the text field sits inside.
@interface SXHoverCardView : NSView
@property (strong) NSTextField *label;
@end

@implementation SXHoverCardView

-(instancetype)initWithFrame:(NSRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        _label = [NSTextField wrappingLabelWithString:@""];
        _label.selectable = NO;
        _label.drawsBackground = NO;
        _label.bordered = NO;
        _label.maximumNumberOfLines = 0;
        [self addSubview:_label];
    }
    return self;
}

-(void)drawRect:(NSRect)dirtyRect {
    NSRect r = NSInsetRect(self.bounds, kCardBorder / 2, kCardBorder / 2);
    NSBezierPath *p = [NSBezierPath bezierPathWithRoundedRect:r xRadius:SXRadiusMD yRadius:SXRadiusMD];
    [[SXTokens surfaceRaised] setFill];
    [p fill];
    [[SXTokens link] setStroke];
    p.lineWidth = kCardBorder;
    [p stroke];
}

@end

@interface SXHoverCard ()
@property (strong) NSPanel *panel;
@property (strong) SXHoverCardView *card;
@property (weak) NSView *view;
@property (strong) id key;
@property (copy) NSString *text;
@property (strong) id monitor;
@end

@implementation SXHoverCard

+(SXHoverCard *)shared {
    static SXHoverCard *card;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ card = [[SXHoverCard alloc] init]; });
    return card;
}

+(void)showText:(NSString *)text forView:(NSView *)view key:(id)key {
    [[self shared] showText:text forView:view key:key];
}

+(void)hide {
    [[self shared] hide];
}

+(NSAttributedString *)styledText:(NSString *)text {
    if (text.length > kCardMaxChars) {
        text = [[text substringToIndex:kCardMaxChars] stringByAppendingString:@"…"];
    }
    NSMutableParagraphStyle *para = [[NSMutableParagraphStyle alloc] init];
    para.lineBreakMode = NSLineBreakByWordWrapping;
    para.lineSpacing = 2;
    NSDictionary *strong = @{NSFontAttributeName: [SXTokens bodyStrong], NSForegroundColorAttributeName: [SXTokens ink], NSParagraphStyleAttributeName: para};
    NSDictionary *plain = @{NSFontAttributeName: [SXTokens body], NSForegroundColorAttributeName: [SXTokens ink], NSParagraphStyleAttributeName: para};
    NSDictionary *muted = @{NSFontAttributeName: [SXTokens body], NSForegroundColorAttributeName: [SXTokens inkMuted], NSParagraphStyleAttributeName: para};
    NSDictionary *heading = @{NSFontAttributeName: [SXTokens bodyStrong], NSForegroundColorAttributeName: [SXTokens link], NSParagraphStyleAttributeName: para};
    NSCharacterSet *nameChars = [NSCharacterSet characterSetWithCharactersInString:@"abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ "];
    NSMutableAttributedString *out = [[NSMutableAttributedString alloc] init];
    NSArray<NSString *> *lines = [text componentsSeparatedByString:@"\n"];
    for (NSUInteger i = 0; i < lines.count; i++) {
        NSString *line = lines[i];
        NSRange colon = [line rangeOfString:@":"];
        // A "Name:" prefix is a short run of words at the start of the line, e.g. "API name:".
        BOOL isName = colon.location != NSNotFound && colon.location > 0 && colon.location <= 20 &&
            [[line substringToIndex:colon.location] rangeOfCharacterFromSet:nameChars.invertedSet].location == NSNotFound;
        if (i == 0) {
            [out appendAttributedString:[[NSAttributedString alloc] initWithString:line attributes:strong]];
        } else if (isName && NSMaxRange(colon) == line.length) {
            // a line that is only a name, e.g. "Metadata:", heads the lines under it
            [out appendAttributedString:[[NSAttributedString alloc] initWithString:line attributes:heading]];
        } else if (isName) {
            [out appendAttributedString:[[NSAttributedString alloc] initWithString:[line substringToIndex:NSMaxRange(colon)] attributes:muted]];
            [out appendAttributedString:[[NSAttributedString alloc] initWithString:[line substringFromIndex:NSMaxRange(colon)] attributes:plain]];
        } else {
            [out appendAttributedString:[[NSAttributedString alloc] initWithString:line attributes:plain]];
        }
        if (i + 1 < lines.count) [out appendAttributedString:[[NSAttributedString alloc] initWithString:@"\n" attributes:plain]];
    }
    return out;
}

-(void)showText:(NSString *)text forView:(NSView *)view key:(id)key {
    if (text.length == 0 || view.window == nil) {
        [self hide];
        return;
    }
    if (self.view == view && self.text != nil && (key == self.key || [key isEqual:self.key])) return;
    BOOL wasUp = self.panel.isVisible;
    [NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(present) object:nil];
    self.view = view;
    self.key = key;
    self.text = text;
    [self installMonitor];
    if (wasUp) {
        [self present];
    } else {
        [self performSelector:@selector(present) withObject:nil afterDelay:kCardDelay inModes:@[NSRunLoopCommonModes]];
    }
}

-(void)hide {
    [NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(present) object:nil];
    self.view = nil;
    self.key = nil;
    self.text = nil;
    if (self.monitor != nil) {
        [NSEvent removeMonitor:self.monitor];
        self.monitor = nil;
    }
    [self.panel orderOut:nil];
}

// A click, a key press or scrolling puts the card away; the view under the pointer asks again
// when the pointer next moves.
-(void)installMonitor {
    if (self.monitor != nil) return;
    __weak SXHoverCard *weakSelf = self;
    NSEventMask mask = NSEventMaskLeftMouseDown | NSEventMaskRightMouseDown | NSEventMaskOtherMouseDown | NSEventMaskKeyDown | NSEventMaskScrollWheel;
    self.monitor = [NSEvent addLocalMonitorForEventsMatchingMask:mask handler:^NSEvent *(NSEvent *event) {
        [weakSelf hide];
        return event;
    }];
}

-(void)buildPanel {
    NSPanel *p = [[NSPanel alloc] initWithContentRect:NSMakeRect(0, 0, 100, 40)
                                            styleMask:NSWindowStyleMaskBorderless | NSWindowStyleMaskNonactivatingPanel
                                              backing:NSBackingStoreBuffered defer:YES];
    p.opaque = NO;
    p.backgroundColor = [NSColor clearColor];
    p.hasShadow = YES;
    p.level = NSPopUpMenuWindowLevel;
    p.ignoresMouseEvents = YES;
    p.hidesOnDeactivate = YES;
    p.releasedWhenClosed = NO;
    p.collectionBehavior = NSWindowCollectionBehaviorTransient | NSWindowCollectionBehaviorIgnoresCycle;
    self.card = [[SXHoverCardView alloc] initWithFrame:NSMakeRect(0, 0, 100, 40)];
    p.contentView = self.card;
    self.panel = p;
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(hide) name:NSApplicationDidResignActiveNotification object:nil];
}

-(void)present {
    NSView *view = self.view;
    NSWindow *window = view.window;
    if (self.text.length == 0 || window == nil || !window.isVisible) {
        [self hide];
        return;
    }
    if (self.panel == nil) [self buildPanel];
    // The card follows the appearance of the window it describes, whatever the system uses.
    self.panel.appearance = view.effectiveAppearance;
    __block NSAttributedString *styled = nil;
    [view.effectiveAppearance performAsCurrentDrawingAppearance:^{
        styled = [SXHoverCard styledText:self.text];
    }];
    NSTextField *label = self.card.label;
    label.attributedStringValue = styled;
    label.preferredMaxLayoutWidth = kCardMaxTextWidth;
    NSSize textSize = [label.cell cellSizeForBounds:NSMakeRect(0, 0, kCardMaxTextWidth, 10000)];
    textSize = NSMakeSize(ceil(MIN(textSize.width, kCardMaxTextWidth)), ceil(textSize.height));
    NSSize size = NSMakeSize(textSize.width + kCardPadding * 2, textSize.height + kCardPadding * 2);
    label.frame = NSMakeRect(kCardPadding, kCardPadding, textSize.width, textSize.height);

    // Below and to the right of the pointer, kept on the pointer's screen.
    NSPoint mouse = [NSEvent mouseLocation];
    NSRect area = window.screen.visibleFrame;
    for (NSScreen *s in [NSScreen screens]) {
        if (NSPointInRect(mouse, s.frame)) { area = s.visibleFrame; break; }
    }
    NSPoint origin = NSMakePoint(mouse.x + 14, mouse.y - 18 - size.height);
    if (origin.x + size.width > NSMaxX(area) - 4) origin.x = mouse.x - 14 - size.width;
    if (origin.x < NSMinX(area) + 4) origin.x = NSMinX(area) + 4;
    if (origin.y < NSMinY(area) + 4) origin.y = mouse.y + 18;                       // no room below, go above
    if (origin.y + size.height > NSMaxY(area) - 4) origin.y = NSMaxY(area) - 4 - size.height;
    [self.panel setFrame:NSMakeRect(round(origin.x), round(origin.y), size.width, size.height) display:YES];
    [self.card setNeedsDisplay:YES];
    [self.panel orderFront:nil];
}

@end
