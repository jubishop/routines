// Copyright Justin Bishop, 2027

import Foundation
import Testing

// Checks the settings that the .xcconfig files give the built Routines Dev app, which hosts these
// tests.
struct BuildSettingsTests {
  private let info = Bundle.main.infoDictionary ?? [:]

  @Test func buildsTheDevVariant() throws {
    #expect(Bundle.main.bundleIdentifier == "com.artisanalsoftware.Routines.dev")
    #expect(info["CFBundleDisplayName"] as? String == "Routines Dev")
    #expect(info["RoutinesVariant"] as? String == "dev")
    #expect(info["ITSAppUsesNonExemptEncryption"] as? Bool == false)
    let commit = try #require(info["GitCommit"] as? String)
    #expect(commit.wholeMatch(of: /[0-9a-f]{40}/) != nil)
    let icons = info["CFBundleIcons"] as? [String: Any]
    let primaryIcon = icons?["CFBundlePrimaryIcon"] as? [String: Any]
    #expect(primaryIcon?["CFBundleIconName"] as? String == "DevAppIcon")
  }

  @Test func runsOnlyOnIPhone() {
    #expect(info["MinimumOSVersion"] as? String == "27.0")
    #expect(info["UIDeviceFamily"] as? [Int] == [1])
    #expect(
      info["UISupportedInterfaceOrientations"] as? [String] == [
        "UIInterfaceOrientationPortrait", "UIInterfaceOrientationLandscapeLeft",
        "UIInterfaceOrientationLandscapeRight",
      ]
    )
  }
}
