import AppKit
import UniformTypeIdentifiers
import WebKit

final class GameWindow: NSWindow {
  var keypad = false
  weak var game: WKWebView?
  var held: [UInt16: UInt16] = [:]
  static let numbers: [UInt16: UInt16] = [
    29: 82, 18: 83, 19: 84, 20: 85, 21: 86, 23: 87, 22: 88, 26: 89, 28: 91, 25: 92,
  ]
  override func sendEvent(_ e: NSEvent) {
    if e.type == .keyDown || e.type == .keyUp, let v = firstResponder as? NSView, let g = game,
      v === g || v.isDescendant(of: g), let target = Self.numbers[e.keyCode]
    {
      let should =
        e.type == .keyDown
        ? (keypad && e.modifierFlags.intersection([.command, .control, .option, .shift]).isEmpty)
        : held[e.keyCode] != nil
      if e.type == .keyUp { held[e.keyCode] = nil }
      if should,
        let key = NSEvent.keyEvent(
          with: e.type, location: e.locationInWindow,
          modifierFlags: e.modifierFlags.union(.numericPad), timestamp: e.timestamp,
          windowNumber: e.windowNumber, context: nil, characters: e.characters ?? "",
          charactersIgnoringModifiers: e.charactersIgnoringModifiers ?? "", isARepeat: e.isARepeat,
          keyCode: target)
      {
        if e.type == .keyDown { held[e.keyCode] = target }
        super.sendEvent(key)
        return
      }
    }
    super.sendEvent(e)
  }
}
final class URLBar: NSTextField {
  override func becomeFirstResponder() -> Bool {
    let ok = super.becomeFirstResponder()
    if ok && !stringValue.hasPrefix("https://") { stringValue = "" }
    return ok
  }
}
@MainActor final class Chrome {
  let bar = URLBar()
  let root = NSView()
  let buttons = NSStackView()
  var items: [String: NSButton] = [:]
  let note = NSTextField(labelWithString: "")
  let progress = NSView()
  var toastID = 0
  var resizeTask: DispatchWorkItem?
  var fit = false
  var panel: NSOpenPanel?
  var movieName = ""
  var observations: [NSKeyValueObservation] = []
  var list: [[String: String]] =
    UserDefaults.standard.array(forKey: "bookmarks") as? [[String: String]] ?? []
}
extension Arcade: NSWindowDelegate, NSTextFieldDelegate {
  func setupChrome() {
    let cc = chrome
    let bar = cc.bar
    let stack = cc.buttons
    let root = cc.root
    window.title = "拾光游戏窗 1.3"
    window.titleVisibility = .hidden
    window.styleMask.insert(.fullSizeContentView)
    window.titlebarAppearsTransparent = true
    window.backgroundColor = NSColor(srgbRed: 0.068, green: 0.098, blue: 0.156, alpha: 1)
    window.appearance = NSAppearance(named: .darkAqua)
    window.contentMinSize = NSSize(width: 810, height: 600)
    window.collectionBehavior.insert(.fullScreenPrimary)
    window.isMovableByWindowBackground = true
    window.delegate = self
    (window as? GameWindow)?.game = web
    window.contentView = root
    stack.orientation = .horizontal
    stack.alignment = .centerY
    stack.spacing = 6
    func button(_ id: String, _ symbol: String, _ help: String, _ action: Selector) {
      let b = NSButton(
        image: NSImage(systemSymbolName: symbol, accessibilityDescription: help)!, target: self,
        action: action)
      b.isBordered = false
      b.bezelStyle = .toolbar
      b.imageScaling = .scaleProportionallyDown
      b.toolTip = help
      b.setAccessibilityLabel(help)
      b.contentTintColor = .init(white: 0.88, alpha: 1)
      b.widthAnchor.constraint(equalToConstant: 31).isActive = true
      b.heightAnchor.constraint(equalToConstant: 30).isActive = true
      cc.items[id] = b
      stack.addArrangedSubview(b)
    }
    button("home", "house", "游戏首页　⌘⇧H", #selector(home))
    button("back", "chevron.left", "返回　⌘[", #selector(back))
    button("forward", "chevron.right", "前进　⌘]", #selector(forward))
    button("reload", "arrow.clockwise", "刷新　⌘R", #selector(reloadPage))
    bar.placeholderString = "输入 4399 游戏网址或编号"
    bar.bezelStyle = .roundedBezel
    bar.focusRingType = .none
    bar.font = .systemFont(ofSize: 13, weight: .medium)
    bar.alignment = .center
    bar.cell?.usesSingleLineMode = true
    bar.cell?.lineBreakMode = .byTruncatingTail
    bar.target = self
    bar.action = #selector(enter)
    bar.delegate = self
    (bar.cell as? NSTextFieldCell)?.sendsActionOnEndEditing = false
    bar.setAccessibilityLabel("4399 网址或游戏编号")
    bar.setContentHuggingPriority(.defaultLow, for: .horizontal)
    bar.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
    stack.addArrangedSubview(bar)
    button("star", "star", "收藏游戏　⌘D", #selector(star))
    button("keys", "keyboard", "数字排模拟小键盘　⌘2", #selector(toggleKeys))
    button("fit", "viewfinder", "适配游戏画面　⌘0", #selector(fitPage))
    button("fullscreen", "arrow.up.left.and.arrow.down.right", "全屏　⌃⌘F", #selector(fullScreen))
    let note = cc.note
    note.font = .systemFont(ofSize: 14, weight: .medium)
    note.textColor = .white
    note.alignment = .center
    note.wantsLayer = true
    note.layer?.backgroundColor =
      NSColor(srgbRed: 0.14, green: 0.21, blue: 0.33, alpha: 0.98).cgColor
    note.layer?.cornerRadius = 9
    note.isHidden = true
    for a in [stack, web!, note] {
      a.translatesAutoresizingMaskIntoConstraints = false
      root.addSubview(a)
    }
    NSLayoutConstraint.activate([
      stack.leadingAnchor.constraint(equalTo: root.leadingAnchor, constant: 98),
      stack.trailingAnchor.constraint(equalTo: root.trailingAnchor, constant: -13),
      stack.topAnchor.constraint(equalTo: root.topAnchor, constant: 0),
      stack.heightAnchor.constraint(equalToConstant: 48),
      web.topAnchor.constraint(equalTo: stack.bottomAnchor),
      web.bottomAnchor.constraint(equalTo: root.bottomAnchor),
      web.leadingAnchor.constraint(equalTo: root.leadingAnchor),
      web.trailingAnchor.constraint(equalTo: root.trailingAnchor),
      note.centerXAnchor.constraint(equalTo: root.centerXAnchor),
      note.bottomAnchor.constraint(equalTo: root.bottomAnchor, constant: -30),
      note.heightAnchor.constraint(equalToConstant: 32),
    ])
    cc.observations = [
      web.observe(\.url, options: [.new]) { [weak self] _, _ in
        DispatchQueue.main.async { self?.sync() }
      },
      web.observe(\.isLoading, options: [.new]) { [weak self] _, _ in
        DispatchQueue.main.async { self?.sync() }
      },
    ]
    let progress = cc.progress
    progress.wantsLayer = true
    progress.layer?.backgroundColor = NSColor(srgbRed: 1, green: 0.78, blue: 0.51, alpha: 1).cgColor
    root.addSubview(progress)
    cc.observations.append(
      web.observe(\.estimatedProgress, options: [.new]) { [weak self] _, _ in
        DispatchQueue.main.async {
          guard let self = self else { return }
          let p = self.web.estimatedProgress
          self.chrome.progress.isHidden = p >= 1 || !self.web.isLoading
          self.chrome.progress.frame = NSRect(
            x: 0, y: self.web.frame.maxY, width: self.web.bounds.width * p, height: 2)
        }
      })
    installMenus()
  }
  func say(_ s: String, _ delay: Double = 2.5) {
    let c = chrome
    c.toastID += 1
    let tag = c.toastID
    c.note.stringValue = "    " + s + "    "
    c.note.isHidden = false
    guard delay > 0 else { return }
    DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
      if c.toastID == tag { c.note.isHidden = true }
    }
  }
  func installMenus() {
    let main = NSMenu()
    func section(_ name: String) -> NSMenu {
      let m = NSMenu(title: name)
      let item = NSMenuItem()
      item.submenu = m
      main.addItem(item)
      return m
    }
    func entry(
      _ m: NSMenu, _ title: String, _ act: Selector, _ key: String, _ target: AnyObject? = nil,
      _ flags: NSEvent.ModifierFlags = [.command]
    ) {
      let item = NSMenuItem(title: title, action: act, keyEquivalent: key)
      item.target = target
      item.keyEquivalentModifierMask = flags
      m.addItem(item)
    }
    let a = section("拾光游戏窗")
    entry(a, "关于拾光游戏窗", #selector(info), "", self)
    a.addItem(.separator())
    entry(a, "隐藏拾光游戏窗", #selector(NSApplication.hide(_:)), "h", NSApp)
    entry(a, "退出拾光游戏窗", #selector(NSApplication.terminate(_:)), "q", NSApp)
    let f = section("游戏")
    entry(f, "游戏首页", #selector(home), "h", self, [.command, .shift])
    entry(f, "造梦西游 4 · 洪荒大劫篇", #selector(go4), "4", self)
    entry(f, "打开本地 SWF…", #selector(chooseFile), "o", self)
    entry(f, "收藏或取消收藏", #selector(star), "d", self)
    entry(f, "定位地址栏", #selector(locationFocus), "l", self)
    entry(f, "关闭窗口", #selector(NSWindow.performClose(_:)), "w", window)
    let e = section("编辑")
    for (name, key, act) in [
      ("撤销", "z", "undo:"), ("剪切", "x", "cut:"), ("复制", "c", "copy:"), ("粘贴", "v", "paste:"),
      ("全选", "a", "selectAll:"),
    ] { entry(e, name, NSSelectorFromString(act), key) }
    let v = section("显示")
    entry(v, "返回", #selector(back), "[", self)
    entry(v, "前进", #selector(forward), "]", self)
    entry(v, "刷新", #selector(reloadPage), "r", self)
    entry(v, "适配游戏或还原", #selector(fitPage), "0", self)
    entry(v, "放大", #selector(zoomIn), "=", self)
    entry(v, "缩小", #selector(zoomOut), "-", self)
    entry(v, "切换全屏", #selector(fullScreen), "f", self, [.command, .control])
    let h = section("双人")
    entry(h, "数字排模拟小键盘", #selector(toggleKeys), "2", self)
    entry(h, "键盘测试", #selector(testKeys), "k", self)
    entry(h, "双人操作说明", #selector(keyInfo), "/", self)
    NSApp.mainMenu = main
  }
  @objc func info() {
    let a = NSAlert()
    a.messageText = "拾光游戏窗　1.3"
    a.informativeText =
      "为这台 Mac 制作的 4399 游戏浏览器，内置 Ruffle 0.8.0，造梦西游 4 的官方游戏框使用 0.7.0 兼容版。游戏直接从官网加载，Flash 兼容程度因游戏而异。登录状态使用本应用独立的 WebKit 数据。\n\n⌘4　造梦西游 4　　 ⌘O　本地 SWF\n⌘L　网址或游戏编号　⌘D　收藏\n⌘0　适配画面　　　 ⌘/　双人操作\n\nRuffle © Ruffle contributors · MIT / Apache-2.0\n本应用与 4399 及各游戏厂商无隶属关系。"
    a.beginSheetModal(for: window)
  }
  func controlTextDidEndEditing(_ obj: Notification) { DispatchQueue.main.async { self.sync() } }
  @objc func keyInfo() {
    let a = NSAlert()
    a.messageText = "一起玩"
    a.informativeText =
      "点一下游戏画面，切到英文输入法。按 ⌘2 可把键盘上方的数字当作小键盘用，键盘图标亮起表示已启用。登录时建议关闭。\n\n造梦西游 4　方向键移动，二号小键盘 1 攻击、2 跳跃，以游戏当前设置为准。\n\n拳王 Wing　选玩家 VS 玩家，J 和小键盘 1 确认人物。\n\n死神 VS 火影　点 OK 和标题，主菜单按 S → J → S → J 选择双人对战。\n\n黄金矿工　S 和 ↓ 放钩。"
    a.beginSheetModal(for: window)
  }
  @objc func enter() {
    var s = chrome.bar.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
    if s.isEmpty {
      sync()
      window.makeFirstResponder(web)
      return
    }
    if s.range(of: "^[0-9]{1,9}(_[0-9]{1,2})?$", options: .regularExpression) != nil {
      s = "https://www.4399.com/flash/" + s + ".htm"
    }
    if s.hasPrefix("http://") { s = "https://" + s.dropFirst(7) }
    if !s.contains("://") { s = "https://" + s }
    guard let u = URL(string: s), allowed(u) else {
      say("请输入 4399 网址或游戏编号")
      return
    }
    go(u)
  }
  func go(_ u: URL) {
    window.makeFirstResponder(web)
    web.load(URLRequest(url: u))
  }
  @objc func locationFocus() {
    window.makeFirstResponder(chrome.bar)
    chrome.bar.selectText(nil)
  }
  @objc func home() { if web.url != startURL { go(startURL) } }
  @objc func testKeys() { go(keyURL) }
  @objc func go4() { go(z4) }
  @objc func back() { if web.canGoBack { web.goBack() } else { home() } }
  @objc func forward() { web.goForward() }
  @objc func fullScreen() { window.toggleFullScreen(nil) }
  @objc func reloadPage() { web.reload() }
  @objc func zoomIn() {
    chrome.fit = false
    web.pageZoom = min(2.0, web.pageZoom + 0.1)
    sync()
  }
  @objc func zoomOut() {
    chrome.fit = false
    web.pageZoom = max(0.55, web.pageZoom - 0.1)
    sync()
  }
  @objc func toggleKeys() {
    guard let w = window as? GameWindow else { return }
    w.keypad.toggle()
    sync()
    window.makeFirstResponder(web)
    say(w.keypad ? "小键盘已开启　·　数字排 0–9 → 小键盘" : "小键盘已关闭　·　恢复普通数字排")
  }
  @objc func fitPage() {
    if chrome.fit || abs(web.pageZoom - 1) > 0.01 {
      web.pageZoom = 1
      chrome.fit = false
      sync()
      return
    }
    updateFit()
  }
  func updateFit() {
    let q = """
      (()=>{const a=[...document.querySelectorAll('iframe,ruffle-embed,ruffle-player,ruffle-object,canvas')].filter(e=>e.clientWidth>=360&&e.clientHeight>=280&&getComputedStyle(e).visibility!=='hidden');a.sort((a,b)=>b.clientWidth*b.clientHeight-a.clientWidth*a.clientHeight);return a[0]})()
      """
    let url = web.url
    web.evaluateJavaScript(
      "(()=>{const a=" + q
        + ";return a?[a.clientWidth,a.clientHeight,document.body.innerText.includes('先登录，再游戏')?1:0]:[]})()"
    ) { [weak self] v, _ in
      guard let self = self, url == self.web.url else { return }
      guard let size = v as? [Double], size.count == 3 else {
        self.say("等待游戏加载后再适配，或用 ⌘= 和 ⌘− 缩放")
        return
      }
      if size[2] == 1 {
        self.say("登录窗口使用原始比例，进入游戏后再适配")
        return
      }
      let frame = self.web.bounds
      let scale = max(0.55, min(1.8, (frame.width - 28) / size[0], (frame.height - 42) / size[1]))
      self.web.pageZoom = scale
      self.chrome.fit = true
      self.sync()
      self.web.evaluateJavaScript(
        "requestAnimationFrame(()=>{const a=" + q
          + ";a?.scrollIntoView({block:'center',inline:'center'});})")
    }
  }
  func windowDidResize(_ notification: Notification) {
    guard chrome.fit else { return }
    chrome.resizeTask?.cancel()
    let d = DispatchWorkItem { [weak self] in if self?.chrome.fit == true { self?.updateFit() } }
    chrome.resizeTask = d
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.2, execute: d)
  }
  func bookmarkURL() -> String? {
    guard let u = web.url, allowed(u), u.host == "www.4399.com" else { return nil }
    if u.path == "/flash/zmhj.htm",
      let g = URLComponents(url: u, resolvingAgainstBaseURL: false)?.queryItems?.first(where: {
        $0.name == "g"
      })?.value, ["1", "2", "3", "4", "5"].contains(g)
    {
      return "https://www.4399.com/flash/zmhj.htm?g=" + g
    }
    guard u.path.range(of: "^/flash/[a-zA-Z0-9_-]+[.]html?$", options: .regularExpression) != nil
    else { return nil }
    return "https://www.4399.com" + u.path
  }
  @objc func star() {
    guard let u = bookmarkURL() else {
      say("打开 4399 游戏页后再收藏")
      return
    }
    if let i = chrome.list.firstIndex(where: { $0["url"] == u }) {
      chrome.list.remove(at: i)
      say("已取消收藏")
    } else {
      var n =
        String((web.title ?? "").prefix(36)).components(
          separatedBy: CharacterSet(charactersIn: ",，_")
        ).first ?? ""
      if let suf = u.components(separatedBy: "?g=").last, u.contains("zmhj.htm?g=") {
        n = "造梦西游 " + suf
      }
      if n.isEmpty { n = web.url!.lastPathComponent }
      chrome.list.insert(["url": u, "name": n], at: 0)
      say("已加入「我的收藏」")
    }
    UserDefaults.standard.set(chrome.list, forKey: "bookmarks")
    sync()
  }
  func sync() {
    let c = chrome
    let u = web.url
    if c.bar.currentEditor() == nil {
      c.bar.stringValue =
        u == startURL
        ? "拾光 1.3  /  游戏首页"
        : u == keyURL ? "双人试键" : u == localURL ? "本地  /  " + c.movieName : u?.absoluteString ?? ""
    }
    if !web.isLoading { c.progress.isHidden = true }
    c.items["back"]?.isEnabled = web.canGoBack || u != startURL
    c.items["forward"]?.isEnabled = web.canGoForward
    let b = bookmarkURL()
    c.items["star"]?.isEnabled = b != nil
    let favorite = b != nil && c.list.contains(where: { $0["url"] == b })
    c.items["star"]?.image = NSImage(
      systemSymbolName: favorite ? "star.fill" : "star", accessibilityDescription: "收藏游戏")
    let keypad = (window as? GameWindow)?.keypad == true
    for (id, on) in [("star", favorite), ("keys", keypad), ("fit", c.fit)] {
      c.items[id]?.contentTintColor = on ? .systemOrange : .init(white: 0.88, alpha: 1)
    }
    NSApp.mainMenu?.item(withTitle: "双人")?.submenu?.items.first?.state = keypad ? .on : .off
  }
  @objc func chooseFile() {
    guard chrome.panel == nil else { return }
    let panel = NSOpenPanel()
    panel.allowsMultipleSelection = false
    panel.canChooseDirectories = false
    panel.allowedContentTypes = [UTType(filenameExtension: "swf") ?? .data]
    panel.message = "打开本机单文件 SWF，离线播放。"
    chrome.panel = panel
    panel.beginSheetModal(for: window) { [weak self] response in
      guard let self = self else { return }
      self.chrome.panel = nil
      if response == .OK, let url = panel.url { self.openMovie(url) }
    }
  }
  func openMovie(_ url: URL) {
    guard url.isFileURL, url.pathExtension.lowercased() == "swf",
      let attr = try? url.resourceValues(forKeys: [.fileSizeKey, .isRegularFileKey]),
      attr.isRegularFile == true,
      let len = attr.fileSize, len < 96 * 1024 * 1024, len > 8,
      let data = try? Data(contentsOf: url),
      ["FWS", "CWS", "ZWS"].contains(String(decoding: data.prefix(3), as: UTF8.self))
    else {
      say("请选择小于 96 MB 的有效 SWF 文件")
      return
    }
    assets.movie = data
    chrome.movieName = url.lastPathComponent
    go(localURL)
  }
  func webView(_ w: WKWebView, didCommit n: WKNavigation!) {
    channel.reset()
    chrome.note.isHidden = true
    chrome.fit = false
    web.pageZoom = 1
    sync()
  }
  func webView(_ w: WKWebView, didFinish n: WKNavigation!) {
    if w.url == startURL {
      w.callAsyncJavaScript(
        "window.libraryData(list)", arguments: ["list": chrome.list], in: nil, in: .page,
        completionHandler: nil)
    }
    sync()
  }
  func webView(
    _ w: WKWebView, didFailProvisionalNavigation n: WKNavigation!, withError error: Error
  ) {
    if (error as NSError).code != NSURLErrorCancelled {
      say("页面没能打开，请检查网络和网址")
      sync()
    }
  }
  func webViewWebContentProcessDidTerminate(_ w: WKWebView) {
    channel.reset()
    say("页面中断，请按 ⌘R 重新加载")
  }
  func webView(
    _ w: WKWebView, requestMediaCapturePermissionFor origin: WKSecurityOrigin,
    initiatedByFrame frame: WKFrameInfo, type: WKMediaCaptureType,
    decisionHandler: @escaping (WKPermissionDecision) -> Void
  ) { decisionHandler(.deny) }
  func webView(
    _ w: WKWebView, runOpenPanelWith p: WKOpenPanelParameters, initiatedByFrame f: WKFrameInfo,
    completionHandler: @escaping ([URL]?) -> Void
  ) { completionHandler(nil) }
}
