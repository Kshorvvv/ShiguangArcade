// Build with GameChannel.swift and Journey.swift, without the app's entry point.
import Foundation
import WebKit

let z4 = URL(string: "https://www.4399.com/flash/zmhj.htm?g=4")!
func allowed(_ url: URL) -> Bool { url == z4 }
final class NoRedirection: NSObject, URLSessionTaskDelegate {}
@main struct Tests {
  @MainActor static func main() {
    func check(_ domain: String, _ ports: String, _ wanted: Bool) {
      let doc = Data(
        "<cross-domain-policy><allow-access-from domain=\"\(domain)\" to-ports=\"\(ports)\"/></cross-domain-policy>"
          .utf8)
      precondition(GameChannel.grantsAccess(doc, port: 3011) == wanted)
    }
    check("*", "*", true)
    check("*.4399.com", "3010-3011", true)
    check("sda.4399.com", "3011", true)
    check("wrong.example", "*", false)
    check("*.4399.com", "80,3012-3022", false)
    check("*", "", false)
    let bad = Data(
      "<!DOCTYPE bad [<!ENTITY z 'anything'>]><cross-domain-policy><allow-access-from domain=\"*\" to-ports=\"*\"/></cross-domain-policy>"
        .utf8)
    precondition(!GameChannel.grantsAccess(bad, port: 3011) && !Journey.permitted(bad))
    print("Flash policy tests passed")
  }
}
