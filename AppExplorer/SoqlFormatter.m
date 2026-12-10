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

#import "SoqlFormatter.h"
#import "Prefs.h"

@implementation SoqlFormatOptions

+(instancetype)defaultOptions {
    SoqlFormatOptions *o = [[SoqlFormatOptions alloc] init];
    o.indent = @"    ";
    o.fieldPerLine = YES;
    o.conditionPerLine = YES;
    o.uppercaseKeywords = YES;
    return o;
}

+(NSString *)indentFromDefaults {
    NSString *v = [[NSUserDefaults standardUserDefaults] stringForKey:PREF_BEAUTIFY_INDENT];
    if ([v isEqualToString:@"2"]) return @"  ";
    if ([v isEqualToString:@"tab"]) return @"\t";
    return @"    ";
}

+(instancetype)fromDefaults {
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    SoqlFormatOptions *o = [[SoqlFormatOptions alloc] init];
    o.indent = [self indentFromDefaults];
    o.fieldPerLine = [ud objectForKey:PREF_BEAUTIFY_FIELD_PER_LINE] == nil || [ud boolForKey:PREF_BEAUTIFY_FIELD_PER_LINE];
    o.conditionPerLine = [ud objectForKey:PREF_BEAUTIFY_CONDITION_PER_LINE] == nil || [ud boolForKey:PREF_BEAUTIFY_CONDITION_PER_LINE];
    o.uppercaseKeywords = [ud boolForKey:PREF_SOQL_UPPERCASE_KEYWORDS];
    return o;
}

@end

typedef NS_ENUM(NSInteger, SFKind) { SFWord, SFString, SFComma, SFOperator, SFGroup };

// A token, or a parenthesised group of nodes.
@interface SFNode : NSObject
@property (assign) SFKind kind;
@property (copy) NSString *text;
@property (strong) NSMutableArray<SFNode *> *children;   // SFGroup only
@end

@implementation SFNode
+(instancetype)kind:(SFKind)kind text:(NSString *)text {
    SFNode *n = [[SFNode alloc] init];
    n.kind = kind;
    n.text = text;
    if (kind == SFGroup) n.children = [NSMutableArray array];
    return n;
}
-(BOOL)isWord:(NSString *)w {
    return self.kind == SFWord && [self.text caseInsensitiveCompare:w] == NSOrderedSame;
}
-(BOOL)isSubquery {
    return self.kind == SFGroup && [self.children.firstObject isWord:@"SELECT"];
}
@end

typedef NS_ENUM(NSInteger, SFClauseKind) { SFClauseLine, SFClauseList, SFClauseConditions };

@interface SFClause : NSObject
@property (copy) NSString *keyword;
@property (assign) SFClauseKind kind;
@property (strong) NSMutableArray<SFNode *> *body;
@end

@implementation SFClause
@end

@interface SoqlFormatter ()
@property (strong) SoqlFormatOptions *options;
@end

@implementation SoqlFormatter

+(NSString *)format:(NSString *)soql options:(SoqlFormatOptions *)options {
    if (soql == nil) return @"";
    NSArray<SFNode *> *nodes = [self parse:soql];
    if (nodes.count == 0 || ![nodes.firstObject isWord:@"SELECT"]) return soql;
    SoqlFormatter *f = [[SoqlFormatter alloc] init];
    f.options = options ?: [SoqlFormatOptions defaultOptions];
    return [[f linesForQuery:nodes level:0] componentsJoinedByString:@"\n"];
}

// MARK: Lexing

