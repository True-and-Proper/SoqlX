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

#import <XCTest/XCTest.h>
#import "SoqlFormatter.h"
#import "ApexFormatter.h"
#import "RecentScripts.h"
#import "SavedQueries.h"
#import "Prefs.h"

@interface FormatterTests : XCTestCase
@end

@implementation FormatterTests

static NSString *Lines(NSArray<NSString *> *lines) {
    return [lines componentsJoinedByString:@"\n"];
}

-(NSString *)soql:(NSString *)q {
    return [SoqlFormatter format:q options:[SoqlFormatOptions defaultOptions]];
}

// MARK: SOQL

-(void)testSimpleQuery {
    XCTAssertEqualObjects([self soql:@"select Id, Name from Account where Name like 'A%' and CreatedDate = TODAY order by Name limit 10"], Lines(@[
        @"SELECT",
        @"    Id,",
        @"    Name",
        @"FROM Account",
        @"WHERE",
        @"    Name like 'A%'",
        @"    AND CreatedDate = TODAY",
        @"ORDER BY",
        @"    Name",
        @"LIMIT 10",
    ]));
}

-(void)testSubqueriesOpenOut {
    XCTAssertEqualObjects([self soql:@"SELECT Id, (SELECT Id FROM Contacts) FROM Account WHERE Id IN (SELECT AccountId FROM Contact)"], Lines(@[
        @"SELECT",
        @"    Id,",
        @"    (",
        @"        SELECT",
        @"            Id",
        @"        FROM Contacts",
        @"    )",
        @"FROM Account",
        @"WHERE",
        @"    Id IN (",
        @"        SELECT",
        @"            AccountId",
        @"        FROM Contact",
        @"    )",
    ]));
}

-(void)testNestedConditionsStayTogether {
    XCTAssertEqualObjects([self soql:@"SELECT Id FROM Account WHERE (a=1 OR (b=2 AND c=3)) AND d!=4"], Lines(@[
        @"SELECT",
        @"    Id",
        @"FROM Account",
        @"WHERE",
        @"    (a = 1 OR (b = 2 AND c = 3))",
        @"    AND d != 4",
    ]));
}

-(void)testStringsAreNotTouched {
    NSString *out = [self soql:@"SELECT Id FROM Account WHERE Name = 'select a,b from  x where (y' AND Phone = 'O\\'Neil and  co'"];
    XCTAssertTrue([out containsString:@"Name = 'select a,b from  x where (y'"]);
    XCTAssertTrue([out containsString:@"AND Phone = 'O\\'Neil and  co'"]);
    XCTAssertEqual([out componentsSeparatedByString:@"\n"].count, (NSUInteger)6);
}

-(void)testFunctionsAndOtherClauses {
    XCTAssertEqualObjects([self soql:@"select count(Id) c, toLabel(Status) from Case using scope mine with SECURITY_ENFORCED group by Status having count(Id) > 1 offset 5 for update"], Lines(@[
        @"SELECT",
        @"    count(Id) c,",
        @"    toLabel(Status)",
        @"FROM Case",
        @"USING SCOPE mine",
        @"WITH SECURITY_ENFORCED",
        @"GROUP BY",
        @"    Status",
        @"HAVING",
        @"    count(Id) > 1",
        @"OFFSET 5",
        @"FOR UPDATE",
    ]));
}

-(void)testOptions {
    SoqlFormatOptions *o = [SoqlFormatOptions defaultOptions];
    o.indent = @"\t";
    o.fieldPerLine = NO;
    o.uppercaseKeywords = NO;
    XCTAssertEqualObjects([SoqlFormatter format:@"select Id,Name from Account where a=1 or b=2" options:o], Lines(@[
        @"select Id, Name",
        @"from Account",
        @"where",
        @"\ta = 1",
        @"\tor b = 2",
    ]));
    o.fieldPerLine = YES;
    o.conditionPerLine = NO;
    o.indent = @"  ";
    XCTAssertEqualObjects([SoqlFormatter format:@"select Id,Name from Account where a=1 or b=2" options:o], Lines(@[
        @"select",
        @"  Id,",
        @"  Name",
        @"from Account",
        @"where a = 1 or b = 2",
    ]));
}

