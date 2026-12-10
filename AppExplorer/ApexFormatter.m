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

#import "ApexFormatter.h"

typedef NS_ENUM(unichar, AFOpen) { AFBlock = 'B', AFDoBlock = 'D', AFInlineBrace = 'I', AFParen = '(', AFBracket = '[' };

@interface ApexFormatter ()
@property (copy) NSString *src;
@property (copy) NSString *indent;
@property (strong) NSMutableArray<NSString *> *lines;
@property (strong) NSMutableString *cur;          // the line being built, without its indent
@property (strong) NSMutableArray<NSNumber *> *open;   // AFOpen of every open brace, parenthesis and bracket
@property (assign) NSInteger depth;               // open blocks
@property (assign) NSInteger inlineDepth;         // open parentheses, brackets and initialiser braces
@property (assign) NSInteger lineDepth;           // depth where the current line started
@property (assign) BOOL lineContinues;            // the current line started inside a statement
@property (assign) BOOL lineHasCode;              // the current line holds more than a comment
@property (assign) BOOL statementOpen;            // the last code line did not end its statement
@property (assign) BOOL endedStatement;           // the last code character was a block brace or a statement's ;
@property (assign) unichar lastCode;              // the last code character that is not white space
@property (assign) NSInteger newlines;            // source newlines since the last character that is not white space
@property (assign) BOOL blankBefore;              // a blank line goes before the current line
@property (assign) NSInteger prevDepth;           // the last flushed line: its depth,
@property (assign) BOOL prevContinues;            // whether it continued a statement
@property (assign) BOOL prevHasCode;              // and whether it held code
@end

@implementation ApexFormatter

+(NSString *)format:(NSString *)apex indent:(NSString *)indent {
    return [self formatted:apex indent:indent] ?: (apex ?: @"");
}

+(NSString *)formatted:(NSString *)apex indent:(NSString *)indent {
    if (apex.length == 0) return @"";
    ApexFormatter *f = [[ApexFormatter alloc] init];
    f.src = apex;
    f.indent = indent.length > 0 ? indent : @"    ";
    f.lines = [NSMutableArray array];
    f.cur = [NSMutableString string];
    f.open = [NSMutableArray array];
    return [f run] ? [f.lines componentsJoinedByString:@"\n"] : nil;
}

