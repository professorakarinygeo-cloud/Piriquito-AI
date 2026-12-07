import SwiftUI
import WebKit
import Photos
import UIKit

struct ChatEntry: Identifiable {
    let id = UUID()
    let text: String
    let isUser: Bool
}

struct ContentView: View {
    @AppStorage("piriquitoWebURL") private var webURL = ""
    @State private var prompt = ""
    @State private var messages = [ChatEntry(text: "Olá! 🐦 Sou a versão local do Piriquito AI para iPhone. Posso conversar com respostas básicas e criar uma arte ilustrativa. Para usar seu site original, abra a aba Site.", isUser: false)]
    @State private var artwork: UIImage?
    @State private var alertText = ""
    @State private var showAlert = false

    var body: some View {
        TabView {
            NavigationStack {
                VStack(spacing: 12) {
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 10) {
                            ForEach(messages) { msg in
                                HStack {
                                    if msg.isUser { Spacer(minLength: 45) }
                                    Text(msg.text)
                                        .padding(12)
                                        .foregroundStyle(.white)
                                        .background(msg.isUser ? Color.blue : Color.indigo)
                                        .clipShape(RoundedRectangle(cornerRadius: 16))
                                    if !msg.isUser { Spacer(minLength: 45) }
                                }
                            }
                        }.padding()
                    }
                    HStack {
                        TextField("Escreva sua mensagem…", text: $prompt, axis: .vertical)
                            .lineLimit(1...4)
                            .textFieldStyle(.roundedBorder)
                        Button("Enviar", action: send)
                            .disabled(prompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }.padding(.horizontal).padding(.bottom, 8)
                }
                .navigationTitle("Piriquito Chat")
            }.tabItem { Label("Chat", systemImage: "bubble.left.and.bubble.right") }

            NavigationStack {
                VStack(spacing: 16) {
                    Text("Arte Piriquito").font(.title2.bold())
                    Text("Desenho procedural offline. Não é geração de imagens por inteligência artificial.")
                        .font(.caption).multilineTextAlignment(.center)
                    TextField("Descreva cores ou cenário", text: $prompt)
                        .textFieldStyle(.roundedBorder)
                    Button("Criar arte ilustrativa") {
                        artwork = makeArtwork(seed: prompt)
                    }.buttonStyle(.borderedProminent)
                    if let artwork {
                        Image(uiImage: artwork)
                            .resizable().scaledToFit()
                            .clipShape(RoundedRectangle(cornerRadius: 18))
                        Button("Salvar no Fotos") {
                            PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
                                if status == .authorized || status == .limited {
                                    UIImageWriteToSavedPhotosAlbum(artwork, nil, nil, nil)
                                    alertText = "Imagem enviada ao app Fotos."
                                } else {
                                    alertText = "Autorize o acesso ao Fotos nos Ajustes."
                                }
                                showAlert = true
                            }
                        }.buttonStyle(.bordered)
                    }
                    Spacer()
                }.padding()
                .navigationTitle("Criar imagem")
                .alert("Piriquito AI", isPresented: $showAlert) {
                    Button("OK", role: .cancel) {}
                } message: { Text(alertText) }
            }.tabItem { Label("Imagem", systemImage: "paintbrush.pointed") }

            NavigationStack {
                VStack(spacing: 12) {
                    TextField("URL HTTPS do seu Piriquito AI", text: $webURL)
                        .textInputAutocapitalization(.never)
                        .keyboardType(.URL)
                        .autocorrectionDisabled()
                        .textFieldStyle(.roundedBorder).padding(.horizontal)
                    if let url = URL(string: webURL),
                       url.scheme?.lowercased() == "https",
                       url.host != nil {
                        WebPage(url: url)
                    } else {
                        VStack(spacing: 12) { Image(systemName: "globe").font(.largeTitle); Text("Conecte seu site").font(.headline); Text("Cole aqui o link HTTPS público do seu Piriquito AI original.").multilineTextAlignment(.center) }.padding()
                    }
                }.padding(.top)
                .navigationTitle("Site Piriquito AI")
            }.tabItem { Label("Site", systemImage: "globe") }
        }
        .tint(.indigo)
    }

    private func send() {
        let text = prompt.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        messages.append(ChatEntry(text: text, isUser: true))
        prompt = ""
        let lowered = text.lowercased()
        let reply: String
        if lowered.contains("olá") || lowered.contains("oi") {
            reply = "Olá! 🐦 Bem-vindo ao Piriquito AI."
        } else if lowered.contains("imagem") {
            reply = "Na aba Imagem você pode criar um desenho ilustrativo offline. Para geração com IA, conecte seu site ou um modelo verdadeiro."
        } else if lowered.contains("calopsita") {
            reply = "Calopsitas precisam de ambiente seguro, rotina, espaço e enriquecimento. 🐦"
        } else if lowered.contains("quem é você") {
            reply = "Sou um protótipo local do Piriquito AI para iOS. Ainda não tenho um modelo de linguagem."
        } else {
            reply = "Recebi: “\(text)”. Este protótipo funciona offline com respostas limitadas. Abra a aba Site para acessar sua IA original."
        }
        messages.append(ChatEntry(text: reply, isUser: false))
    }

    private func makeArtwork(seed: String) -> UIImage {
        let size = CGSize(width: 900, height: 900)
        let renderer = UIGraphicsImageRenderer(size: size)
        let hue = CGFloat(seed.unicodeScalars.reduce(0) { ($0 + Int($1.value)) % 360 }) / 360
        return renderer.image { ctx in
            let cg = ctx.cgContext
            let colors = [UIColor(hue: hue, saturation: 0.55, brightness: 0.95, alpha: 1).cgColor,
                          UIColor(hue: (hue + 0.23).truncatingRemainder(dividingBy: 1), saturation: 0.85, brightness: 0.4, alpha: 1).cgColor]
            if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors as CFArray, locations: [0,1]) {
                cg.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: 900, y: 900), options: [])
            }
            for i in 0..<18 {
                let x = CGFloat((i * 173 + 91) % 900)
                let y = CGFloat((i * 239 + 53) % 900)
                let r = CGFloat(35 + (i * 29) % 160)
                cg.setFillColor(UIColor.white.withAlphaComponent(0.06 + CGFloat(i % 4) * 0.04).cgColor)
                cg.fillEllipse(in: CGRect(x: x-r/2, y: y-r/2, width: r, height: r))
            }
            let title = "PIRIQUITO AI 🐦"
            let style: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 65, weight: .heavy),
                .foregroundColor: UIColor.white
            ]
            title.draw(at: CGPoint(x: 95, y: 350), withAttributes: style)
            let description = String(seed.prefix(38))
            description.draw(at: CGPoint(x: 95, y: 460), withAttributes: [
                .font: UIFont.systemFont(ofSize: 30, weight: .medium),
                .foregroundColor: UIColor.white
            ])
        }
    }
}

struct WebPage: UIViewRepresentable {
    let url: URL
    func makeUIView(context: Context) -> WKWebView {
        let view = WKWebView()
        view.allowsBackForwardNavigationGestures = true
        return view
    }
    func updateUIView(_ view: WKWebView, context: Context) {
        if view.url != url { view.load(URLRequest(url: url)) }
    }
}
