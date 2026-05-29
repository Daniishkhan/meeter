import Foundation

@main
struct TestRunner {
    static func main() {
        var suite = TestSuite()

        MeetingLinkExtractorTests().run(&suite)
        MeetingFilterTests().run(&suite)
        NotificationSchedulePlannerTests().run(&suite)

        suite.finish()
    }
}

struct TestSuite {
    private var failures: [String] = []
    private var assertions = 0

    mutating func expectTrue(
        _ condition: @autoclosure () -> Bool,
        _ message: String = "Expected condition to be true",
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        assertions += 1
        if !condition() {
            recordFailure(message, file: file, line: line)
        }
    }

    mutating func expectNil<T>(
        _ value: @autoclosure () -> T?,
        _ message: String = "Expected value to be nil",
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        assertions += 1
        if value() != nil {
            recordFailure(message, file: file, line: line)
        }
    }

    mutating func expectEqual<T: Equatable>(
        _ actual: @autoclosure () -> T,
        _ expected: @autoclosure () -> T,
        _ message: String? = nil,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        assertions += 1
        let actualValue = actual()
        let expectedValue = expected()

        if actualValue != expectedValue {
            let resolvedMessage = message ?? "Expected \(actualValue) to equal \(expectedValue)"
            recordFailure(resolvedMessage, file: file, line: line)
        }
    }

    mutating func expectNotEqual<T: Equatable>(
        _ actual: @autoclosure () -> T,
        _ expected: @autoclosure () -> T,
        _ message: String? = nil,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        assertions += 1
        let actualValue = actual()
        let expectedValue = expected()

        if actualValue == expectedValue {
            let resolvedMessage = message ?? "Expected \(actualValue) not to equal \(expectedValue)"
            recordFailure(resolvedMessage, file: file, line: line)
        }
    }

    mutating func finish() -> Never {
        if failures.isEmpty {
            print("Passed \(assertions) assertions")
            exit(0)
        }

        failures.forEach { fputs("\($0)\n", stderr) }
        fputs("Failed \(failures.count) of \(assertions) assertions\n", stderr)
        exit(1)
    }

    private mutating func recordFailure(_ message: String, file: StaticString, line: UInt) {
        failures.append("\(file):\(line): \(message)")
    }
}
