import SwiftUI
import FirebaseAuth
import PhotosUI
import CoreImage
import CoreImage.CIFilterBuiltins
import Vision
import WebKit
import Photos
import UIKit
import JavaScriptCore
import Security
import CryptoKit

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
    @State private var referenceStatus = ""
    @State private var referenceLink: URL?
    @State private var generating = false
    @State private var realistic = true
    @State private var alertText = ""
    @State private var showAlert = false

    var body: some View {
        TabView {
            PiriquitoChatView().tabItem { Label("Chat", systemImage: "bubble.left.and.bubble.right") }

            NavigationStack {
                VStack(spacing: 16) {
                    Text("Piriquito Pixel Engine 3.0").font(.title2.bold())
                    Text("Motor próprio offline: organiza formas, iluminação e pixels. Tem um vocabulário visual limitado.")
                        .font(.caption).multilineTextAlignment(.center)
                    Toggle("Modo realista experimental", isOn: $realistic)
                    TextField("Ex.: cobra verde no deserto", text: $prompt)
                        .textFieldStyle(.roundedBorder)
                    Button(generating ? "Analisando referências…" : "Gerar imagem por pixels") {
                        let request = prompt
                        generating = true
                        referenceLink = nil
                        Task {
                            let reference = await commonsPalette(request)
                            referenceLink = reference?.1
                            referenceStatus = reference == nil ? "Sem referência disponível; usando cores locais." : "Paleta extraída de uma referência Wikimedia Commons."
                            artwork = makeArtwork(seed: request, palette: reference?.0, detailed: realistic)
                            generating = false
                        }
                    }.buttonStyle(.borderedProminent).disabled(generating)
                    Text(referenceStatus).font(.caption)
                    if let referenceLink { Link("Fonte e licença da referência", destination: referenceLink).font(.caption) }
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
            HistoricalRestoreView().tabItem { Label("Restaurar", systemImage: "photo.on.rectangle") }
            RewardsBalanceView().tabItem { Label("Saldo", systemImage: "wallet.pass") }
            PiriquitoBitcoinWalletView().tabItem { Label("Carteira BTC", systemImage: "bitcoinsign.circle.fill") }
            NavigationStack {
                Form {
                    Section("Bitcoin — mineração experimental") {
                        Text("O minerador externo LuckyHash utiliza o processamento do seu dispositivo, somente após você iniciar manualmente. A mineração solo pode nunca gerar recompensa e consome energia.")
                        Link("Abrir minerador no navegador", destination: URL(string: "https://professorakarinygeo-cloud.github.io/Piriquito-Mining-Web/luckyhash/")!)
                        Text("Use somente seu endereço público BTC. Consulte os indicadores de conexão e trabalhos aceitos no minerador. Nenhum saldo é creditado automaticamente na Piriquito AI.")
                        Text("Faça testes curtos e supervisionados. Pare se o aparelho aquecer. Não deixe minerando em segundo plano ou durante o carregamento prolongado.")
                    }
                }.navigationTitle("Bitcoin")
            }.tabItem { Label("Bitcoin", systemImage: "bitcoinsign.circle") }
            PiriquitoStoreView().tabItem { Label("Loja", systemImage: "storefront") }
            LocalAccountView().tabItem { Label("Conta", systemImage: "person.crop.circle") }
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
        if lowered.contains("imagem") || lowered.contains("quem é você") {
            messages.append(ChatEntry(text: reply, isUser: false))
        } else {
            Task {
                let answer = await researchAnswer(text)
                messages.append(ChatEntry(text: answer ?? reply, isUser: false))
            }
        }
    }

    private func researchAnswer(_ question: String) async -> String? {
        let cleaned = question.replacingOccurrences(of: "^(pesquise|o que é|quem é|me fale sobre|explique)\\s+", with: "", options: [.regularExpression,.caseInsensitive]).trimmingCharacters(in: .punctuationCharacters.union(.whitespacesAndNewlines))
        guard cleaned.count > 2, cleaned.count < 300 else { return nil }
        var components = URLComponents(string:"https://pt.wikipedia.org/w/api.php")!
        components.queryItems = ["action":"query","generator":"search","gsrsearch":cleaned,"gsrlimit":"3","prop":"extracts|info","exintro":"1","explaintext":"1","exsentences":"4","inprop":"url","format":"json"].map { URLQueryItem(name:$0.key,value:$0.value) }
        guard let url = components.url else { return nil }
        do {
            var request = URLRequest(url:url,timeoutInterval:15)
            request.setValue("PiriquitoAI/3.1 (Wikipedia research)",forHTTPHeaderField:"User-Agent")
            let (data, _) = try await URLSession.shared.data(for:request)
            guard let root = try JSONSerialization.jsonObject(with:data) as? [String:Any],
                  let query = root["query"] as? [String:Any],
                  let pages = query["pages"] as? [String:Any] else { return nil }
            let ranked = pages.values.compactMap { $0 as? [String:Any] }.sorted { ($0["index"] as? Int ?? 99) < ($1["index"] as? Int ?? 99) }
            let results = ranked.prefix(2).compactMap { page -> String? in
                guard let title = page["title"] as? String, let extract = page["extract"] as? String, !extract.isEmpty, let link = page["fullurl"] as? String else { return nil }
                return title + ": " + String(extract.prefix(900)) + "\nFonte: " + link
            }
            return results.isEmpty ? nil : "Encontrei estas informações na Wikipédia (CC BY-SA):\n\n" + results.joined(separator:"\n\n")
        } catch { return nil }
    }

    private func commonsPalette(_ prompt: String) async -> (SIMD3<Double>, URL)? {
        var parts = URLComponents(string: "https://commons.wikimedia.org/w/api.php")!
        parts.queryItems = ["action":"query","generator":"search","gsrsearch":prompt+" filetype:bitmap","gsrnamespace":"6","gsrlimit":"5","prop":"imageinfo","iiprop":"url|extmetadata","iiurlwidth":"160","format":"json"].map { URLQueryItem(name:$0.key,value:$0.value) }
        guard let url = parts.url else { return nil }
        do {
            var req = URLRequest(url:url)
            req.setValue("PiriquitoAI/1.0 (Wikimedia reference palette; iOS)", forHTTPHeaderField:"User-Agent")
            let (data, _) = try await URLSession.shared.data(for:req)
            guard let root = try JSONSerialization.jsonObject(with:data) as? [String:Any],
                  let query = root["query"] as? [String:Any],
                  let pages = query["pages"] as? [String:Any] else { return nil }
            for value in pages.values {
                guard let page = value as? [String:Any],
                      let info = (page["imageinfo"] as? [[String:Any]])?.first,
                      let meta = info["extmetadata"] as? [String:Any],
                      let license = (meta["LicenseShortName"] as? [String:Any])?["value"] as? String,
                      ["Public domain","CC0","CC0 1.0"].contains(license),
                      let thumb = info["thumburl"] as? String, let thumbURL = URL(string:thumb),
                      thumbURL.host == "upload.wikimedia.org",
                      let source = info["descriptionurl"] as? String, let sourceURL = URL(string:source) else { continue }
                var imageRequest = URLRequest(url:thumbURL)
                imageRequest.setValue("PiriquitoAI/1.0 (Wikimedia reference palette; iOS)", forHTTPHeaderField:"User-Agent")
                let (bytes, _) = try await URLSession.shared.data(for:imageRequest)
                guard let cg = UIImage(data:bytes)?.cgImage else { continue }
                var rgba = [UInt8](repeating:0,count:4)
                let ok = rgba.withUnsafeMutableBytes { buffer -> Bool in
                    guard let ctx = CGContext(data:buffer.baseAddress,width:1,height:1,bitsPerComponent:8,bytesPerRow:4,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
                    ctx.interpolationQuality = .high
                    ctx.draw(cg,in:CGRect(x:0,y:0,width:1,height:1))
                    return true
                }
                if ok { return (SIMD3(Double(rgba[0]),Double(rgba[1]),Double(rgba[2])),sourceURL) }
            }
        } catch { return nil }
        return nil
    }

    private func makeArtwork(seed: String, palette: SIMD3<Double>? = nil, detailed: Bool = true) -> UIImage {
        let n = detailed ? 1536 : 1024
        let prompt = seed.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current).lowercased()
        let snake = prompt.contains("cobra") || prompt.contains("jiboia") || prompt.contains("snake")
        let bird = prompt.contains("ave") || prompt.contains("periquito") || prompt.contains("calopsita")
        let cat = prompt.contains("gato") || prompt.contains("gatinho")
        let desert = prompt.contains("deserto") || prompt.contains("areia")
        let night = prompt.contains("noite")
        let red = prompt.contains("vermelh")
        let blue = prompt.contains("azul")
        let green = prompt.contains("verde")
        let base: SIMD3<Double> = palette ?? (red ? SIMD3(220,65,45) : blue ? SIMD3(50,135,225) : green ? SIMD3(90,170,65) : SIMD3(220,155,65))
        let js = JSContext()
        js?.evaluateScript("""
        function texture(n) {
          let a = [];
          for(let y=0;y<n;y++) for(let x=0;x<n;x++){
            let u=x/n,v=y/n;
            let row=Math.floor(v*85);
            let p=(u*100+(row%2)*0.5)%1-0.5;
            let q=(v*85)%1-0.5;
            let scale=Math.sqrt(p*p+q*q);
            a.push(Math.round(128+45*Math.cos(scale*5)+18*Math.sin(u*340+v*120)));
          }
          return a;
        }
        """)
        let textureSize = detailed ? 512 : 256
        let texture = js?.objectForKeyedSubscript("texture")?.call(withArguments:[textureSize])?.toArray() as? [NSNumber] ?? []
        var state = UInt64.random(in: 1...UInt64.max)
        let phase = Double.random(in: -0.65...0.65)
        let sunX = Double.random(in: 0.65...0.85)
        let groundPhase = Double.random(in: 0...6.28)
        var pixels = [UInt8](repeating: 255, count: n*n*4)
        func ellipse(_ x: Double,_ y: Double,_ cx: Double,_ cy: Double,_ rx: Double,_ ry: Double) -> Double {
            let a = (x-cx)/rx, b = (y-cy)/ry
            return a*a+b*b
        }
        for j in 0..<n {
            for i in 0..<n {
                let x = Double(i)/Double(n), y = Double(j)/Double(n)
                state = state &* 6364136223846793005 &+ 1
                let noise = Double((state >> 32) & 255)/255.0 - 0.5
                let horizon = 0.57 + 0.04*sin(x*12)
                var color: SIMD3<Double>
                if y < horizon {
                    color = night ? SIMD3(18,25,65) + SIMD3(40,35,55)*y : SIMD3(85,155,220) + SIMD3(120,65,20)*y
                    if ellipse(x,y,sunX,0.19,0.07,0.07)<1 { color = SIMD3(255,235,160) }
                } else {
                    color = desert ? SIMD3(215,175,110) : SIMD3(75,135,65)
                    color += SIMD3(repeating: 18*sin(x*16+y*24+groundPhase) + 7*sin(x*370+y*210) + noise*16)
                    if snake && x>0.12 && x<0.9 { let shadow = abs(y-(0.70+0.09*sin(x*17+phase))); color *= 1-0.28*exp(-shadow*shadow/0.0018) }
                }
                var d = 2.0
                if snake {
                    let center = 0.68 + 0.09*sin(x*17+phase)
                    if x>0.12 && x<0.86 { d = pow((y-center)/0.045,2) }
                    d = min(d,ellipse(x,y,0.86,0.68+0.09*sin(0.86*17+phase),0.075,0.055))
                } else if bird {
                    d = min(ellipse(x,y,0.48,0.58,0.19,0.23),ellipse(x,y,0.58,0.35,0.13,0.13))
                } else if cat {
                    d = min(ellipse(x,y,0.48,0.65,0.20,0.20),ellipse(x,y,0.5,0.39,0.17,0.15))
                    if y>0.17 && y<0.35 && (abs(x-0.39)<(y-0.17)*0.5 || abs(x-0.61)<(y-0.17)*0.5) { d=0.5 }
                }
                if d<1 {
                    let tx = min(textureSize-1, i*textureSize/n)
                    let ty = min(textureSize-1, j*textureSize/n)
                    let index = ty*textureSize+tx
                    let detail = index < texture.count ? (texture[index].doubleValue-128)*0.55 : 0
                    let lighting = detailed ? 0.32+0.68*sqrt(max(0,1-d)) : 0.62+0.38*sqrt(max(0,1-d))
                    let shine: Double = detailed ? 36 * pow(max(0, 1-d), 5) : 0
                    let grain: Double = 9 * sin(x*220) * sin(y*180)
                    color = base * lighting + SIMD3<Double>(repeating: detail + shine + grain)
                    if snake && detailed {
                        let row = floor(y*160)
                        let u = (x*190+row*0.5).truncatingRemainder(dividingBy:1)-0.5
                        let v = (y*160).truncatingRemainder(dividingBy:1)-0.5
                        let edge = abs(u)+abs(v)*0.65
                        let highlight = 32*exp(-((u+0.15)*(u+0.15)+v*v)*22)
                        color += SIMD3(repeating: highlight - (edge>0.47 ? 24 : 0) + 18*sin(x*48))
                    }
                }
                if bird && ellipse(x,y,0.63,0.33,0.019,0.019)<1 { color=SIMD3(12,15,20) }
                if bird && x>0.68 && x<0.79 && abs(y-0.37)<(0.79-x)*0.45 { color=SIMD3(245,150,35) }
                if cat && (ellipse(x,y,0.44,0.37,0.025,0.018)<1 || ellipse(x,y,0.56,0.37,0.025,0.018)<1) { color=SIMD3(15,25,18) }
                if snake && ellipse(x,y,0.88,0.68+0.09*sin(0.86*17+phase)-0.018,0.012,0.012)<1 { color=SIMD3(12,15,10) }
                color += SIMD3(repeating: noise*(detailed ? 18 : 5))
                let k=(j*n+i)*4
                for channel in 0..<3 { pixels[k+channel]=UInt8(max(0,min(255,color[channel]))) }
            }
        }
        let data = Data(pixels)
        guard let provider = CGDataProvider(data: data as CFData),
              let image = CGImage(width:n,height:n,bitsPerComponent:8,bitsPerPixel:32,bytesPerRow:n*4,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGBitmapInfo(rawValue:CGImageAlphaInfo.noneSkipLast.rawValue),provider:provider,decode:nil,shouldInterpolate:true,intent:.defaultIntent) else { return UIImage() }
        return UIImage(cgImage:image)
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

struct LocalAccountView: View {
    @State private var email = ""
    @State private var password = ""
    @State private var creating = false
    @State private var active = ""
    @State private var status = ""
    private func query(_ account: String) -> [String: Any] {
        [kSecClass as String:kSecClassGenericPassword, kSecAttrService as String:"PiriquitoAI.LocalAccounts", kSecAttrAccount as String:account]
    }
    private func digest(_ password: String, salt: Data) -> Data {
        var data = salt + Data(password.utf8)
        for _ in 0..<20000 { data = Data(SHA256.hash(data:data)) }
        return data
    }
    private func submit() {
        let account = email.trimmingCharacters(in:.whitespacesAndNewlines).lowercased()
        guard account.contains("@"), password.count >= 8 else { status = "Informe e-mail e senha de pelo menos 8 caracteres."; return }
        var q = query(account)
        if creating {
            var salt = Data(count:32)
            let result = salt.withUnsafeMutableBytes { (buffer: UnsafeMutableRawBufferPointer) -> Int32 in
                guard let address = buffer.baseAddress else { return errSecParam }
                return SecRandomCopyBytes(kSecRandomDefault, 32, address)
            }
            guard result == errSecSuccess else { status = "Erro ao criar conta."; return }
            q[kSecValueData as String] = salt + digest(password,salt:salt)
            q[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
            guard SecItemAdd(q as CFDictionary,nil) == errSecSuccess else { status = "Conta existente ou erro de armazenamento."; return }
        } else {
            q[kSecReturnData as String] = true
            q[kSecMatchLimit as String] = kSecMatchLimitOne
            var item: CFTypeRef?
            guard SecItemCopyMatching(q as CFDictionary,&item) == errSecSuccess, let stored = item as? Data, stored.count == 64, digest(password,salt:Data(stored.prefix(32))) == Data(stored.suffix(32)) else { status = "E-mail ou senha incorretos."; return }
        }
        active = account
        password = ""
        status = ""
    }
    var body: some View {
        NavigationStack {
            Form {
                if active.isEmpty {
                    Section("Conta local neste iPhone") {
                        TextField("E-mail",text:$email).keyboardType(.emailAddress).textInputAutocapitalization(.never).autocorrectionDisabled()
                        SecureField("Senha",text:$password)
                        Button(creating ? "Criar conta" : "Entrar",action:submit)
                        Button(creating ? "Já tenho conta" : "Criar nova conta") { creating.toggle(); status = "" }
                        Text(status).font(.caption)
                    }
                    Text("Sem verificação de e-mail, recuperação de senha ou sincronização.").font(.caption)
                } else {
                    Section("Meu perfil") {
                        Text(active)
                        Button("Sair") { active = ""; password = "" }
                    }
                }
            }.navigationTitle("Piriquito Conta")
        }
    }
}

struct GitHubRun: Decodable, Identifiable {
    let id: Int
    let status: String
    let conclusion: String?
    let html_url: URL
}

struct GitHubRunsResponse: Decodable {
    let workflow_runs: [GitHubRun]
}

struct AppCreatorView: View {
    @State private var name = ""
    @State private var theme = ""
    @State private var githubToken = ""
    @State private var running = false
    @State private var status = ""
    @State private var latestRun: GitHubRun?
    @Environment(\.openURL) private var openURL
    private let repo = "professorakarinygeo-cloud/Piriquito-AI"
    private let workflowName = "create-illustrated-app.yml"
    private var workflow: URL {
        URL(string: "https://github.com/\(repo)/actions/workflows/\(workflowName)")!
    }

    private func apiRequest(path: String, method: String = "GET", body: Data? = nil) -> URLRequest {
        var request = URLRequest(url: URL(string: "https://api.github.com/repos/\(repo)/\(path)")!)
        request.httpMethod = method
        request.timeoutInterval = 25
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("2022-11-28", forHTTPHeaderField: "X-GitHub-Api-Version")
        request.setValue("PiriquitoAI-iOS-AppCreator", forHTTPHeaderField: "User-Agent")
        request.setValue("Bearer \(githubToken)", forHTTPHeaderField: "Authorization")
        if body != nil { request.setValue("application/json", forHTTPHeaderField: "Content-Type") }
        request.httpBody = body
        return request
    }

    @MainActor private func startBuild() async {
        let token = githubToken.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !token.isEmpty, !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              !theme.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            status = "Informe o nome, a descrição e um token GitHub válido."
            return
        }
        running = true
        defer { running = false }
        do {
            let payload: [String: Any] = [
                "ref": "main",
                "inputs": [
                    "app_name": String(name.prefix(80)),
                    "theme": String(theme.prefix(2000))
                ]
            ]
            let body = try JSONSerialization.data(withJSONObject: payload)
            let request = apiRequest(path: "actions/workflows/\(workflowName)/dispatches", method: "POST", body: body)
            let (_, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse else {
                status = "Resposta inválida do GitHub."
                return
            }
            if http.statusCode == 204 {
                status = "Solicitação enviada ao GitHub! Abra a execução mais recente para acompanhar e baixar o ZIP."
                githubToken = ""
                latestRun = nil
                openURL(workflow)
            } else if http.statusCode == 401 {
                status = "Token inválido ou expirado. Gere um novo token com acesso ao repositório."
            } else if http.statusCode == 403 {
                status = "Permissão negada. Para iniciar Actions, o token precisa de Actions: Read and write neste repositório."
            } else {
                status = "GitHub respondeu HTTP \(http.statusCode). Confira Actions e as permissões."
            }
        } catch {
            status = "Falha de conexão: \(error.localizedDescription)"
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Seu aplicativo ilustrado") {
                    TextField("Nome do aplicativo", text: $name)
                    TextField("Tema e descrição", text: $theme, axis: .vertical)
                    SecureField("Token GitHub (não é salvo)", text: $githubToken)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    Button(running ? "Enviando ao GitHub…" : "Criar aplicativo IPA") {
                        Task { await startBuild() }
                    }
                    .disabled(running || name.isEmpty || theme.isEmpty || githubToken.isEmpty)
                    if running { ProgressView("Solicitando compilação…") }
                    if !status.isEmpty { Text(status).font(.caption) }
                }
                Section("Compilações e downloads") {
                    Link("Abrir GitHub Actions", destination: workflow)
                    Text("Quando o workflow terminar, abra a execução e baixe o arquivo IllustratedApp-project-and-IPA em Artifacts.")
                    Text("O IPA é gerado sem assinatura. Para instalar no iPhone será necessário assiná-lo e ter provisionamento válido.")
                }
                Section("Privacidade") {
                    Text("Um secret salvo no GitHub Actions é usado apenas pelos workflows: ele não pode ser lido pelo aplicativo no iPhone. Este campo envia o token diretamente à API do GitHub, somente ao tocar no botão, sem gravá-lo no app.")
                    Text("Use um token novo com acesso apenas a este repositório e permissão Actions: Read and write. Não compartilhe o token e revogue os antigos.")
                }
            }
            .navigationTitle("Criar app")
        }
    }
}


struct HistoricalRestoreView: View {
    @State private var selection: PhotosPickerItem?
    @State private var original: UIImage?
    @State private var restored: UIImage?
    @State private var place = ""
    @State private var year = ""
    @State private var status = ""
    @State private var busy = false
    @State private var references: [HistoricalReference] = []
    @State private var colorPhotos: [ColorReference] = []
    @State private var tint = false
    @State private var chosenColor = Color(red: 0.75, green: 0.65, blue: 0.5)
    struct ColorReference: Identifiable {
        let id = UUID()
        let title: String
        let url: URL
        let image: UIImage
    }
    struct HistoricalReference: Identifiable {
        let id = UUID()
        let title: String
        let url: URL
        let extract: String
    }
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Restauração Histórica").font(.title.bold())
                    Text("Melhore fotos antigas e pesquise referências da época. Cores estimadas não são comprovação histórica.").font(.caption)
                    PhotosPicker(selection: $selection, matching: .images) {
                        Label("Enviar fotografia antiga", systemImage: "photo.badge.plus")
                    }.buttonStyle(.borderedProminent)
                    if let original {
                        Text("Original").font(.headline)
                        Image(uiImage: original).resizable().scaledToFit()
                    }
                    TextField("Igreja, casarão ou cidade", text: $place).textFieldStyle(.roundedBorder)
                    TextField("Ano ou época aproximada", text: $year).textFieldStyle(.roundedBorder)
                    Toggle("Tonalização experimental", isOn: $tint)
                    if tint { ColorPicker("Cor estimada (ajuste manual)", selection: $chosenColor) }
                    Button("Pesquisar e restaurar") { Task { await restore() } }
                        .buttonStyle(.borderedProminent).disabled(original == nil || busy)
                    Button("Pesquisar e colorir") { Task { await searchColors() } }
                        .buttonStyle(.borderedProminent).disabled(original == nil || place.isEmpty || busy)
                    ForEach(colorPhotos) { ref in
                        Image(uiImage: ref.image).resizable().scaledToFit()
                        Link(ref.title, destination: ref.url).font(.caption)
                        Button("Aplicar cores desta referência") { applyColors(ref.image) }.disabled(busy)
                    }
                    if busy { ProgressView() }
                    Text(status).font(.caption)
                    if let restored {
                        Text("Resultado").font(.headline)
                        Image(uiImage: restored).resizable().scaledToFit()
                        Button("Salvar no Fotos") {
                            PHPhotoLibrary.requestAuthorization(for: .addOnly) { permission in
                                if permission == .authorized || permission == .limited {
                                    UIImageWriteToSavedPhotosAlbum(restored, nil, nil, nil)
                                }
                            }
                        }.buttonStyle(.bordered)
                    }
                    ForEach(references) { ref in
                        VStack(alignment: .leading) {
                            Link(ref.title, destination: ref.url)
                            Text(ref.extract).font(.caption)
                        }
                    }
                }.padding()
            }.navigationTitle("Restaurar fotos")
            .onChange(of: selection) { item in
                Task {
                    if let data = try? await item?.loadTransferable(type: Data.self), let image = UIImage(data: data) {
                        original = image
                        restored = nil
                        references = []
                        colorPhotos = []
                        status = ""
                        if place.isEmpty, let cg = image.cgImage {
                            let request = VNRecognizeTextRequest()
                            try? VNImageRequestHandler(cgImage: cg).perform([request])
                            if let line = request.results?.first?.topCandidates(1).first?.string {
                                status = "Texto detectado: " + line + ". Informe ou confirme o local."
                            }
                        }
                    }
                }
            }
        }
    }
    @MainActor private func restore() async {
        guard let original else { return }
        busy = true
        defer { busy = false }
        references = []
        status = "Tratando imagem e buscando referências..."
        let maxSide = max(original.size.width, original.size.height)
        let scale = min(2.0, 2400.0 / max(1, maxSide))
        let size = CGSize(width: original.size.width * scale, height: original.size.height * scale)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let normalized = UIGraphicsImageRenderer(size: size, format: format).image { _ in
            original.draw(in: CGRect(origin: .zero, size: size))
        }
        if let input = CIImage(image: normalized) {
            let noise = CIFilter.noiseReduction()
            noise.inputImage = input
            noise.noiseLevel = 0.025
            noise.sharpness = 0.4
            let sharp = CIFilter.sharpenLuminance()
            sharp.inputImage = noise.outputImage ?? input
            sharp.sharpness = 0.35
            var output = sharp.outputImage ?? input
            if tint {
                let filter = CIFilter.colorMonochrome()
                filter.inputImage = output
                filter.color = CIColor(color: UIColor(chosenColor))
                filter.intensity = 0.65
                output = filter.outputImage ?? output
            }
            if let cg = CIContext().createCGImage(output, from: input.extent) {
                restored = UIImage(cgImage: cg)
            }
        }
        let query = (place + " " + year).trimmingCharacters(in: .whitespacesAndNewlines)
        if !query.isEmpty {
            var parts = URLComponents(string: "https://pt.wikipedia.org/w/api.php")!
            parts.queryItems = ["action":"query","generator":"search","gsrsearch":query,"gsrlimit":"5","prop":"extracts|info","exintro":"1","explaintext":"1","inprop":"url","format":"json"].map { URLQueryItem(name: $0.key, value: $0.value) }
            if let url = parts.url {
                do {
                    var req = URLRequest(url: url, timeoutInterval: 20)
                    req.setValue("PiriquitoAI/4.0 (historical research)", forHTTPHeaderField: "User-Agent")
                    let (data, _) = try await URLSession.shared.data(for: req)
                    if let root = try JSONSerialization.jsonObject(with: data) as? [String:Any], let q = root["query"] as? [String:Any], let pages = q["pages"] as? [String:Any] {
                        references = pages.values.compactMap { value in
                            guard let p = value as? [String:Any], let title = p["title"] as? String, let link = p["fullurl"] as? String, let url = URL(string: link) else { return nil }
                            return HistoricalReference(title: title, url: url, extract: String((p["extract"] as? String ?? "").prefix(1000)))
                        }
                    }
                } catch { }
            }
            var commons = URLComponents(string: "https://commons.wikimedia.org/w/index.php")!
            commons.queryItems = [URLQueryItem(name: "search", value: query), URLQueryItem(name: "title", value: "Special:MediaSearch"), URLQueryItem(name: "type", value: "image")]
            if let url = commons.url { references.append(HistoricalReference(title: "Pesquisar fotografias no Wikimedia Commons", url: url, extract: "Compare imagens datadas e fontes antes de escolher as cores.")) }
        }
        status = "Tratamento local concluído. A tonalização é opcional e manual; as cores originais não foram verificadas. Detalhes perdidos não são recuperados com certeza."
    }
}