-(void)testFormattingTwiceChangesNothing {
    NSString *once = [self soql:@"select Id, (select Id from Contacts order by Name) from Account where x in ('a','b') and y = 1 order by Name desc nulls last, Id"];
    XCTAssertEqualObjects([self soql:once], once);
}

-(void)testTextThatCannotBeFormattedIsReturnedAsIs {
    for (NSString *q in @[@"FIND {x} RETURNING Account", @"select Id from Account where (a = 1", @"select Id from Account where Name = 'open", @"", @"select Id from Account)"]) {
        XCTAssertEqualObjects([self soql:q], q);
    }
}

-(void)testOptionsFromDefaults {
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    id savedIndent = [ud objectForKey:PREF_BEAUTIFY_INDENT];
    [ud setObject:@"2" forKey:PREF_BEAUTIFY_INDENT];
    XCTAssertEqualObjects([SoqlFormatOptions indentFromDefaults], @"  ");
    [ud setObject:@"tab" forKey:PREF_BEAUTIFY_INDENT];
    XCTAssertEqualObjects([SoqlFormatOptions indentFromDefaults], @"\t");
    [ud setObject:@"4" forKey:PREF_BEAUTIFY_INDENT];
    XCTAssertEqualObjects([SoqlFormatOptions fromDefaults].indent, @"    ");
    if (savedIndent) [ud setObject:savedIndent forKey:PREF_BEAUTIFY_INDENT];
    else [ud removeObjectForKey:PREF_BEAUTIFY_INDENT];
}

// MARK: Apex

-(NSString *)apex:(NSString *)a {
    return [ApexFormatter format:a indent:@"    "];
}

-(void)testApexBlocksAndStatements {
    XCTAssertEqualObjects([self apex:@"for(Account a:accts){a.Name='x;y{';if(a.Id!=null){System.debug(a);}else{System.debug('no');}}"], Lines(@[
        @"for(Account a:accts) {",
        @"    a.Name='x;y{';",
        @"    if(a.Id!=null) {",
        @"        System.debug(a);",
        @"    } else {",
        @"        System.debug('no');",
        @"    }",
        @"}",
    ]));
}

-(void)testApexBraceOnItsOwnLineJoinsTryCatch {
    XCTAssertEqualObjects([self apex:@"try\n{\n  insert acct;\n}\ncatch(Exception e)\n{\n System.debug(e); // oops\n}\nfinally { }"], Lines(@[
        @"try {",
        @"    insert acct;",
        @"} catch(Exception e) {",
        @"    System.debug(e); // oops",
        @"} finally {",
        @"}",
    ]));
}

-(void)testApexInitialisersLoopsAndContinuations {
    XCTAssertEqualObjects([self apex:@"Map<String,Integer> m = new Map<String,Integer>{'a'=>1,\n'b'=>2};\nfor(Integer i=0;i<3;i++){ do { i++; } while(i<2); }\nInteger x = 1 +\n2;"], Lines(@[
        @"Map<String,Integer> m = new Map<String,Integer>{'a'=>1,",
        @"    'b'=>2};",
        @"for(Integer i=0;i<3;i++) {",
        @"    do {",
        @"        i++;",
        @"    } while(i<2);",
        @"}",
        @"Integer x = 1 +",
        @"    2;",
    ]));
}

-(void)testApexCommentsAndBlankLines {
    XCTAssertEqualObjects([self apex:@"  // first\nInteger a = 1;\n\n\n\n/* block\n   * more */\nif (a == 1)\nreturn;\n@TestVisible\nInteger b;"], Lines(@[
        @"// first",
        @"Integer a = 1;",
        @"",
        @"/* block",
        @" * more */",
        @"if (a == 1)",
        @"    return;",
        @"@TestVisible",
        @"Integer b;",
    ]));
}

-(void)testApexIndentAndIdempotence {
    NSString *src = @"if (x) {\nfoo();\n}";
    XCTAssertEqualObjects([ApexFormatter format:src indent:@"\t"], @"if (x) {\n\tfoo();\n}");
    NSString *once = [self apex:@"class A{void f(){List<String> l=new List<String>{'a','b'};for(String s:l){System.debug(s);}}}"];
    XCTAssertEqualObjects([self apex:once], once);
}

