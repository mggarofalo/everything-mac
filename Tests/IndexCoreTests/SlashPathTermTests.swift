import XCTest
@testable import IndexCore

/// A compact-syntax word starting with "/" that is not a command is a path term.
final class SlashPathTermTests: XCTestCase {
    private var store = FileStore()
    private var index = ComponentSearchIndex()
    private var ids: [String: UInt32] = [:]

    override func setUp() {
        super.setUp()
        store = FileStore()
        ids = [:]
        let root = store.append(name: "/", parent: FileStore.noParent, size: 0,
                                mtime: 0, isDir: true, volID: 1)
        func add(_ key: String, _ name: String, under parent: UInt32, isDir: Bool = false) -> UInt32 {
            let id = store.append(name: name, parent: parent, size: 10, mtime: 0,
                                  isDir: isDir, volID: 1)
            ids[key] = id
            return id
        }
        let users = add("users", "Users", under: root, isDir: true)
        let me = add("me", "me", under: users, isDir: true)
        _ = add("report", "report.md", under: me)
        _ = add("invoice", "invoice.pdf", under: me)
        let archive = add("archive", "Archive", under: me, isDir: true)
        _ = add("oldReport", "report.md", under: archive)
        let applications = add("applications", "Applications", under: root, isDir: true)
        let xcode = add("xcode", "Xcode.app", under: applications, isDir: true)
        _ = add("xcodeReport", "report.md", under: xcode)
        XCTAssertTrue(index.rebuild(with: store))
    }

    private func search(_ text: String, matchPath: Bool = false) -> [UInt32] {
        QueryEngine().search(Query(text: text, matchPath: matchPath), in: store,
                             componentIndex: index)
    }

    private func ids(_ keys: String...) -> [UInt32] { keys.map { ids[$0]! }.sorted() }

    func testUnknownSlashWordIsAValidPathTerm() {
        let plan = Query(text: "/Users").plan
        XCTAssertTrue(plan.isValid)
        XCTAssertNil(plan.validationMessage)
        XCTAssertEqual(plan.pathTerms, ["/Users"])
        XCTAssertEqual(plan.termGroups, [[]])
        XCTAssertFalse(Query(text: "/Users").isUnconstrained)
    }

    func testKnownCommandsStillParseAsCommands() {
        let plan = Query(text: "/FILETYPE md /not Archive /in ~ /type file /limit 5").plan
        XCTAssertTrue(plan.isValid)
        XCTAssertEqual(plan.fileTypes, ["md"])
        XCTAssertEqual(plan.excludedTerms, ["Archive"])
        XCTAssertEqual(plan.limit, 5)
        XCTAssertEqual(plan.pathTerms, [])
        XCTAssertEqual(Query(text: "/filetype").plan.validationMessage,
                       "/filetype needs one argument.")
    }

    func testPastedPathMatchesFullPathWithMatchPathOff() {
        XCTAssertEqual(search("/Users"),
                       ids("users", "me", "report", "invoice", "archive", "oldReport"))
        XCTAssertEqual(search("/applications/xcode"), ids("xcode", "xcodeReport"))
        XCTAssertEqual(search("/Users", matchPath: true), search("/Users"))
        XCTAssertEqual(search("/nowhere"), [])
    }

    func testPathTermNarrowsNameTermsAndAlternatives() {
        XCTAssertEqual(search("report /Users"), ids("report", "oldReport"))
        XCTAssertEqual(search("report /Users/me /or invoice"),
                       ids("report", "oldReport", "invoice"))
        XCTAssertEqual(search("report /Users /not Archive"), ids("report"))
        XCTAssertEqual(search("/Users /filetype md"), ids("report", "oldReport"))
        XCTAssertEqual(search("/in /Applications /me"), [])
        XCTAssertEqual(search("/me/Archive /regex ^report"), ids("oldReport"))
    }

    /// Structured queries and engine-internal per-term searches must not re-read a
    /// leading "/" as a compact path term.
    func testStructuredSlashValuesKeepTheirConstraint() {
        XCTAssertEqual(search("path:/Users/me/Archive"), ids("archive", "oldReport"))
        XCTAssertEqual(search("path:/Users/me/Archive filetype:md"), ids("oldReport"))
        XCTAssertEqual(search("filetype:md path:/Applications"), ids("xcodeReport"))
        XCTAssertEqual(search("path:/Applications OR path:/Users/me/Archive"),
                       ids("applications", "xcode", "xcodeReport", "archive", "oldReport"))
        XCTAssertEqual(search("/Xcode.app OR invoice", matchPath: true),
                       ids("xcode", "xcodeReport", "invoice"))
    }

    func testLeadingBackslashMatchPathTermStaysATerm() {
        XCTAssertEqual(search(#"\Archive"#, matchPath: true), ids("archive", "oldReport"))
        XCTAssertEqual(search(#"report \Archive"#, matchPath: true), ids("oldReport"))
    }

    func testRegexWithLeadingSlashLiteral() {
        XCTAssertEqual(QueryEngine().search(
            Query(text: "/Archive/rep", matchPath: true, usesRegularExpression: true),
            in: store, componentIndex: index
        ), ids("oldReport"))
    }
}
