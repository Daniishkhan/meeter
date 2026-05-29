import Foundation
import MeeterCore

struct MeetingLinkExtractorTests {
    func run(_ suite: inout TestSuite) {
        testExplicitURLWins(&suite)
        testExtractsCommonMeetingURLFromLocation(&suite)
        testPrefersMeetingURLOverGenericURLInNotes(&suite)
        testReturnsNilWhenNoURLExists(&suite)
    }

    func testExplicitURLWins() {
        var suite = TestSuite()
        testExplicitURLWins(&suite)
        suite.finish()
    }

    private func testExplicitURLWins(_ suite: inout TestSuite) {
        let explicitURL = URL(string: "https://example.com/event")!
        let location = "Join https://meet.google.com/abc-defg-hij"

        let result = MeetingLinkExtractor.extract(
            explicitURL: explicitURL,
            location: location,
            notes: nil
        )

        suite.expectEqual(result, explicitURL)
    }

    private func testExtractsCommonMeetingURLFromLocation(_ suite: inout TestSuite) {
        let result = MeetingLinkExtractor.extract(
            explicitURL: nil,
            location: "Zoom: https://us02web.zoom.us/j/123456789?pwd=abc.",
            notes: nil
        )

        suite.expectEqual(result?.absoluteString, "https://us02web.zoom.us/j/123456789?pwd=abc")
    }

    private func testPrefersMeetingURLOverGenericURLInNotes(_ suite: inout TestSuite) {
        let notes = """
        Agenda: https://example.com/doc
        Join: https://teams.microsoft.com/l/meetup-join/abc
        """

        let result = MeetingLinkExtractor.extract(
            explicitURL: nil,
            location: nil,
            notes: notes
        )

        suite.expectEqual(result?.host, "teams.microsoft.com")
    }

    private func testReturnsNilWhenNoURLExists(_ suite: inout TestSuite) {
        let result = MeetingLinkExtractor.extract(
            explicitURL: nil,
            location: "Conference room 2",
            notes: "Bring notes"
        )

        suite.expectNil(result)
    }
}
