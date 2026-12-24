import AppKit
import UniformTypeIdentifiers
import WebKit

let res = Bundle.main.resourceURL!
func source(_ name: String) -> String {
  try! String(contentsOf: res.appendingPathComponent(name), encoding: .utf8)
}
func allowed(_ url: URL) -> Bool {
  guard url.scheme?.lowercased() == "https", let host = url.host?.lowercased(), url.user == nil,
    url.password == nil, url.port == nil || url.port == 443
  else { return false }
  return host == "4399.com" || host.hasSuffix(".4399.com")
}

final class Assets: NSObject, WKURLSchemeHandler {
  var movie: Data?
  func webView(_ webView: WKWebView, start task: WKURLSchemeTask) {
    guard let url = task.request.url else { return }
    let path = url.path
    var data: Data?
    var mime = "text/html; charset=utf-8"
    var cors = false
    if url.host == "engine", path.hasSuffix(".wasm") || path == "/ruffle.js",
      !path.dropFirst().contains("/"), !path.contains("..")
    {
      data = try? Data(
        contentsOf: res.appendingPathComponent("engine/" + url.lastPathComponent),
        options: .mappedIfSafe)
      mime = path.hasSuffix(".wasm") ? "application/wasm" : "text/javascript"
      cors = true
    } else if url.host == "home"
      && [
        "/index.html", "/keys.html", "/local.html", "/scene.svg", "/home.js", "/home.css",
        "/local.js",
      ].contains(path)
    {
      data = try? Data(contentsOf: res.appendingPathComponent("home" + path))
      if path.hasSuffix(".js") { mime = "text/javascript; charset=utf-8" }
      if path.hasSuffix(".css") { mime = "text/css; charset=utf-8" }
      if path.hasSuffix(".svg") { mime = "image/svg+xml" }
    } else if url.host == "home", path == "/opened.swf", webView.url?.host == "home",
      webView.url?.path == "/local.html"
    {
      data = movie
      mime = "application/octet-stream"
    }
    guard let data = data else {
      task.didFailWithError(URLError(.fileDoesNotExist))
      return
    }
    var headers = [
      "Content-Type": mime, "Content-Length": "\(data.count)", "Cache-Control": "no-store",
      "X-Content-Type-Options": "nosniff",
    ]
    if cors { headers["Access-Control-Allow-Origin"] = "*" }
    let rep = HTTPURLResponse(
      url: url, statusCode: 200, httpVersion: "HTTP/1.1", headerFields: headers)!
    task.didReceive(rep)
    task.didReceive(data)
    task.didFinish()
  }
  func webView(_ webView: WKWebView, stop task: WKURLSchemeTask) {}
}
// The local player can request only its own bundled WebAssembly assets.
final class Bytecode: NSObject, WKScriptMessageHandlerWithReply {
  var cache: [String: String] = [:]
  func userContentController(
    _ userContentController: WKUserContentController, didReceive m: WKScriptMessage,
    replyHandler reply: @escaping (Any?, String?) -> Void
  ) {
    guard let name = m.body as? String,
      name.range(of: "^ruffle_web[-a-z0-9_]*\\.[A-Z0-9]+\\.wasm$", options: .regularExpression)
        != nil
    else {
      reply(nil, "Unknown module")
      return
    }
    if cache[name] == nil {
      cache[name] =
        (try? Data(contentsOf: res.appendingPathComponent("engine/" + name), options: .mappedIfSafe))?
        .base64EncodedString()
    }
    reply(cache[name], cache[name] == nil ? "Ruffle unavailable" : nil)
  }
}
// Legacy Flash game media are published by the separate 4399 resource host.
// Only the real referring origin is sent. No cookies, credentials, redirects or arbitrary hosts.
final class NoRedirection: NSObject, URLSessionTaskDelegate {
  func urlSession(
    _ session: URLSession, task: URLSessionTask,
    willPerformHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest,
    completionHandler: @escaping (URLRequest?) -> Void
  ) { completionHandler(nil) }
}
@MainActor final class Media: NSObject, WKScriptMessageHandlerWithReply {
  let session: URLSession
  var approved = false
  var pending = 0
  override init() {
    let c = URLSessionConfiguration.ephemeral
    c.httpCookieStorage = nil
    c.urlCredentialStorage = nil
    c.urlCache = nil
    c.httpShouldSetCookies = false
    c.timeoutIntervalForRequest = 45
    session = URLSession(configuration: c, delegate: NoRedirection(), delegateQueue: nil)
  }
  static func admissible(_ u: URL) -> Bool {
    guard allowed(u), u.host == "sda.4399.com", u.absoluteString.count < 1000,
      u.absoluteString.hasPrefix("https://sda.4399.com/4399swf/upload_swf/"),
      !u.path.contains(".."), !u.absoluteString.contains("%"), u.fragment == nil,
      u.path.range(
        of: "^/4399swf/upload_swf/[a-zA-Z0-9._/-]+[.](swf|png|jpg|mp3|bin|xml)$",
        options: [.regularExpression, .caseInsensitive]) != nil
    else { return false }
    return true
  }
  func userContentController(
    _ c: WKUserContentController, didReceive m: WKScriptMessage,
    replyHandler reply: @escaping (Any?, String?) -> Void
  ) {
    let origin = m.frameInfo.securityOrigin
    guard origin.protocol == "https", origin.host == "www.4399.com", m.frameInfo.isMainFrame,
      let page = m.webView?.url, allowed(page), page.path.hasPrefix("/flash/"),
      let str = m.body as? String, let u = URL(string: str), Self.admissible(u), pending < 12
    else {
      reply(nil, "Unavailable")
      return
    }
    pending += 1
    Task { @MainActor in
      defer { pending -= 1 }
      do {
        if !approved {
          let (doc, r) = try await session.data(
            from: URL(string: "https://sda.4399.com/crossdomain.xml")!)
          guard (r as? HTTPURLResponse)?.statusCode == 200, doc.count < 20000,
            let xml = try? XMLDocument(data: doc, options: .nodeLoadExternalEntitiesNever),
            xml.rootElement()?.name == "cross-domain-policy", xml.dtd == nil,
            xml.rootElement()?.elements(forName: "allow-access-from").contains(where: {
              $0.attribute(forName: "domain")?.stringValue == "*.4399.com"
            }) == true
          else {
            reply(nil, "Flash domain not allowed")
            return
          }
          approved = true
        }
        var assetRequest = URLRequest(url: u)
        assetRequest.setValue(
          origin.protocol + "://" + origin.host + "/", forHTTPHeaderField: "Referer")
        let (data, r) = try await session.data(for: assetRequest)
        guard let resp = r as? HTTPURLResponse, resp.statusCode == 200, r.url == u,
          data.count < 80 * 1024 * 1024, !data.isEmpty
        else {
          reply(nil, "Resource unavailable")
          return
        }
        #if QA
          print("Static media", u.lastPathComponent, data.count)
          fflush(stdout)
        #endif
        let encoded = await Task.detached { data.base64EncodedString() }.value
        reply(encoded, nil)
      } catch { reply(nil, "Network error") }
    }
  }
}

