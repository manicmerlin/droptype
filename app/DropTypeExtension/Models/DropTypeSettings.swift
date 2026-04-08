import Foundation

struct DropTypeSettings: Codable {
  var selectedModelName: String = "large-v3-turbo"
  var defaultLanguage: String = "en"
  var exportCount: Int = 0
  var lastExportDate: Date?

  // Free tier limits
  static let freeExportsPerMonth = 3

  var canExport: Bool {
    // Reset monthly counter
    if let lastDate = lastExportDate,
       !Calendar.current.isDate(lastDate, equalTo: Date(), toGranularity: .month) {
      return true
    }
    return exportCount < Self.freeExportsPerMonth
  }

  mutating func recordExport() {
    if let lastDate = lastExportDate,
       !Calendar.current.isDate(lastDate, equalTo: Date(), toGranularity: .month) {
      exportCount = 0
    }
    exportCount += 1
    lastExportDate = Date()
  }
}
