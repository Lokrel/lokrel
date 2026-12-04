import AppKit
import SwiftUI
import WebKit

struct ThreeMFProjectDetailsView: View {
    let project: ModelProject
    let file: ModelFile
    @State private var details: ThreeMFProjectDetails?
    @State private var lookedUpSourceURL: String?
    @State private var failed = false
    @State private var selectedImage: ThreeMFProjectDetails.Asset?
    @State private var attachmentError = false

    var body: some View {
        Group {
            if let details {
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(details.metadata.title ?? project.displayName).font(.title2.bold())
                            Text(file.filename).font(.caption).foregroundStyle(.secondary)
                            if let designer = details.metadata.designer { Text(designer) }
                            if let license = details.metadata.license { Text(license).foregroundStyle(.secondary) }
                            if let source = sourcePage(details) {
                                Link(L10n.text("Open Original Page"), destination: source)
                            }
                        }
                        if let description = details.metadata.description {
                            RichProjectDescription(text: description)
                        }
                        if let title = details.metadata.value(named: "ProfileTitle") {
                            Text(title).font(.headline)
                        }
                        if let description = details.metadata.value(named: "ProfileDescription") {
                            RichProjectDescription(text: description)
                        }
                        ForEach(ThreeMFProjectDetails.Category.allCases, id: \.self) { category in
                            let assets = details.assets.filter { $0.category == category }
                            if !assets.isEmpty {
                                Text(L10n.text(category.rawValue)).font(.headline)
                                let pictures = assets.filter(\.isImage)
                                if !pictures.isEmpty {
                                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 134))]) {
                                        ForEach(pictures) { asset in
                                            Button { selectedImage = asset } label: {
                                                ProjectAssetImage(asset: asset, fileURL: file.url, maxPixels: 420)
                                                    .frame(height: 105)
                                                    .frame(maxWidth: .infinity)
                                            }.buttonStyle(.plain).help(asset.name)
                                        }
                                    }
                                }
                                ForEach(assets.filter { !$0.isImage }) { attachment in
                                    Button(attachment.name) { open(attachment) }.buttonStyle(.link)
                                }
                            }
                        }
                    }.frame(maxWidth: .infinity, alignment: .leading).padding(20)
                }
            } else if failed {
                ContentUnavailableView(L10n.text("No embedded metadata found."), systemImage: "doc.text")
            } else {
                ProgressView(L10n.text("Reading metadata…"))
            }
        }
        .task(id: file) {
            details = nil
            lookedUpSourceURL = nil
            failed = false
            let result = await Task.detached(priority: .userInitiated) { try? ThreeMFProjectDetails.read(file) }.value
            guard !Task.isCancelled else { return }
            details = result
            failed = result == nil
            if let result, sourcePage(result) == nil {
                let page = await MakerWorldPageLookup.shared.modelPage(for: result.sourceIdentity)
                guard !Task.isCancelled else { return }
                lookedUpSourceURL = page
            }
        }
        .sheet(item: $selectedImage) { asset in
            VStack {
                HStack {
                    Text(asset.name)
                    Spacer()
                    Button(L10n.text("Done")) { selectedImage = nil }.keyboardShortcut(.cancelAction)
                }
                ProjectAssetImage(asset: asset, fileURL: file.url, maxPixels: 1900)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }.padding().frame(width: 740, height: 540)
        }
        .alert(L10n.text("Preview Unavailable"), isPresented: $attachmentError) {
            Button(L10n.text("OK")) {}
        }
    }

    private func sourcePage(_ details: ThreeMFProjectDetails) -> URL? {
        [project.sourceURL, details.sourceURL, file.id == project.primaryFile?.id ? project.embeddedSourceURL : nil, lookedUpSourceURL]
            .compactMap { $0 }.first(where: isUsefulSourceURL).flatMap(URL.init(string:))
    }

    private func open(_ attachment: ThreeMFProjectDetails.Asset) {
        let url = file.url
        Task {
            let target = await Task.detached(priority: .userInitiated) {
                try? ThreeMFProjectDetails.exportAttachment(attachment, in: url)
            }.value
            if let target { attachmentError = !NSWorkspace.shared.open(target) }
            else { attachmentError = true }
        }
    }
}