extension HistoricalRestoreView {
    @MainActor private func searchColors() async {
        busy = true
        defer { busy = false }
        colorPhotos = []
        status = "Buscando fotos coloridas no Wikimedia Commons…"
        var parts = URLComponents(string: "https://commons.wikimedia.org/w/api.php")!
        parts.queryItems = ["action":"query","generator":"search","gsrsearch":place+" filetype:bitmap","gsrnamespace":"6","gsrlimit":"12","prop":"imageinfo","iiprop":"url","iiurlwidth":"640","format":"json"].map { URLQueryItem(name:$0.key,value:$0.value) }
        guard let url = parts.url else { return }
        do {
            var req = URLRequest(url:url,timeoutInterval:25)
            req.setValue("PiriquitoAI/4.1 (reference color research)",forHTTPHeaderField:"User-Agent")
            let (data, _) = try await URLSession.shared.data(for:req)
            if let root = try JSONSerialization.jsonObject(with:data) as? [String:Any], let q = root["query"] as? [String:Any], let pages = q["pages"] as? [String:Any] {
                for p in pages.values.compactMap({ $0 as? [String:Any] }).sorted(by: { ($0["index"] as? Int ?? 99) < ($1["index"] as? Int ?? 99) }) {
                    guard let info = (p["imageinfo"] as? [[String:Any]])?.first, let thumb = info["thumburl"] as? String, let u = URL(string:thumb), u.host == "upload.wikimedia.org", let source = info["descriptionurl"] as? String, let link = URL(string:source) else { continue }
                    var request = URLRequest(url:u,timeoutInterval:15)
                    request.setValue("PiriquitoAI/4.1 (reference color research)",forHTTPHeaderField:"User-Agent")
                    guard let (bytes, _) = try? await URLSession.shared.data(for:request), let image = UIImage(data:bytes), let pixels = raster(image,64,64) else { continue }
                    var colorful = 0
                    for i in stride(from:0,to:pixels.count,by:4) {
                        let r = Int(pixels[i]), g = Int(pixels[i+1]), b = Int(pixels[i+2])
                        if max(r,max(g,b))-min(r,min(g,b)) > 22 { colorful += 1 }
                    }
                    if colorful > 250 { colorPhotos.append(ColorReference(title:p["title"] as? String ?? "Referência",url:link,image:image)) }
                    if colorPhotos.count >= 5 { break }
                }
            }
            if let first = colorPhotos.first {
                applyColors(first.image)
            } else { status = "Nenhuma referência colorida encontrada. Tente outro nome." }
        } catch { status = "Erro na pesquisa: " + error.localizedDescription }
    }
    private func raster(_ image: UIImage,_ w:Int,_ h:Int) -> [UInt8]? {
        let normalized = UIGraphicsImageRenderer(size:CGSize(width:CGFloat(w),height:CGFloat(h)),format: {
            let f = UIGraphicsImageRendererFormat(); f.scale = 1; return f
        }()).image { _ in image.draw(in:CGRect(x:0,y:0,width:CGFloat(w),height:CGFloat(h))) }
        guard let cg = normalized.cgImage else { return nil }
        var bytes = [UInt8](repeating:0,count:w*h*4)
        let ok = bytes.withUnsafeMutableBytes { buffer -> Bool in
            guard let ctx = CGContext(data:buffer.baseAddress,width:w,height:h,bitsPerComponent:8,bytesPerRow:w*4,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
            ctx.draw(cg,in:CGRect(x:0,y:0,width:CGFloat(w),height:CGFloat(h)))
            return true
        }
        return ok ? bytes : nil
    }
    @MainActor private func applyColors(_ reference: UIImage) {
        guard let original else { return }
        let scale = min(1,1200/max(1,max(original.size.width,original.size.height)))
        let w = max(1,Int(original.size.width*scale)), h = max(1,Int(original.size.height*scale))
        guard var target = raster(original,w,h), let ref = raster(reference,128,128) else { status = "Não foi possível ler os pixels."; return }
        // Transfer chroma from nearby reference patches with similar luminance.
        for y in 0..<h {
            for x in 0..<w {
                let i = (y*w+x)*4
                let l = 0.299*Double(target[i])+0.587*Double(target[i+1])+0.114*Double(target[i+2])
                let rx = x*127/max(1,w-1), ry = y*127/max(1,h-1)
                var cr = 0.0, cb = 0.0, total = 0.0
                for yy in stride(from:max(0,ry-12),through:min(127,ry+12),by:4) {
                    for xx in stride(from:max(0,rx-12),through:min(127,rx+12),by:4) {
                        let j = (yy*128+xx)*4
                        let r = Double(ref[j]), g = Double(ref[j+1]), b = Double(ref[j+2])
                        let rl = 0.299*r+0.587*g+0.114*b
                        let dist = Double((xx-rx)*(xx-rx)+(yy-ry)*(yy-ry))
                        let weight = exp(-dist/90-abs(l-rl)/18)
                        cr += (r-rl)*weight; cb += (b-rl)*weight; total += weight
                    }
                }
                let red = cr/max(0.000001,total), blue = cb/max(0.000001,total)
                let green = -(0.299*red+0.114*blue)/0.587
                for (c,v) in [red,green,blue].enumerated() { target[i+c] = UInt8(max(0,min(255,l+v))) }
                target[i+3] = 255
            }
        }
        if let provider = CGDataProvider(data:Data(target) as CFData), let cg = CGImage(width:w,height:h,bitsPerComponent:8,bitsPerPixel:32,bytesPerRow:w*4,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGBitmapInfo(rawValue:CGImageAlphaInfo.premultipliedLast.rawValue),provider:provider,decode:nil,shouldInterpolate:true,intent:.defaultIntent) {
            restored = UIImage(cgImage:cg)
            status = "Colorização experimental por transferência de cores. Escolha uma foto do mesmo ângulo para melhorar o resultado. Não há reconhecimento semântico nem garantia histórica."
        }
    }
}

private struct RewardsBalanceView: View {
    @State private var balance: String?
    @State private var loading = false
    @State private var errorMessage: String?
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    VStack(alignment: .leading, spacing: 10) {
                        Label("Saldo disponível", systemImage: "wallet.pass")
                        Text(balance ?? "—").font(.largeTitle.bold()).monospacedDigit()
                        Text("Créditos virtuais confirmados").font(.subheadline)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(24)
                    .foregroundStyle(.white)
                    .background(Color.indigo, in: RoundedRectangle(cornerRadius: 22))
                    if loading { ProgressView("Consultando saldo…") }
                    if let errorMessage { Text(errorMessage).foregroundStyle(.secondary) }
                    Button { Task { await refresh() } } label: {
                        Label("Atualizar saldo", systemImage: "arrow.clockwise")
                    }.buttonStyle(.borderedProminent).disabled(loading)
                    Text("As recompensas confirmadas são vinculadas à sua conta. Saques e pagamentos em dinheiro ainda não estão disponíveis.")
                        .font(.footnote).foregroundStyle(.secondary)
                }.padding()
            }
            .navigationTitle("Piriquito Rewards")
            .task { await refresh() }
            .refreshable { await refresh() }
        }
    }
    @MainActor private func refresh() async {
        guard !loading else { return }
        loading = true
        balance = nil
        errorMessage = nil
        defer { loading = false }
        do {
            guard let user = Auth.auth().currentUser, user.isEmailVerified else {
                errorMessage = "Entre com uma conta de e-mail confirmado."
                return
            }
            let token = try await user.getIDToken()
            var request = URLRequest(url: URL(string: "https://piriquito-ai.professorakarinygeo.workers.dev/rewards/balance")!, timeoutInterval: 20)
            request.setValue("Bearer " + token, forHTTPHeaderField: "Authorization")
            let (data, response) = try await URLSession.shared.data(for: request)
            guard Auth.auth().currentUser?.uid == user.uid,
                  (response as? HTTPURLResponse)?.statusCode == 200,
                  let result = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let value = result["balance"] as? String else {
                errorMessage = "Saldo indisponível. Tente novamente."
                return
            }
            balance = value
        } catch { errorMessage = "Não foi possível consultar o saldo." }
    }
}


