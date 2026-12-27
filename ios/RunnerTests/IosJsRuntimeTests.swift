import Flutter
import UIKit
import WebKit
import XCTest
@testable import Runner

private final class RuleFixtureNavigation: NSObject, WKNavigationDelegate {
    let loaded: () -> Void

    init(loaded: @escaping () -> Void) { self.loaded = loaded }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) { loaded() }
}

/// Actual WebContent execution. These tests make no claim about an immediate
/// PID kill: they assert responsive native deadlines, host revocation and a
/// usable replacement WKWebView using only public WebKit APIs.
final class IosJsRuntimeTests: XCTestCase {
    private func makeRuntime() throws -> IosJsRuntime {
        let sceneControllers = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .compactMap { $0.rootViewController as? FlutterViewController }
        let delegate = UIApplication.shared.delegate as? FlutterAppDelegate
        let controller = try XCTUnwrap(sceneControllers.first ??
            (delegate?.window?.rootViewController as? FlutterViewController))
        return IosJsRuntime(messenger: controller.binaryMessenger,
                            channelName: "triomi/ios-js-runtime-tests-" + UUID().uuidString)
    }

    private func request(_ runtime: IosJsRuntime, method: String, session: String,
                         values: [String: Any] = [:], timeoutMs: Int = 10_000) -> Any? {
        let finished = expectation(description: method + " finishes")
        var response: Any?
        var args = values
        args["session"] = session
        args["id"] = UUID().uuidString
        // Cold WebContent launch on a shared runner is not the cancellation SLA.
        // Explicit loop deadlines below remain 300ms/3s and are never retried.
        let nativeTimeout = method == "load" ? max(timeoutMs, 30_000) : timeoutMs
        args["timeoutMs"] = nativeTimeout
        runtime.handle(FlutterMethodCall(methodName: method, arguments: args)) { value in
            response = value
            finished.fulfill()
        }
        wait(for: [finished], timeout: max(15, Double(nativeTimeout) / 1000 + 5))
        return response
    }

