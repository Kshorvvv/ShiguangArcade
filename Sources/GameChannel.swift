import Foundation
import Network
import WebKit

// One outbound connection per stage. No listener, system proxy, general host or user-defined port.
// Read the server's Flash socket policy before opening the game port. No protocol decoding.
@MainActor
final class GameChannel: NSObject, WKScriptMessageHandlerWithReply {
  typealias Reply = (Any?, String?) -> Void
  // Only the server chosen by the running game is contacted. The service balances sessions.
  static let hosts = Set((1...8).map { "g\($0)-zm4.4399zmxy.com" })
  static let ports: Set<UInt16> = [3010, 3011, 3012, 3030, 3031, 3032]
  private let gateway = Stream()
  private let lobby = Stream()

  func reset() {
    gateway.reset()
    lobby.reset()
  }

  func userContentController(
    _ controller: WKUserContentController, didReceive message: WKScriptMessage,
    replyHandler reply: @escaping Reply
  ) {
    guard Journey.isGame(message), let request = message.body as? [String: String],
      let op = request["op"], let id = request["id"], UUID(uuidString: id) != nil
    else {
      reply(nil, "Unavailable")
      return
    }
    let stream: Stream
    if op == "open" {
      guard let host = request["host"], GameChannel.hosts.contains(host),
        let port = UInt16(request["port"] ?? ""), GameChannel.ports.contains(port),
        gateway.activeID != id, lobby.activeID != id
      else {
        reply(nil, "Unavailable")
        return
      }
      stream = port >= 3030 ? lobby : gateway
    } else if id == gateway.activeID {
      stream = gateway
    } else if id == lobby.activeID {
      stream = lobby
    } else {
      reply(nil, "Closed")
      return
    }
    stream.perform(request, op, id, reply)
  }

  static func grantsAccess(_ data: Data, port: UInt16) -> Bool {
    guard data.count < 16384, let raw = String(data: data, encoding: .utf8) else { return false }
    let xml = raw.replacingOccurrences(
      of:
        #"<!DOCTYPE cross-domain-policy SYSTEM "http://www.macromedia.com/xml/dtds/cross-domain-policy.dtd">"#,
      with: "")
    guard !xml.contains("<!DOCTYPE"), !xml.contains("<!ENTITY"),
      let doc = try? XMLDocument(xmlString: xml, options: .nodeLoadExternalEntitiesNever),
      doc.dtd == nil, let root = doc.rootElement(), root.name == "cross-domain-policy",
      !root.elements(forName: "site-control").contains(where: {
        $0.attribute(forName: "permitted-cross-domain-policies")?.stringValue == "none"
      })
    else { return false }
    return root.elements(forName: "allow-access-from").contains { rule in
      guard let domain = rule.attribute(forName: "domain")?.stringValue,
        ["*", "*.4399.com", "sda.4399.com"].contains(domain),
        let ports = rule.attribute(forName: "to-ports")?.stringValue
      else { return false }
      return ports.split(separator: ",").contains { spec in
        let value = spec.trimmingCharacters(in: .whitespaces)
        if value == "*" || value == String(port) { return true }
        let pair = value.split(separator: "-", omittingEmptySubsequences: false)
        guard pair.count == 2, let a = UInt16(pair[0]), let b = UInt16(pair[1]) else {
          return false
        }
        return a <= port && port <= b
      }
    }
  }

  @MainActor private final class Stream {
    private var selectedHost = ""
    private var selectedPort: UInt16 = 0
    private var socket: NWConnection?
    private(set) var activeID: String?
    private var opening: Reply?
    private var reading: Reply?
    private var writing: Reply?
    private var policy = Data()
    private var lastUse = ProcessInfo.processInfo.systemUptime - 1

    func reset() {
      let prior = socket
      socket = nil
      activeID = nil
      policy.removeAll()
      prior?.stateUpdateHandler = nil
      prior?.cancel()
      let waiters = [opening, reading, writing]
      opening = nil
      reading = nil
      writing = nil
      for callback in waiters { callback?(nil, "Closed") }
    }