// The nodes of the text, with parentheses as nested groups; nil when a quote or a parenthesis
// is left open (or closed too often).
+(NSArray<SFNode *> *)parse:(NSString *)src {
    NSMutableArray<NSMutableArray<SFNode *> *> *stack = [NSMutableArray arrayWithObject:[NSMutableArray array]];
    NSCharacterSet *ws = [NSCharacterSet whitespaceAndNewlineCharacterSet];
    NSCharacterSet *ops = [NSCharacterSet characterSetWithCharactersInString:@"=!<>"];
    NSMutableCharacterSet *wordEnd = [NSMutableCharacterSet whitespaceAndNewlineCharacterSet];
    [wordEnd addCharactersInString:@"(),'=!<>"];
    NSUInteger i = 0, n = src.length;
    while (i < n) {
        unichar c = [src characterAtIndex:i];
        if ([ws characterIsMember:c]) { i++; continue; }
        if (c == '\'') {
            NSUInteger j = i + 1;
            BOOL closed = NO;
            while (j < n) {
                unichar d = [src characterAtIndex:j];
                if (d == '\\') { j += 2; continue; }
                if (d == '\'') { closed = YES; break; }
                j++;
            }
            if (!closed) return nil;
            [stack.lastObject addObject:[SFNode kind:SFString text:[src substringWithRange:NSMakeRange(i, j + 1 - i)]]];
            i = j + 1;
        } else if (c == '(') {
            SFNode *g = [SFNode kind:SFGroup text:@""];
            [stack.lastObject addObject:g];
            [stack addObject:g.children];
            i++;
        } else if (c == ')') {
            if (stack.count < 2) return nil;
            [stack removeLastObject];
            i++;
        } else if (c == ',') {
            [stack.lastObject addObject:[SFNode kind:SFComma text:@","]];
            i++;
        } else {
            NSCharacterSet *run = [ops characterIsMember:c] ? ops.invertedSet : wordEnd;
            NSUInteger j = i + 1;
            while (j < n && ![run characterIsMember:[src characterAtIndex:j]]) j++;
            SFKind kind = [ops characterIsMember:c] ? SFOperator : SFWord;
            [stack.lastObject addObject:[SFNode kind:kind text:[src substringWithRange:NSMakeRange(i, j - i)]]];
            i = j;
        }
    }
    if (stack.count != 1) return nil;
    return stack.firstObject;
}

// MARK: One line

// Words that are followed by a space before a parenthesis; any other word before one is a
// function name, e.g. COUNT(Id).
+(NSSet<NSString *> *)spacedWords {
    static NSSet<NSString *> *words;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        words = [NSSet setWithArray:[@"IN NOT AND OR INCLUDES EXCLUDES LIKE WHEN THEN ELSE BY SELECT WHERE HAVING FROM AT ABOVE BELOW ABOVE_OR_BELOW" componentsSeparatedByString:@" "]];
    });
    return words;
}

// The separator between two neighbours on a line.
-(NSString *)gapAfter:(SFNode *)prev before:(SFNode *)next {
    if (prev == nil) return @"";
    if (next.kind == SFComma) return @"";
    if (next.kind == SFGroup && prev.kind == SFWord && ![[SoqlFormatter spacedWords] containsObject:prev.text.uppercaseString]) return @"";
    return @" ";
}

-(NSString *)compact:(NSArray<SFNode *> *)nodes {
    NSMutableString *s = [NSMutableString string];
    SFNode *prev = nil;
    for (SFNode *n in nodes) {
        [s appendString:[self gapAfter:prev before:n]];
        if (n.kind == SFGroup) [s appendFormat:@"(%@)", [self compact:n.children]];
        else [s appendString:n.text];
        prev = n;
    }
    return s;
}

-(NSString *)pad:(NSInteger)level {
    return [@"" stringByPaddingToLength:self.options.indent.length * (NSUInteger)level withString:self.options.indent startingAtIndex:0];
}

-(NSString *)keyword:(NSString *)typed {
    return self.options.uppercaseKeywords ? typed.uppercaseString : typed;
}

// MARK: Several lines

// One list item or condition, starting with prefix. A subquery in it opens out over its own
// lines, one level in; everything else stays on the line.
-(NSArray<NSString *> *)linesForItem:(NSArray<SFNode *> *)nodes prefix:(NSString *)prefix level:(NSInteger)level {
    NSMutableArray<NSString *> *lines = [NSMutableArray array];
    NSMutableString *cur = [NSMutableString stringWithString:prefix];
    SFNode *prev = nil;
    for (SFNode *n in nodes) {
        NSString *gap = (prev == nil) ? @"" : [self gapAfter:prev before:n];
        if ([n isSubquery]) {
            [cur appendFormat:@"%@(", gap];
            [lines addObject:[[self pad:level] stringByAppendingString:cur]];
            [lines addObjectsFromArray:[self linesForQuery:n.children level:level + 1]];
            cur = [NSMutableString stringWithString:@")"];
        } else if (n.kind == SFGroup) {
            [cur appendFormat:@"%@(%@)", gap, [self compact:n.children]];
        } else {
            [cur appendFormat:@"%@%@", gap, n.text];
        }
        prev = n;
    }
    [lines addObject:[[self pad:level] stringByAppendingString:cur]];
    return lines;
}

