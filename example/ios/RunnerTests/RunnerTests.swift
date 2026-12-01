import Flutter
import Testing
import UIKit

@testable import flutter_rasp_attestation

struct RunnerTests {

  @Test func getPlatformVersionSucceeds() throws {
    let plugin = FlutterRaspAttestationPlugin()

    let result = try plugin.getPlatformVersion()
    #expect(result == "iOS " + UIDevice.current.systemVersion)
  }

}
