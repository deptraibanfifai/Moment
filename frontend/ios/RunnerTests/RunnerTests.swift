import Foundation
import Testing

struct RunnerTests {
    @Test func appIdentifier() {
        #expect(Bundle.main.bundleIdentifier == "com.nguyenminhhieu.moment")
    }
}