// Splits a query's own nodes (not those inside parentheses) into its clauses.
-(NSArray<SFClause *> *)clausesOf:(NSArray<SFNode *> *)nodes {
    NSMutableArray<SFClause *> *clauses = [NSMutableArray array];
    SFClause *cur = nil;
    NSUInteger i = 0;
    while (i < nodes.count) {
        SFNode *n = nodes[i];
        SFNode *next = i + 1 < nodes.count ? nodes[i + 1] : nil;
        NSString *w = n.kind == SFWord ? n.text.uppercaseString : nil;
        NSUInteger words = 0;
        SFClauseKind kind = SFClauseLine;
        if ([w isEqualToString:@"SELECT"] && cur == nil) { words = 1; kind = SFClauseList; }
        else if (cur == nil) { words = 0; }
        else if ([w isEqualToString:@"WHERE"] || [w isEqualToString:@"HAVING"]) { words = 1; kind = SFClauseConditions; }
        else if (([w isEqualToString:@"GROUP"] || [w isEqualToString:@"ORDER"]) && [next isWord:@"BY"]) { words = 2; kind = SFClauseList; }
        else if ([w isEqualToString:@"USING"] && [next isWord:@"SCOPE"]) { words = 2; }
        else if ([w isEqualToString:@"FOR"] && next.kind == SFWord) { words = 2; }
        else if ([w isEqualToString:@"UPDATE"] && next.kind == SFWord) { words = 2; }
        else if ([w isEqualToString:@"FROM"] || [w isEqualToString:@"WITH"] || [w isEqualToString:@"LIMIT"] || [w isEqualToString:@"OFFSET"]) { words = 1; }
        if (words > 0) {
            cur = [[SFClause alloc] init];
            cur.kind = kind;
            cur.body = [NSMutableArray array];
            NSMutableArray<NSString *> *parts = [NSMutableArray array];
            for (NSUInteger k = 0; k < words; k++) [parts addObject:[self keyword:nodes[i + k].text]];
            cur.keyword = [parts componentsJoinedByString:@" "];
            [clauses addObject:cur];
            i += words;
        } else {
            if (cur == nil) {   // can't happen for a SELECT, kept so no token is ever dropped
                cur = [[SFClause alloc] init];
                cur.keyword = @"";
                cur.body = [NSMutableArray array];
                [clauses addObject:cur];
            }
            [cur.body addObject:n];
            i++;
        }
    }
    return clauses;
}

-(NSArray<NSArray<SFNode *> *> *)splitAtCommas:(NSArray<SFNode *> *)nodes {
    NSMutableArray<NSMutableArray<SFNode *> *> *items = [NSMutableArray arrayWithObject:[NSMutableArray array]];
    for (SFNode *n in nodes) {
        if (n.kind == SFComma) [items addObject:[NSMutableArray array]];
        else [items.lastObject addObject:n];
    }
    return items;
}

-(NSArray<NSString *> *)linesForQuery:(NSArray<SFNode *> *)nodes level:(NSInteger)level {
    NSMutableArray<NSString *> *lines = [NSMutableArray array];
    NSString *pad = [self pad:level];
    for (SFClause *c in [self clausesOf:nodes]) {
        BOOL open = c.body.count > 0 &&
            ((c.kind == SFClauseList && self.options.fieldPerLine) || (c.kind == SFClauseConditions && self.options.conditionPerLine));
        if (!open) {
            NSString *body = [self compact:c.body];
            NSString *sep = (c.keyword.length > 0 && body.length > 0) ? @" " : @"";
            [lines addObject:[NSString stringWithFormat:@"%@%@%@%@", pad, c.keyword, sep, body]];
            continue;
        }
        [lines addObject:[pad stringByAppendingString:c.keyword]];
        if (c.kind == SFClauseList) {
            NSArray<NSArray<SFNode *> *> *items = [self splitAtCommas:c.body];
            for (NSUInteger i = 0; i < items.count; i++) {
                NSMutableArray<NSString *> *itemLines = [[self linesForItem:items[i] prefix:@"" level:level + 1] mutableCopy];
                if (i + 1 < items.count) {
                    itemLines[itemLines.count - 1] = [itemLines.lastObject stringByAppendingString:@","];
                }
                [lines addObjectsFromArray:itemLines];
            }
        } else {
            NSMutableArray<SFNode *> *cond = [NSMutableArray array];
            NSString *prefix = @"";
            for (SFNode *n in c.body) {
                if ([n isWord:@"AND"] || [n isWord:@"OR"]) {
                    if (cond.count > 0 || prefix.length > 0) {
                        [lines addObjectsFromArray:[self linesForItem:cond prefix:prefix level:level + 1]];
                    }
                    cond = [NSMutableArray array];
                    prefix = [[self keyword:n.text] stringByAppendingString:@" "];
                } else {
                    [cond addObject:n];
                }
            }
            [lines addObjectsFromArray:[self linesForItem:cond prefix:prefix level:level + 1]];
        }
    }
    return lines;
}

@end