private struct ProjectAssetImage: View {
    let asset: ThreeMFProjectDetails.Asset
    let fileURL: URL
    let maxPixels: Int
    @State private var image: CGImage?
    @State private var failed = false

    var body: some View {
        Group {
            if let image { Image(decorative: image, scale: 1).resizable().scaledToFit() }
            else if failed { Image(systemName: "photo").foregroundStyle(.secondary) }
            else { ProgressView().controlSize(.small) }
        }.task(id: asset.id) {
            let result = await Task.detached(priority: .utility) {
                try? ThreeMFProjectDetails.preview(asset, in: fileURL, maxPixels: maxPixels)
            }.value
            guard !Task.isCancelled else { return }
            image = result
            failed = result == nil
        }
    }
}

private struct RichProjectDescription: View {
    let text: String
    @State private var displayImages = false
    @State private var height: CGFloat = 46

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            let decoded = decodeHTMLEntitiesRepeatedly(text)
            ProjectDescriptionWebView(
                html: decoded.range(of: #"</?[a-zA-Z][^>]*>"#, options: .regularExpression) == nil
                    ? decoded.replacingOccurrences(of: "&", with: "&amp;").replacingOccurrences(of: "<", with: "&lt;")
                    : decoded,
                allowImages: displayImages, height: $height
            ).frame(height: height)
            if decoded.range(of: #"<img\b"#, options: [.regularExpression, .caseInsensitive]) != nil && !displayImages {
                Button(L10n.text("Load Online Images")) { displayImages = true }.buttonStyle(.link)
            }
        }
    }
}

private struct ProjectDescriptionWebView: NSViewRepresentable {
    let html: String
    let allowImages: Bool
    @Binding var height: CGFloat

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeNSView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.defaultWebpagePreferences.allowsContentJavaScript = false
        config.websiteDataStore = .nonPersistent()
        let web = WKWebView(frame: .zero, configuration: config)
        web.navigationDelegate = context.coordinator
        return web
    }

    func updateNSView(_ web: WKWebView, context: Context) {
        let images = allowImages ? "https: data:" : "data:"
        let document = """
        <!doctype html><html><head><meta charset="UTF-8">
        <meta http-equiv="Content-Security-Policy" content="default-src 'none'; img-src \(images); style-src 'unsafe-inline'; base-uri 'none'; form-action 'none'">
        <meta name="color-scheme" content="light dark">
        <style>
        html,body { margin:0; padding:0; }
        body { font: 13px -apple-system, sans-serif; overflow-wrap:anywhere; white-space:pre-line; }
        p,figure { margin:0 0 8px; } img { max-width:100%; height:auto; }
        table { border-collapse:collapse; max-width:100%; } td, th { border:1px solid GrayText; padding:4px; }
        </style></head><body>\(html)</body></html>
        """
        context.coordinator.height = $height
        guard document != context.coordinator.document else { return }
        context.coordinator.document = document
        web.loadHTMLString(document, baseURL: nil)
    }

    final class Coordinator: NSObject, WKNavigationDelegate {
        var document: String?
        var height: Binding<CGFloat>?

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            measure(webView)
        }

        private func measure(_ web: WKWebView) {
            web.evaluateJavaScript("document.body.getBoundingClientRect().height") { [weak self] result, _ in
                guard let value = result as? Double else { return }
                self?.height?.wrappedValue = max(30, min(3200, ceil(value) + 8))
            }
        }

        func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                     decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            let url = action.request.url
            if action.navigationType == .linkActivated, let url, ["http", "https"].contains(url.scheme?.lowercased() ?? "") {
                NSWorkspace.shared.open(url)
            }
            decisionHandler(action.navigationType == .other && action.targetFrame?.isMainFrame == true
                            && url?.absoluteString == "about:blank" ? .allow : .cancel)
        }
    }
}
