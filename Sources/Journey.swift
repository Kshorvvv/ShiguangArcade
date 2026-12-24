import Foundation
import WebKit

// Ruffle uses ordinary web fetch for the game APIs. This separate reader only serves
// two public, immutable-in-scope resources, never account requests or arbitrary URLs.
@MainActor
final class Journey: NSObject, WKScriptMessageHandlerWithReply {
  struct Resource {
    let host: String
    let path: String
    let limit: Int
    var root: String { "https://" + host }
  }
  private static let manifest = Resource(
    host: "stat.api.4399.com", path: "/flash_ctrl_version.xml", limit: 48 * 1024)
  private static let panel = Resource(
    host: "cdn.comment.4399pk.com", path: "/control/open4399tools_AS3.swf?20230725",
    limit: 256 * 1024)
  private let session: URLSession
  private var pending = Set<String>()
  private var cached: [String: (Date, String)] = [:]
  override init() {
    let conf = URLSessionConfiguration.ephemeral
    conf.httpCookieStorage = nil
    conf.urlCredentialStorage = nil
    conf.urlCache = nil
    conf.httpShouldSetCookies = false
    conf.timeoutIntervalForRequest = 6
    conf.timeoutIntervalForResource = 9
    session = URLSession(configuration: conf, delegate: NoRedirection(), delegateQueue: nil)
  }

  static func isGame(_ message: WKScriptMessage) -> Bool {
    let frame = message.frameInfo
    guard message.webView?.url == z4, !frame.isMainFrame,
      frame.securityOrigin.protocol == "https", frame.securityOrigin.host == "sda.4399.com",
      let u = frame.request.url, allowed(u), u.host == "sda.4399.com"
    else { return false }
    return u.path.range(
      of: #"^/4399swf/upload_swf/ftp15/csya/20150127/1/v[0-9]+[a-zA-Z0-9_-]*[.]htm[l]?$"#,
      options: .regularExpression) != nil
  }
  static func permitted(_ data: Data) -> Bool {
    // Permit the known declaration only, without resolving any remote DTD or entity.
    guard data.count <= 20_000, let text = String(data: data, encoding: .utf8) else { return false }
    let xml = text.replacingOccurrences(
      of:
        "<!DOCTYPE cross-domain-policy SYSTEM 'http://www.macromedia.com/xml/dtds/cross-domain-policy.dtd'>",
      with: "")
    guard !xml.contains("<!DOCTYPE"), !xml.contains("<!ENTITY"),
      let doc = try? XMLDocument(xmlString: xml, options: .nodeLoadExternalEntitiesNever),
      doc.dtd == nil, let root = doc.rootElement(), root.name == "cross-domain-policy",
      !root.elements(forName: "site-control").contains(where: {
        $0.attribute(forName: "permitted-cross-domain-policies")?.stringValue == "none"
      })
    else { return false }
    return root.elements(forName: "allow-access-from").contains {
      ["*.4399.com", "sda.4399.com", "*"].contains(
        $0.attribute(forName: "domain")?.stringValue ?? "")
    }
  }

  private func read(_ url: URL, maxLength: Int) async throws -> Data {
    var request = URLRequest(url: url)
    request.setValue("https://sda.4399.com/", forHTTPHeaderField: "Referer")
    let (stream, response) = try await session.bytes(for: request)
    guard let http = response as? HTTPURLResponse, http.statusCode == 200, response.url == url,
      response.expectedContentLength <= Int64(maxLength)
    else {
      stream.task.cancel()
      throw URLError(.badServerResponse)
    }
    var data = Data()
    for try await byte in stream {
      guard data.count < maxLength else {
        stream.task.cancel()
        throw URLError(.dataLengthExceedsMaximum)
      }
      data.append(byte)
    }
    guard !data.isEmpty else { throw URLError(.zeroByteResource) }
    return data
  }
  func userContentController(
    _ c: WKUserContentController, didReceive message: WKScriptMessage,
    replyHandler reply: @escaping (Any?, String?) -> Void
  ) {
    guard Self.isGame(message), let key = message.body as? String,
      ["manifest", "panel"].contains(key)
    else {
      reply(nil, "Unavailable")
      return
    }
    if let (date, value) = cached[key], Date().timeIntervalSince(date) < 60 {
      reply(value, nil)
      return
    }
    guard pending.insert(key).inserted else {
      reply(nil, "Pending")
      return
    }
    let asset = key == "manifest" ? Self.manifest : Self.panel
    Task { @MainActor in
      defer { pending.remove(key) }
      do {
        let policy = try await read(
          URL(string: asset.root + "/crossdomain.xml")!, maxLength: 20_000)
        guard Self.permitted(policy) else {
          reply(nil, "Policy")
          return
        }
        let data = try await read(URL(string: asset.root + asset.path)!, maxLength: asset.limit)
        if key == "manifest" {
          guard let xml = String(data: data, encoding: .utf8), !xml.contains("<!DOCTYPE"),
            !xml.contains("<!ENTITY"),
            let doc = try? XMLDocument(xmlString: xml, options: .nodeLoadExternalEntitiesNever),
            doc.rootElement()?.name == "resInfos"
          else {
            reply(nil, "Invalid configuration")
            return
          }
        } else {
          guard ["FWS", "CWS", "ZWS"].contains(String(decoding: data.prefix(3), as: UTF8.self))
          else {
            reply(nil, "Invalid control")
            return
          }
        }
        let value = data.base64EncodedString()
        cached[key] = (Date(), value)
        reply(value, nil)
      } catch { reply(nil, "Unavailable") }
    }
  }
}
