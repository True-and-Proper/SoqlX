// Copyright (c) 2025 SoqlX contributors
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

#import "SettingsContent.h"

@implementation SettingsTopic
@end

@implementation ReleaseNote
@end

@implementation SettingsGuideSection
@end

static SettingsTopic *Topic(NSString *title, NSString *body) {
    SettingsTopic *t = [[SettingsTopic alloc] init];
    t.title = title;
    t.body = body;
    return t;
}

static SettingsGuideSection *Guide(NSString *title, NSString *intro, NSArray<SettingsTopic *> *steps, NSArray<SettingsTopic *> *tips) {
    SettingsGuideSection *g = [[SettingsGuideSection alloc] init];
    g.title = title;
    g.intro = intro;
    g.steps = steps;
    g.tips = tips;
    return g;
}

static ReleaseNote *Note(NSString *version, NSString *date, NSArray<NSString *> *items) {
    ReleaseNote *n = [[ReleaseNote alloc] init];
    n.version = version;
    n.date = date;
    n.items = items;
    return n;
}

static NSString *BundleString(NSString *key) {
    NSBundle *b = [NSBundle mainBundle];
    if (![[b.bundlePath pathExtension] isEqualToString:@"app"]) return @"5.0";
    id v = b.infoDictionary[key];
    if ([v isKindOfClass:[NSString class]] && [v length] > 0) return v;
    return @"5.0";
}

@implementation SettingsContent

+(NSArray<SettingsTopic *> *)apexDebugCategories {
    return @[
        Topic(@"Db", @"Database work: SOQL and SOSL queries and DML such as insert, update and delete."),
        Topic(@"Workflow", @"Automation that runs when records are saved: workflow rules, flows, processes and approvals."),
        Topic(@"Validation", @"Validation rules: which ones ran and whether they passed."),
        Topic(@"Callouts", @"Calls to outside services: HTTP requests and responses, and web service calls."),
        Topic(@"Apex Code", @"Your Apex as it runs: method entry and exit, variable assignments and System.debug output."),
        Topic(@"Apex Profiling", @"Performance figures: governor limit use and how long queries, DML and methods took."),
    ];
}

+(NSString *)apexDebugLevelHint {
    return @"None logs nothing and Finest logs the most. Each level includes the ones before it. Debug is a good start; a higher level makes a longer log.";
}