    func testRulePageDistinguishesVerificationFromOrdinaryHttpResponses() throws {
        let url = try XCTUnwrap(URL(string: "https://reader.example.invalid/search"))
        func response(_ status: Int, _ headers: [String: String] = [:]) throws -> HTTPURLResponse {
            try XCTUnwrap(HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: headers))
        }
        for status in [200, 403, 503] {
            let challenged = try response(status, ["CF-Mitigated": "Challenge"])
            XCTAssertEqual(IosRulePage.responseError(challenged)?.code, "rule_web_verification")
        }
        XCTAssertNil(IosRulePage.responseError(try response(200)))
        XCTAssertEqual(IosRulePage.responseError(try response(403, ["Server": "cloudflare"]))?.code, "rule_web_auth")
        XCTAssertEqual(IosRulePage.responseError(try response(429))?.code, "rule_web_rate")
        XCTAssertEqual(IosRulePage.responseError(try response(503))?.code, "rule_web_network")
    }

    func testVisibleBrowserRecognizesChallengeMarkupWithoutMatchingOrdinaryText() {
        let web = WKWebView(frame: .zero)
        let loaded = expectation(description: "fixture document ready")
        let delegate = RuleFixtureNavigation { loaded.fulfill() }
        web.navigationDelegate = delegate
        web.loadHTMLString("<p>安全验证帮助</p>", baseURL: nil)
        wait(for: [loaded], timeout: 15)

        let checked = expectation(description: "check ordinary and challenge documents")
        web.evaluateJavaScript(IosRuleBrowser.challengeDocument) { value, error in
            XCTAssertNil(error)
            XCTAssertEqual(value as? Bool, false)
            web.evaluateJavaScript("document.body.id = 'challenge-stage'; " + IosRuleBrowser.challengeDocument) { value, error in
                XCTAssertNil(error)
                XCTAssertEqual(value as? Bool, true)
                checked.fulfill()
            }
        }
        wait(for: [checked], timeout: 10)
        withExtendedLifetime(delegate) {}
    }

    func testRulePageContentPolicyCompilesInWebKit() throws {
        let data = try JSONSerialization.data(withJSONObject: IosRulePage.contentRules(host: "reader.example.invalid"))
        let compiled = expectation(description: "source content policy compiled")
        let identifier = UUID().uuidString
        let store = try XCTUnwrap(WKContentRuleListStore.default())
        store.compileContentRuleList(forIdentifier: identifier, encodedContentRuleList: String(decoding: data, as: UTF8.self)) { list, error in
            XCTAssertNil(error)
            XCTAssertNotNil(list)
            store.removeContentRuleList(forIdentifier: identifier) { _ in compiled.fulfill() }
        }
        wait(for: [compiled], timeout: 15)
    }

    func testRulePageCannotNavigateAfterRuleCallEnds() throws {
        let runtime = try makeRuntime()
        let session = UUID().uuidString
        defer { _ = request(runtime, method: "dispose", session: session) }
        XCTAssertEqual(request(runtime, method: "load", session: session,
                               values: ["script": "function ping() { return 1; }",
                                        "baseUrl": "https://reader.example.invalid"]) as? Bool, true)
        let result = request(runtime, method: "renderPage", session: session,
                             values: ["url": "https://reader.example.invalid/chapters", "selector": "li"])
        XCTAssertEqual((result as? FlutterError)?.code, "rule_web_permission")
    }

    func testRulePageCapturesChaptersAddedByWebsiteScript() {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .nonPersistent()
        let web = WKWebView(frame: .zero, configuration: configuration)
        let loaded = expectation(description: "fixture document ready")
        let delegate = RuleFixtureNavigation { loaded.fulfill() }
        web.navigationDelegate = delegate
        web.loadHTMLString("<html><body><ul id='chapters'></ul></body></html>", baseURL: nil)
        wait(for: [loaded], timeout: 15)

        let captured = expectation(description: "rendered chapter list")
        web.callAsyncJavaScript(IosRulePage.captureScript, arguments: ["selector": "#chapters li"],
                                in: nil, in: .defaultClient) { result in
            let snapshot = (try? result.get()) as? [String: Any]
            let html = snapshot?["html"] as? String
            XCTAssertTrue(html?.contains("<li>Chapter from website code</li>") == true)
            captured.fulfill()
        }
        let inserted = expectation(description: "page adds a chapter in its own world")
        web.evaluateJavaScript("document.querySelector('#chapters').innerHTML = '<li>Chapter from website code</li>'; void 0") { _, error in
            XCTAssertNil(error)
            inserted.fulfill()
        }
        wait(for: [inserted, captured], timeout: 10)
        withExtendedLifetime(delegate) {}
    }

    func testSynchronousLoopLeavesNativeThreadResponsiveAndReplacementExecutes() throws {
        let runtime = try makeRuntime()
        let session = UUID().uuidString
        defer { _ = request(runtime, method: "dispose", session: session) }
        let script = """
            function ping() { return Promise.resolve({value: 42}); }
            function loop() { while (true) {} }
            """
        XCTAssertEqual(request(runtime, method: "load", session: session,
                               values: ["script": script]) as? Bool, true)
        let responsive = expectation(description: "native main thread stays responsive during JS")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { responsive.fulfill() }
        let failure = request(runtime, method: "call", session: session,
                              values: ["function": "loop", "args": []], timeoutMs: 300) as? FlutterError
        XCTAssertEqual(failure?.code, "js_session_reset")
        XCTAssertTrue(failure?.message?.contains("超时") == true)
        wait(for: [responsive], timeout: 1)
        XCTAssertEqual(request(runtime, method: "load", session: session,
                               values: ["script": script]) as? Bool, true)
        let value = request(runtime, method: "call", session: session,
                            values: ["function": "ping", "args": []]) as? [String: Any]
        XCTAssertEqual(value?["value"] as? Int, 42)
    }

    func testDisposalRevokesExecutionAfterAwaitWithoutWaitingForDeadline() throws {
        let runtime = try makeRuntime()
        let session = UUID().uuidString
        defer { _ = request(runtime, method: "dispose", session: session) }
        XCTAssertEqual(request(runtime, method: "load", session: session, values: ["script": """
            async function loop() { await Promise.resolve(); while (true) {} }
            """]) as? Bool, true)
        let stopped = expectation(description: "in-flight call is revoked")
        let disposed = expectation(description: "native disposal does not wait for WebContent")
        runtime.handle(FlutterMethodCall(methodName: "call", arguments: [
            "session": session, "id": UUID().uuidString, "timeoutMs": 10_000,
            "function": "loop", "args": []
        ])) { response in
            XCTAssertEqual((response as? FlutterError)?.code, "js_session_reset")
            stopped.fulfill()
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            runtime.handle(FlutterMethodCall(methodName: "dispose", arguments: ["session": session])) { response in
                XCTAssertNil(response)
                disposed.fulfill()
            }
        }
        wait(for: [stopped, disposed], timeout: 3)
        XCTAssertEqual(request(runtime, method: "load", session: session,
                               values: ["script": "function recovered() { return 7; }"]) as? Bool, true)
        XCTAssertEqual(request(runtime, method: "call", session: session,
                               values: ["function": "recovered", "args": []]) as? Int, 7)
    }

    func testOversizedActualResultResetsSessionWithoutClaimingMemoryBudget() throws {
        let runtime = try makeRuntime()
        let session = UUID().uuidString
        defer { _ = request(runtime, method: "dispose", session: session) }
        XCTAssertEqual(request(runtime, method: "load", session: session, values: ["script": """
            function oversized() { return 'x'.repeat(8 * 1024 * 1024 + 1); }
            """]) as? Bool, true)
        let failure = request(runtime, method: "call", session: session,
                              values: ["function": "oversized", "args": []]) as? FlutterError
        XCTAssertEqual(failure?.code, "js_session_reset")
        XCTAssertTrue(failure?.message?.contains("8MiB") == true)
        XCTAssertEqual(request(runtime, method: "load", session: session,
                               values: ["script": "function recovered() { return true; }"]) as? Bool, true)
        XCTAssertEqual(request(runtime, method: "call", session: session,
                               values: ["function": "recovered", "args": []]) as? Bool, true)
    }
}
