import Cocoa
import SwiftUI

// FCP Workflow Extension entry point
// Conforms to the Professional Video Applications Workflow Extension protocol

@MainActor
class ExtensionProvider: NSObject {

  // The SwiftUI view wrapped for AppKit presentation
  lazy var extensionViewController: NSViewController = {
    let hostingController = NSHostingController(rootView: MainExtensionView())
    hostingController.view.frame = NSRect(x: 0, y: 0, width: 360, height: 640)
    return hostingController
  }()
}

// MARK: - FCP Workflow Extension Protocol

// NOTE: When building with the FCP Workflow Extension SDK,
// uncomment and conform to the actual protocol:
//
// extension ExtensionProvider: FCPXWorkflowExtension {
//
//   func extensionViewController() -> NSViewController {
//     return extensionViewController
//   }
//
//   func proApplication(
//     _ application: ProApplication,
//     didOpenDocument document: ProDocument
//   ) {
//     // Called when a document is opened in FCP
//   }
//
//   func proApplication(
//     _ application: ProApplication,
//     didCloseDocument document: ProDocument
//   ) {
//     // Called when a document is closed in FCP
//   }
// }