+(NSArray<SettingsGuideSection *> *)startHereSections {
    return @[
        Guide(@"Welcome",
              @"SoqlX is a Mac app for working with a Salesforce org. You can query data, browse the schema and run anonymous Apex.",
              @[
                  Topic(@"Log in",
                        @"Log in to an org from the login sheet. Each org opens in its own window tab. The chip at the top right shows the org type: Production, Sandbox, Developer or Trial."),
                  Topic(@"Pick a view",
                        @"The rail on the left switches between Query, Schema and Apex. Settings is at the bottom of the rail."),
                  Topic(@"Find an object",
                        @"Type in the filter field above the sidebar to narrow the list. The Recent group shows objects you queried in this org. The filter menu adds custom metadata, platform events and system objects."),
                  Topic(@"Use the panel on the right",
                        @"Details shows everything about the selected object or field, in every view. The Query view adds Query Builder and the Apex view adds Apex Builder. The button at the top right shows or hides the panel."),
              ],
              @[
                  Topic(@"Hover for details",
                        @"Hover an object or field in the sidebar to see its label, API name, type and help text. It also shows what you can do with it under Metadata."),
                  Topic(@"Refresh after Setup changes",
                        @"The refresh button above the sidebar describes the org again. Use it after you add fields in Setup."),
                  Topic(@"Label and color your orgs",
                        @"Give each org a label and color in Settings, Connections. Then you can't mix up Production and a sandbox."),
                  Topic(@"Read-only orgs",
                        @"Mark an org Read-only to block edits, deletes and anonymous Apex."),
                  Topic(@"One tab per org",
                        @"Each org has its own window tab. Press ⌘` or use the tab bar to switch."),
              ]),
        Guide(@"Query",
              @"Write SOQL, run it, then edit or download the rows.",
              @[
                  Topic(@"Build a query",
                        @"Double-click an object to write a SELECT with all its fields. Double-click a field to add it to the query. Completions appear as you type."),
                  Topic(@"Tidy it",
                        @"Click Beautify below the editor to lay the query out with each field and condition on its own line. Press ⌘Z to undo."),
                  Topic(@"Run it",
                        @"Press ⌘R, or click Run below the editor. Tick \"Include deleted and archived\" to query the Recycle Bin too."),
                  Topic(@"Read and edit results",
                        @"Click a cell to edit it when the org allows it. Ids are links. ⌘-click an Id to open the record in Salesforce. Nulls show as null."),
                  Topic(@"Download",
                        @"Click Download Results to save the rows as a CSV file."),
              ],
              @[
                  Topic(@"Query Builder",
                        @"Query Builder, in the panel on the right, has three lists: Insert Snippet, Saved Queries and Recent Queries. Click a row to use it."),
                  Topic(@"Save a query",
                        @"Click Save Current Query in Query Builder to keep the query under a name. Right-click a saved query to rename or delete it."),
                  Topic(@"Beautify your way",
                        @"Settings, Query has the Beautify options: the indent, and whether fields and conditions each get their own line."),
                  Topic(@"Deleting in Production",
                        @"Deleting in Production asks you to type DELETE and the number of records first."),
              ]),
        Guide(@"Schema",
              @"A diagram of one object and the objects related to it.",
              @[
                  Topic(@"Open an object",
                        @"Click Schema in the rail, then select an object in the sidebar. It appears in the middle of the diagram."),
                  Topic(@"Read the diagram",
                        @"Objects on the left are the ones this object looks up to. Objects on the right look up to it. Each line joins a reference field to the object it points at."),
                  Topic(@"Show more or fewer fields",
                        @"Click + in a box's title bar to show more of its fields and − to show fewer. The boxes below move to make room."),
                  Topic(@"Move around",
                        @"Drag a box to move it. Double-click a box to put that object in the middle."),
              ],
              @[
                  Topic(@"Hover for details",
                        @"Hover a box's title or a field to see the same details as in the sidebar."),
                  Topic(@"Follow a relationship",
                        @"Point at a box to highlight the lines that join it to the object in the middle."),
                  Topic(@"Details panel",
                        @"The Details panel stays available in the Schema view."),
              ]),
        Guide(@"Apex",
              @"Run anonymous Apex in the org and read its debug log.",
              @[
                  Topic(@"Write a script",
                        @"Click Apex in the rail and type your code in the editor. Apex Builder, in the panel on the right, has snippets to start from."),
                  Topic(@"Execute it",
                        @"Press ⌘↩, or click Execute. Each run is added to the list under the editor."),
                  Topic(@"Read the result",
                        @"Select a run to see whether it compiled and executed, any error, and its debug log."),
                  Topic(@"Choose what the log shows",
                        [NSString stringWithFormat:@"Each popup above the editor sets how much one kind of activity is logged. %@", [self apexDebugLevelHint]]),
              ],
              [[self apexDebugCategories] arrayByAddingObjectsFromArray:@[
                  Topic(@"Beautify and Clear",
                        @"Beautify fixes the indentation of the script. Clear empties the editor. Press ⌘Z to undo either."),
                  Topic(@"Apex Builder",
                        @"Apex Builder has three lists: Insert Snippet, Saved Scripts and Recent Scripts. Click Save Current Script to keep a script under a name."),
                  Topic(@"Read-only orgs",
                        @"An org marked Read-only does not run anonymous Apex."),
              ]]),
    ];
}

+(NSArray<ReleaseNote *> *)releaseNotes {
    return @[
        Note(@"5.0", @"November 2026", @[
            @"New look: the SoqlX Rebooted design system, in light and dark.",
            @"A nav rail and a docked Details panel.",
            @"An org chip showing Production, Sandbox, Developer or Trial, with a label and color you set per org.",
            @"Per-org Read-only and Prevent deleting.",
            @"Typed delete confirmation in Production.",
            @"An \"Include deleted and archived\" checkbox.",
            @"Ids are links. Null cells and row stripes are easier to read.",
            @"A Download Results button.",
            @"A Recent group and object filters in the sidebar.",
            @"Hover details on objects and fields.",
            @"Documentation in completions, and a snippet library.",
            @"Log in with your own connected app (web server flow with PKCE). Saved logins survive refresh token rotation.",
            @"A Settings page with Start Here.",
        ]),
        Note(@"4.x", @"2023", @[
            @"The original SoqlX by Simon Fell. See github.com/superfell/soqlx for its history.",
        ]),
    ];
}

+(NSString *)versionString {
    return BundleString(@"CFBundleShortVersionString");
}

+(NSString *)buildString {
    return BundleString(@"CFBundleVersion");
}

+(NSString *)footerTitle {
    return [NSString stringWithFormat:@"SoqlX Rebooted %@ · What's new", [self versionString]];
}

@end