static BOOL AFIsSpace(unichar c) { return c == ' ' || c == '\t' || c == '\r' || c == '\n'; }
static BOOL AFIsWordChar(unichar c) { return c == '_' || (c >= '0' && c <= '9') || (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z'); }

-(NSString *)pad:(NSInteger)level {
    if (level <= 0) return @"";
    return [@"" stringByPaddingToLength:self.indent.length * (NSUInteger)level withString:self.indent startingAtIndex:0];
}

// Called before the first character of a line goes in.
-(void)startLineIfNeeded {
    if (self.cur.length > 0) return;
    self.lineDepth = self.depth;
    self.lineContinues = self.statementOpen || self.inlineDepth > 0;
    self.lineHasCode = NO;
    self.blankBefore = self.newlines >= 2 && self.lines.count > 0;
}

-(void)appendCode:(unichar)c {
    if (AFIsSpace(c)) {
        if (self.cur.length > 0) [self.cur appendFormat:@"%C", c];
        return;
    }
    [self startLineIfNeeded];
    [self.cur appendFormat:@"%C", c];
    self.lastCode = c;
    self.endedStatement = NO;
    self.lineHasCode = YES;
    self.newlines = 0;
}

-(void)appendComment:(NSString *)text {
    [self startLineIfNeeded];
    if (self.cur.length > 0 && !AFIsSpace([self.cur characterAtIndex:self.cur.length - 1])) [self.cur appendString:@" "];
    [self.cur appendString:text];
    self.newlines = 0;
}

-(void)flush {
    NSString *text = [self.cur stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    [self.cur setString:@""];
    if (text.length == 0) return;
    NSInteger level = self.lineDepth + (self.lineContinues ? 1 : 0);
    NSString *pad = [self pad:level];
    if (self.blankBefore && self.lines.count > 0 && ![self.lines.lastObject hasSuffix:@"{"] && self.lines.lastObject.length > 0) {
        [self.lines addObject:@""];
    }
    // A block comment brings its own line breaks; every line of it gets the indent.
    NSMutableArray<NSString *> *parts = [NSMutableArray array];
    for (NSString *part in [text componentsSeparatedByString:@"\n"]) [parts addObject:[pad stringByAppendingString:part]];
    [self.lines addObject:[parts componentsJoinedByString:@"\n"]];
    self.prevDepth = self.lineDepth;
    self.prevContinues = self.lineContinues;
    self.prevHasCode = self.lineHasCode;
    if (self.lineHasCode) {
        self.statementOpen = !self.endedStatement && ![text hasPrefix:@"@"];
    }
    self.blankBefore = NO;
}

// The index of the next character that is not a space or tab (newlines too when acrossLines).
-(NSUInteger)skipSpaceFrom:(NSUInteger)i acrossLines:(BOOL)acrossLines {
    while (i < self.src.length) {
        unichar c = [self.src characterAtIndex:i];
        if (c == ' ' || c == '\t' || c == '\r' || (acrossLines && c == '\n')) i++;
        else break;
    }
    return i;
}

-(BOOL)commentStartsAt:(NSUInteger)i {
    if (i + 1 >= self.src.length || [self.src characterAtIndex:i] != '/') return NO;
    unichar d = [self.src characterAtIndex:i + 1];
    return d == '/' || d == '*';
}

-(BOOL)word:(NSString *)w isAt:(NSUInteger)i {
    if (i + w.length > self.src.length) return NO;
    if ([self.src compare:w options:NSCaseInsensitiveSearch range:NSMakeRange(i, w.length)] != NSOrderedSame) return NO;
    return i + w.length == self.src.length || !AFIsWordChar([self.src characterAtIndex:i + w.length]);
}

// Ends the line after a block brace or a statement, unless a comment follows on the same line.
-(void)endLineUnlessCommentAt:(NSUInteger)i {
    NSUInteger j = [self skipSpaceFrom:i acrossLines:NO];
    if (![self commentStartsAt:j]) [self flush];
}

-(BOOL)run {
    NSString *src = self.src;
    NSUInteger n = src.length, i = 0;
    while (i < n) {
        unichar c = [src characterAtIndex:i];
        unichar next = i + 1 < n ? [src characterAtIndex:i + 1] : 0;
        if (c == '\'') {
            NSUInteger j = i + 1;
            BOOL closed = NO;
            while (j < n) {
                unichar d = [src characterAtIndex:j];
                if (d == '\\') { j += 2; continue; }
                if (d == '\'') { closed = YES; break; }
                if (d == '\n') break;
                j++;
            }
            if (!closed) return NO;
            [self startLineIfNeeded];
            [self.cur appendString:[src substringWithRange:NSMakeRange(i, j + 1 - i)]];
            self.lastCode = '\'';
            self.endedStatement = NO;
            self.lineHasCode = YES;
            self.newlines = 0;
            i = j + 1;
        } else if (c == '/' && next == '/') {
            NSRange eol = [src rangeOfString:@"\n" options:0 range:NSMakeRange(i, n - i)];
            NSUInteger end = eol.location == NSNotFound ? n : eol.location;
            NSString *text = [[src substringWithRange:NSMakeRange(i, end - i)] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
            [self appendComment:text];
            [self flush];
            i = end;
        } else if (c == '/' && next == '*') {
            NSRange close = [src rangeOfString:@"*/" options:0 range:NSMakeRange(i + 2, n - i - 2)];
            if (close.location == NSNotFound) return NO;
            NSArray<NSString *> *raw = [[src substringWithRange:NSMakeRange(i, NSMaxRange(close) - i)] componentsSeparatedByString:@"\n"];
            NSMutableArray<NSString *> *parts = [NSMutableArray array];
            for (NSUInteger k = 0; k < raw.count; k++) {
                NSString *part = [raw[k] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
                // the continuation lines of a comment line their stars up under the first one
                [parts addObject:(k > 0 && [part hasPrefix:@"*"]) ? [@" " stringByAppendingString:part] : part];
            }
            [self appendComment:[parts componentsJoinedByString:@"\n"]];
            i = NSMaxRange(close);
            // a comment on lines of its own ends its line
            NSUInteger j = [self skipSpaceFrom:i acrossLines:NO];
            if (raw.count > 1 || j >= n || [src characterAtIndex:j] == '\n') {
                if (!self.lineHasCode) [self flush];
            }
        } else if (c == '(' || c == '[') {
            [self appendCode:c];
            [self.open addObject:@(c)];
            self.inlineDepth++;
            i++;
        } else if (c == ')' || c == ']') {
            unichar want = c == ')' ? AFParen : AFBracket;
            if (self.open.count == 0 || self.open.lastObject.unsignedShortValue != want) return NO;
            [self.open removeLastObject];
            self.inlineDepth--;
            BOOL first = self.cur.length == 0;
            [self appendCode:c];
            if (first) self.lineContinues = NO;
            i++;
        } else if (c == '{') {
            if (self.inlineDepth > 0 || self.lastCode == '>' || self.lastCode == ']') {
                // a list, set, map or array initialiser stays on its line
                [self appendCode:c];
                [self.open addObject:@(AFInlineBrace)];
                self.inlineDepth++;
                i++;
                continue;
            }
            if (self.cur.length == 0 && self.prevHasCode && self.lines.count > 0 && self.statementOpen
                && ![self.lines.lastObject containsString:@"\n"] && ![self.lines.lastObject containsString:@"//"]) {
                // a brace on a line of its own joins the line it belongs to
                NSString *last = self.lines.lastObject;
                [self.lines removeLastObject];
                [self.cur setString:[last stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]]];
                self.lineDepth = self.prevDepth;
                self.lineContinues = self.prevContinues;
                self.blankBefore = NO;
            } else {
                [self startLineIfNeeded];
            }
            NSString *head = [self.cur stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
            [self.cur setString:head];
            if (head.length > 0) [self.cur appendString:@" "];
            [self.cur appendString:@"{"];
            self.lastCode = '{';
            self.endedStatement = YES;
            self.lineHasCode = YES;
            self.newlines = 0;
            [self.open addObject:@([head caseInsensitiveCompare:@"do"] == NSOrderedSame ? AFDoBlock : AFBlock)];
            self.depth++;
            i++;
            [self endLineUnlessCommentAt:i];
        } else if (c == '}') {
            if (self.open.count == 0) return NO;
            unichar top = self.open.lastObject.unsignedShortValue;
            if (top == AFInlineBrace) {
                [self.open removeLastObject];
                self.inlineDepth--;
                BOOL first = self.cur.length == 0;
                [self appendCode:c];
                if (first) self.lineContinues = NO;
                i++;
                continue;
            }
            if (top != AFBlock && top != AFDoBlock) return NO;
            [self.open removeLastObject];
            [self flush];
            self.depth--;
            self.lineDepth = self.depth;
            self.lineContinues = NO;
            self.blankBefore = NO;
            [self.cur setString:@"}"];
            self.lastCode = '}';
            self.endedStatement = YES;
            self.lineHasCode = YES;
            self.newlines = 0;
            i++;
            NSUInteger j = [self skipSpaceFrom:i acrossLines:YES];
            BOOL joinsWord = [self word:@"else" isAt:j] || [self word:@"catch" isAt:j] || [self word:@"finally" isAt:j]
                || (top == AFDoBlock && [self word:@"while" isAt:j]);
            unichar after = j < n ? [src characterAtIndex:j] : 0;
            if (joinsWord) {
                [self.cur appendString:@" "];
                i = j;
            } else if (after == ';' || after == ',' || after == ')' || after == '.') {
                i = j;
            } else {
                [self endLineUnlessCommentAt:i];
            }
        } else if (c == ';') {
            [self appendCode:c];
            i++;
            if (self.inlineDepth == 0) {
                self.endedStatement = YES;
                [self endLineUnlessCommentAt:i];
            }
        } else if (c == '\n') {
            self.newlines++;
            [self flush];
            i++;
        } else {
            [self appendCode:c];
            i++;
        }
    }
    [self flush];
    return self.open.count == 0;
}

@end
