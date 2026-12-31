import XCTest
@testable import QiemanDashboard

final class ContractFixtureTests: XCTestCase {
    func testPostSnapshotFixtureMatchesSwiftNormalizer() throws {
        let raw = try loadJSONFixture(named: "post-snapshot.json")
        let fixtureURL = try fixtureURL(named: "post-snapshot", extension: "json")

        let payload = NativeSnapshotStore().snapshot(
            from: raw,
            fileURL: fixtureURL,
            createdAt: "2026-06-12 12:00:00",
            includeRecords: true
        )

        XCTAssertEqual(payload.snapshotType, "posts")
        XCTAssertEqual(payload.mode, "group-manager")
        XCTAssertEqual(payload.title, "ETF拯救世界")
        XCTAssertEqual(payload.subtitle, "长赢指数投资计划")
        XCTAssertEqual(payload.count, 2)
        XCTAssertEqual(payload.records.first?.postId, 9001)
        XCTAssertEqual(payload.records.first?.title, "本周调仓说明")
        XCTAssertEqual(payload.stats?.count, 2)
    }

    func testGatedManagerPostKeepsBodyInsteadOfUserLabel() throws {
        // 且慢 2026-12 起对主理人发言按持仓鉴权：canView=false 时小组帖子流把 content.contents 剥空，
        // 正文/标题会退化为用户标签（线上表现：详情页只剩「长赢指数投资计划主理人」）。
        // 锁定：用户主页接口形状的 item 经 parsePostItem → 快照后，正文来自 contents[].detail。
        let item: [String: Any] = [
            "id": 103489,
            "userName": "ETF拯救世界",
            "userLabel": "长赢指数投资计划主理人",
            "brokerUserId": "793413",
            "createdAt": "2026-12-31T10:39:23",
            "title": "",
            "canView": false,
            "canViewReason": "POST_PERMISSION",
            "content": [
                "title": "",
                "intro": "未来投资黄金的时候，最主要要考虑的问题。",
                "contents": [
                    ["contentType": 1, "detail": "未来投资黄金的时候，最主要要考虑的问题。"],
                    ["contentType": 1, "detail": "第一，黄金没有任何现金流产生。"],
                ],
            ],
            "likeNum": 1069,
            "commentNum": 0,
            "collectionCount": 0,
        ]
        let body = "未来投资黄金的时候，最主要要考虑的问题。\n\n第一，黄金没有任何现金流产生。"

        let post = QiemanNativeClient().parsePostItem(item, defaultGroup: nil)
        let payload = NativeSnapshotStore().snapshot(
            from: ["posts": [post]],
            fileURL: URL(fileURLWithPath: "/tmp/gated-post.json"),
            createdAt: "2026-12-31 14:00:00",
            includeRecords: true
        )
        let record = try XCTUnwrap(payload.records.first)

        XCTAssertEqual(record.contentText, body)
        XCTAssertEqual(record.intro, "未来投资黄金的时候，最主要要考虑的问题。")
        XCTAssertEqual(record.bodyText, body)
        XCTAssertEqual(record.titleText, "未来投资黄金的时候，最主要要考虑的问题。")
        XCTAssertNotEqual(record.bodyText, record.userLabel)
        XCTAssertNotEqual(record.titleText, record.userName)
    }

    private func loadJSONFixture(named name: String) throws -> Any {
        let url = try fixtureURL(named: URL(fileURLWithPath: name).deletingPathExtension().lastPathComponent, extension: "json")
        let data = try Data(contentsOf: url)
        return try JSONSerialization.jsonObject(with: data)
    }

    private func fixtureURL(named name: String, extension fileExtension: String) throws -> URL {
        try XCTUnwrap(Bundle.module.url(forResource: name, withExtension: fileExtension, subdirectory: "Fixtures"))
    }
}