private struct PiriquitoStoreListing: Codable, Identifiable {
    let id: String
    let name: String
    let description: String
    let priceCents: Int
    let iconURL: URL?
}

private struct PiriquitoStoreView: View {
    @State private var listings: [PiriquitoStoreListing] = []
    @State private var search = ""
    @State private var filter = 0
    @State private var loading = false
    @State private var error = false
    private var visible: [PiriquitoStoreListing] {
        listings.filter { item in
            (filter == 0 || (filter == 1 && item.priceCents == 0) || (filter == 2 && item.priceCents > 0)) &&
            (search.isEmpty || item.name.localizedCaseInsensitiveContains(search) || item.description.localizedCaseInsensitiveContains(search))
        }
    }
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 8) {
                        Image(systemName: "storefront.fill").font(.largeTitle)
                        Text("Piriquito Store").font(.largeTitle.bold())
                        Text("Descubra aplicativos da comunidade.")
                    }.frame(maxWidth: .infinity, alignment: .leading).padding(24)
                        .foregroundStyle(.white)
                        .background(LinearGradient(colors: [.indigo, .purple], startPoint: .topLeading, endPoint: .bottomTrailing))
                        .clipShape(RoundedRectangle(cornerRadius: 22))
                    Picker("Categoria", selection: $filter) {
                        Text("Todos").tag(0)
                        Text("Grátis").tag(1)
                        Text("Pagos").tag(2)
                    }.pickerStyle(.segmented)
                    if loading { ProgressView("Carregando loja…") }
                    else if error {
                        Text("Não foi possível carregar a loja.")
                        Button("Tentar novamente") { Task { await load() } }
                    } else if visible.isEmpty {
                        VStack(spacing: 12) {
                            Image(systemName: "shippingbox").font(.system(size: 42)).foregroundStyle(.secondary)
                            Text(listings.isEmpty ? "Nenhum aplicativo publicado ainda" : "Nenhum resultado").font(.headline)
                            Text("Os aplicativos aprovados aparecerão aqui. Crie um app no Chat e solicite publicação.").font(.subheadline).foregroundStyle(.secondary)
                        }.frame(maxWidth: .infinity).padding(24)
                    }
                    ForEach(visible) { item in
                        NavigationLink {
                            VStack(alignment: .leading, spacing: 16) {
                                Text(item.name).font(.largeTitle.bold())
                                Text(item.description)
                                Text(price(item)).font(.title2.bold())
                                Text("Downloads e pagamentos ainda indisponíveis.").foregroundStyle(.secondary)
                                Spacer()
                            }.padding().navigationTitle("Aplicativo")
                        } label: {
                            HStack(spacing: 14) {
                                Image(systemName: "app.fill").font(.system(size: 42)).foregroundStyle(.indigo)
                                VStack(alignment: .leading) {
                                    Text(item.name).font(.headline)
                                    Text(item.description).font(.caption).lineLimit(2).foregroundStyle(.secondary)
                                }
                                Spacer()
                                Text(price(item)).font(.subheadline.bold())
                            }.padding().background(.thinMaterial).clipShape(RoundedRectangle(cornerRadius: 16))
                        }.buttonStyle(.plain)
                    }
                }.padding()
            }.navigationTitle("Loja").searchable(text: $search, prompt: "Buscar aplicativos")
                .task { await load() }.refreshable { await load() }
        }
    }
    private func price(_ item: PiriquitoStoreListing) -> String {
        item.priceCents == 0 ? "Grátis" : (Double(item.priceCents)/100).formatted(.currency(code: "BRL"))
    }
    @MainActor private func load() async {
        loading = true
        error = false
        defer { loading = false }
        do {
            let url = URL(string: "https://professorakarinygeo-cloud.github.io/Piriquito-AI/store-catalog.json")!
            let (data, response) = try await URLSession.shared.data(from: url)
            guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
            listings = try JSONDecoder().decode([PiriquitoStoreListing].self, from: data).filter { $0.priceCents >= 0 }
        } catch { self.error = true }
    }
}