-(void)testApexThatCannotBeFormatted {
    for (NSString *a in @[@"if (x) { broken(", @"String s = 'open;", @"/* never closed", @"foo(); }"]) {
        XCTAssertNil([ApexFormatter formatted:a indent:@"    "], @"%@", a);
        XCTAssertEqualObjects([self apex:a], a);
    }
    XCTAssertEqualObjects([ApexFormatter formatted:@"" indent:@"    "], @"");
}

// MARK: Apex Builder stores

-(void)testRecentScripts {
    NSString *suite = @"FormatterTests.recent";
    NSUserDefaults *ud = [[NSUserDefaults alloc] initWithSuiteName:suite];
    [ud removePersistentDomainForName:suite];
    [ud setInteger:2 forKey:PREF_MAX_RECENT_QUERIES];
    [RecentScripts useDefaults:ud];
    XCTAssertEqualObjects([RecentScripts allForUser:@"005A"], @[]);
    [RecentScripts add:@"  a();\n" forUser:@"005A"];
    [RecentScripts add:@"b();" forUser:@"005A"];
    [RecentScripts add:@"   " forUser:@"005A"];
    XCTAssertEqualObjects([RecentScripts allForUser:@"005A"], (@[@"b();", @"a();"]));
    [RecentScripts add:@"a();" forUser:@"005A"];          // moves up, no duplicate
    XCTAssertEqualObjects([RecentScripts allForUser:@"005A"], (@[@"a();", @"b();"]));
    [RecentScripts add:@"c();" forUser:@"005A"];          // the limit of 2 drops the oldest
    XCTAssertEqualObjects([RecentScripts allForUser:@"005A"], (@[@"c();", @"a();"]));
    XCTAssertEqualObjects([RecentScripts allForUser:@"005B"], @[]);   // kept per user
    [RecentScripts useDefaults:nil];
    [ud removePersistentDomainForName:suite];
}

-(void)testSavedScriptsAreKeptApartFromSavedQueries {
    NSString *suite = @"FormatterTests.saved";
    NSUserDefaults *ud = [[NSUserDefaults alloc] initWithSuiteName:suite];
    [ud removePersistentDomainForName:suite];
    [SavedQueries useDefaults:ud];
    [SavedQueries addName:@"Accounts" soql:@"select Id from Account"];
    [SavedQueries addName:@"" soql:@"System.debug(1);" forKey:SavedApexScriptsDefaultsKey];
    [SavedQueries addName:@"Two" soql:@"System.debug(2);" forKey:SavedApexScriptsDefaultsKey];
    XCTAssertEqual([SavedQueries all].count, (NSUInteger)1);
    NSArray<SavedQuery *> *scripts = [SavedQueries allForKey:SavedApexScriptsDefaultsKey];
    XCTAssertEqualObjects([scripts valueForKey:@"name"], (@[@"Two", @"Untitled script"]));
    [SavedQueries renameAtIndex:1 to:@"One" forKey:SavedApexScriptsDefaultsKey];
    [SavedQueries removeAtIndex:0 forKey:SavedApexScriptsDefaultsKey];
    scripts = [SavedQueries allForKey:SavedApexScriptsDefaultsKey];
    XCTAssertEqualObjects([scripts valueForKey:@"name"], @[@"One"]);
    XCTAssertEqualObjects(scripts.firstObject.soql, @"System.debug(1);");
    XCTAssertEqual([SavedQueries all].count, (NSUInteger)1);
    XCTAssertEqualObjects([SavedQueries suggestedNameForApex:@"// note\n\nInteger total = [SELECT COUNT() FROM Account WHERE Name != null];"],
                          @"Integer total = [SELECT COUNT() FROM Acc…");
    XCTAssertEqualObjects([SavedQueries suggestedNameForApex:@"// only a comment"], @"Untitled script");
    [SavedQueries useDefaults:nil];
    [ud removePersistentDomainForName:suite];
}

@end