    private func connect(policyOnly: Bool) {
      let target = NWEndpoint.Host(selectedHost)
      let port = NWEndpoint.Port(rawValue: policyOnly ? 843 : selectedPort)!
      let c = NWConnection(host: target, port: port, using: .tcp)
      socket = c
      c.stateUpdateHandler = { [weak self, weak c] state in
        MainActor.assumeIsolated {
          guard let self, let c, self.socket === c else { return }
          switch state {
          case .ready:
            if policyOnly {
              c.send(
                content: Data("<policy-file-request/>\0".utf8),
                completion: .contentProcessed { [weak self, weak c] error in
                  MainActor.assumeIsolated {
                    guard let self, let c, self.socket === c else { return }
                    if error != nil { self.reset() } else { self.readPolicy(c) }
                  }
                })
            } else {
              #if ROUTE_QA
                print("Game channel ready")
                fflush(stdout)
              #endif
              let ok = self.opening
              self.opening = nil
              ok?(true, nil)
            }
          case .failed, .cancelled: self.reset()
          default: break
          }
        }
      }
      c.start(queue: .main)
    }

    private func readPolicy(_ c: NWConnection) {
      c.receive(minimumIncompleteLength: 1, maximumLength: 4096) {
        [weak self, weak c] bytes, _, done, error in
        MainActor.assumeIsolated {
          guard let self, let c, self.socket === c else { return }
          guard error == nil, let bytes, !bytes.isEmpty, self.policy.count + bytes.count <= 16384
          else {
            self.reset()
            return
          }
          self.policy.append(bytes)
          if let zero = self.policy.firstIndex(of: 0) {
            guard GameChannel.grantsAccess(self.policy.prefix(upTo: zero), port: self.selectedPort)
            else {
              self.reset()
              return
            }
            c.stateUpdateHandler = nil
            c.cancel()
            self.policy.removeAll()
            self.connect(policyOnly: false)
          } else if done {
            self.reset()
          } else {
            self.readPolicy(c)
          }
        }
      }
    }

    func perform(_ request: [String: String], _ op: String, _ id: String, _ reply: @escaping Reply)
    {
      #if ROUTE_QA
        if ["open", "write", "read", "close"].contains(op) {
          print("Channel action", op)
          fflush(stdout)
        }
      #endif
      if op == "open" {
        let now = ProcessInfo.processInfo.systemUptime
        guard let host = request["host"], GameChannel.hosts.contains(host),
          let port = UInt16(request["port"] ?? ""), GameChannel.ports.contains(port),
          socket == nil, now - lastUse > 0.4
        else {
          reply(nil, "Unavailable")
          return
        }
        selectedHost = host
        selectedPort = port
        lastUse = now
        activeID = id
        opening = reply
        connect(policyOnly: true)
        DispatchQueue.main.asyncAfter(deadline: .now() + 9) { [weak self] in
          if let self, self.activeID == id, self.opening != nil { self.reset() }
        }
        return
      }
      guard activeID == id, let c = socket else {
        reply(nil, "Closed")
        return
      }
      if op == "close" {
        reset()
        reply(true, nil)
        return
      }
      guard opening == nil else {
        reply(nil, "Not connected")
        return
      }
      switch op {
      case "read":
        guard reading == nil else {
          reply(nil, "Busy")
          return
        }
        reading = reply
        c.receive(minimumIncompleteLength: 1, maximumLength: 65536) {
          [weak self, weak c] bytes, _, done, error in
          MainActor.assumeIsolated {
            guard let self, let c, self.socket === c else { return }
            guard let bytes, !bytes.isEmpty else {
              self.reset()
              return
            }
            let cb = self.reading
            self.reading = nil
            cb?(bytes.base64EncodedString(), nil)
            if done || error != nil { self.reset() }
          }
        }
      case "write":
        guard writing == nil, let s = request["bytes"], s.utf8.count <= 1_400_000,
          let bytes = Data(base64Encoded: s), bytes.count <= 1_048_576
        else {
          reply(nil, "Bad write")
          return
        }
        writing = reply
        c.send(
          content: bytes,
          completion: .contentProcessed { [weak self, weak c] error in
            MainActor.assumeIsolated {
              guard let self, let c, self.socket === c else { return }
              if error != nil {
                self.reset()
                return
              }
              let cb = self.writing
              self.writing = nil
              cb?(true, nil)
            }
          })
      default: reply(nil, "Unavailable")
      }
    }
  }
}
