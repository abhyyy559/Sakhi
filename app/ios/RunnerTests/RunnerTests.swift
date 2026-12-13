import Foundation
import XCTest

final class RunnerTests: XCTestCase {
  func testPrivateDirectoriesAreMarkedForBackupExclusionOnLaunch() throws {
    let directories: [FileManager.SearchPathDirectory] = [.documentDirectory, .libraryDirectory]
    for directory in directories {
      let url = try FileManager.default.url(
        for: directory, in: .userDomainMask, appropriateFor: nil, create: false)
      let values = try url.resourceValues(forKeys: [.isExcludedFromBackupKey])
      XCTAssertEqual(values.isExcludedFromBackup, true, url.lastPathComponent)
    }
  }
}