let startURL = URL(string: "arcade://home/index.html")!
let keyURL = URL(string: "arcade://home/keys.html")!
let localURL = URL(string: "arcade://home/local.html")!
let z4 = URL(string: "https://www.4399.com/flash/zmhj.htm?g=4")!
@MainActor
class Arcade: NSObject, NSApplicationDelegate, WKNavigationDelegate, WKUIDelegate,
  WKScriptMessageHandler
{
  let assets = Assets()
  let chrome = Chrome()
  let channel = GameChannel()
  var web: WKWebView!
  var window: NSWindow!
  func makeWeb() -> WKWebView {
    let c = WKWebViewConfiguration()
    c.setURLSchemeHandler(assets, forURLScheme: "arcade")
    c.websiteDataStore = .default()
    c.mediaTypesRequiringUserActionForPlayback = []
    c.preferences.javaScriptCanOpenWindowsAutomatically = false
    c.preferences.isElementFullscreenEnabled = true
    let cc = c.userContentController
    cc.add(self, name: "library")
    cc.addScriptMessageHandler(channel, contentWorld: .page, name: "gameChannel")
    cc.addScriptMessageHandler(Journey(), contentWorld: .page, name: "journey")
    cc.addScriptMessageHandler(Bytecode(), contentWorld: .page, name: "wasm")
    cc.addScriptMessageHandler(Media(), contentWorld: .page, name: "media")
    // Ruffle 0.8.0. Warm the ordinary module before the first SWF on the portal.
    let engine = source("engine/ruffle.js")
      .replacingOccurrences(of: "new WebSocket(E(A,e))", with: "gameSocket(E(A,e))")
      .replacingOccurrences(of: "new WebSocket(B(A,e))", with: "gameSocket(B(A,e))")
      .replacingOccurrences(
        of: "Yj.installRuffle(\"local\");",
        with:
          "Yj.installRuffle(\"local\"); if (window===top && location.protocol==='https:' && location.hostname==='www.4399.com' && location.pathname.startsWith('/flash/')){X6=Wd(); X6.catch(()=>{X6=null});}"
      )
      .replacingOccurrences(of: "let d=await fetch(c);", with: "let d=await localRuffleWasm(c);")
      .replacingOccurrences(of: "return A.fetch(e)", with: "return getFlashAsset(A,e)")
      .replacingOccurrences(of: "let j=a(A).fetch(a(e))", with: "let j=getFlashAsset(a(A),a(e))")
    #if QA
      c.websiteDataStore = .nonPersistent()
      cc.add(self, name: "test")
      cc.addUserScript(
        WKUserScript(
          source: source("report.js"), injectionTime: .atDocumentStart, forMainFrameOnly: false))
    #endif
    cc.addUserScript(
      WKUserScript(
        source: source("engine.js").replacingOccurrences(
          of: "/*CHANNEL*/", with: source("channel.js")
        ).replacingOccurrences(
          of: "/*ENGINE*/",
          with: "if(journeyFrame){\n" + source("engine/journey.js") + "\n} else {\n" + engine
            + "\n}\n"),
        injectionTime: .atDocumentStart, forMainFrameOnly: false))
    let w = WKWebView(frame: .zero, configuration: c)
    w.navigationDelegate = self
    w.uiDelegate = self
    w.underPageBackgroundColor = NSColor(srgbRed: 0.045, green: 0.07, blue: 0.12, alpha: 1)
    return w
  }
  func webView(
    _ w: WKWebView, decidePolicyFor a: WKNavigationAction,
    decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
  ) {
    guard let url = a.request.url, !a.shouldPerformDownload else {
      decisionHandler(.cancel)
      return
    }
    if a.targetFrame?.isMainFrame == false {
      decisionHandler(
        ["about", "https", "blob", "data"].contains(url.scheme ?? "") ? .allow : .cancel)
      return
    }
    if allowed(url)
      || ([startURL, keyURL, localURL].contains(url)
        && (a.sourceFrame.request.url?.scheme != "https" || a.navigationType == .backForward
          || a.navigationType == .other))
    {
      decisionHandler(.allow)
      return
    }
    if a.navigationType == .linkActivated { say("仅限 4399 的 HTTPS 页面，已保留当前游戏") }
    decisionHandler(.cancel)
  }
  func webView(
    _ w: WKWebView, createWebViewWith c: WKWebViewConfiguration, for a: WKNavigationAction,
    windowFeatures: WKWindowFeatures
  ) -> WKWebView? {
    if let u = a.request.url, allowed(u), a.navigationType == .linkActivated { w.load(a.request) }
    return nil
  }
  func userContentController(_ c: WKUserContentController, didReceive message: WKScriptMessage) {
    #if QA
      if message.name == "test", let line = message.body as? String {
        print(line)
        fflush(stdout)
        return
      }
    #endif
    guard message.name == "library" else { return }
    if !message.frameInfo.isMainFrame {
      guard Journey.isGame(message) else { return }
      switch message.body as? String {
      case "preparing": say("拾光 1.3　·　正在连接四代，黑底画面通常会停留十几秒", 7)
      case "manifestError": say("四代启动配置没能读到。还在黑底画面时可按 ⌘R 重试。", 0)
      case "stalled": say("四代的后续资源还没开始加载。如果仍停在黑底，请按 ⌘R 重试。", 0)
      case "resumed": say("四代已恢复加载", 2)
      default: break
      }
      return
    }
    if message.frameInfo.request.url == startURL, web.url == startURL,
      message.body as? String == "open"
    {
      chooseFile()
    }
    if message.frameInfo.securityOrigin.host == "www.4399.com", message.body as? String == "retry" {
      say("官网没等到播放器，按 ⌘R 重试。登录或游玩中请先保留进度。", 6.0)
    }
  }
  func applicationDidFinishLaunching(_ n: Notification) {
    window = GameWindow(
      contentRect: NSRect(x: 0, y: 0, width: 1120, height: 748),
      styleMask: [.titled, .resizable, .closable, .miniaturizable], backing: .buffered, defer: false
    )
    window.center()
    web = makeWeb()
    setupChrome()
    window.initialFirstResponder = web
    window.makeKeyAndOrderFront(nil)
    window.makeFirstResponder(web)
    #if QA
      window.title = "Arcade QA"
      let args = CommandLine.arguments
      if args.contains("--home-preview") {
        chrome.list = []
        go(startURL)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) {
          guard self.web.url == startURL else { return }
          let cfg = WKSnapshotConfiguration()
          cfg.snapshotWidth = 620
          self.web.takeSnapshot(with: cfg) { image, _ in
            if let tiff = image?.tiffRepresentation, let rep = NSBitmapImageRep(data: tiff),
              let data = rep.representation(using: .png, properties: [:])
            {
              try? data.write(to: URL(fileURLWithPath: "Build/home-preview.png"))
            }
            NSApp.terminate(nil)
          }
        }
      } else if args.count > 1 && args[1].hasSuffix(".swf") {
        openMovie(URL(fileURLWithPath: args[1]))
      } else {
        go(args.count > 1 ? URL(string: args[1])! : startURL)
      }
      if args.count > 1 {
        if args.contains("--series") {
          for i in 1...3 {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(i) * 6.0) {
              print("Trial", i + 1)
              self.web.reload()
            }
          }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + (args.contains("--series") ? 24 : 38)) {
          NSApp.terminate(nil)
        }
      }
    #else
      web.load(URLRequest(url: CommandLine.arguments.contains("--journey-four") ? z4 : startURL))
      NSApp.activate(ignoringOtherApps: true)
    #endif
  }
  func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}
let app = NSApplication.shared
let delegate = MainActor.assumeIsolated { Arcade() }
app.setActivationPolicy(.regular)
app.delegate = delegate
app.run()
