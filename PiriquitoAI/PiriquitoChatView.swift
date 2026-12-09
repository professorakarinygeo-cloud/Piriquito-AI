import SwiftUI
import Vision
import ImageIO
import CoreTransferable
import UniformTypeIdentifiers
import PhotosUI
import UIKit
import FirebaseAuth
import WebKit

private struct PiriquitoPhotoFile: Transferable {
    let url: URL
    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(contentType: .image) { item in
            SentTransferredFile(item.url)
        } importing: { received in
            let destination = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
            try FileManager.default.copyItem(at: received.file, to: destination)
            return Self(url: destination)
        }
    }
}

private struct PiriquitoMessage: Identifiable {
    let id = UUID()
    let text: String
    let fromUser: Bool
}

private struct PiriquitoAppPlan {
    var name = ""
    var purpose = ""
    var features = ""
    var screens = ""
    var appearance = ""
    var colors = ""
    var accounts = ""
    var storeListing = false
    var storePriceCents = 0

    func preview(hasLogo: Bool) -> String {
        """
        📱 Nome: \(name)
        🎯 Objetivo: \(purpose)
        ⚙️ Funções desejadas: \(features)
        📄 Telas: \(screens)
        🎨 Estilo: \(appearance)
        🌈 Cores: \(colors)
        👥 Contas: \(accounts)
        🏪 Piriquito Store: \(storeListing ? (storePriceCents == 0 ? "Grátis" : String(format: "R$ %.2f", Double(storePriceCents)/100)) : "Não publicar")
        🖼️ Logo: \(hasLogo ? "foto anexada" : "padrão")

        O gerador atual cria um protótipo iOS ilustrado com este briefing, galeria e anotações. Funções avançadas como login real, pagamentos, IA ou chat entre pessoas ainda não são implementadas automaticamente.

        Digite CRIAR para iniciar a compilação, RECOMEÇAR para refazer as perguntas ou CANCELAR.
        """
    }

    var summary: String {
        """
        Objetivo: \(purpose)
        Funções solicitadas: \(features)
        Telas: \(screens)
        Estilo: \(appearance)
        Cores: \(colors)
        Contas: \(accounts)
        """
    }
}

struct PiriquitoChatView: View {
    private enum Step: Equatable {
        case idle, name, purpose, features, screens, appearance, colors, accounts, logo, store, price, confirm, authorize, sending
    }

    private let repo = "professorakarinygeo-cloud/Piriquito-AI"
    private let workflowFile = "create-illustrated-app.yml"

    @State private var secretEffect: String? = nil
    @State private var secretRun = UUID()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var showRewards = false
    @AppStorage("piriquito.mining.panel.wasOpened") private var showMiningLink = false
    @State private var miningConsent = false
    @Environment(\.scenePhase) private var miningScenePhase
    @State private var input = ""
    @State private var conversation: [PiriquitoMessage] = [
        PiriquitoMessage(text: "Olá! 🐦 Sou o Piriquito Chat. Para criar um aplicativo, diga por exemplo: «Crie um app de calopsitas». Vou perguntar sobre as funções, o visual e a logo antes de compilar.", fromUser: false)
    ]
    @State private var step: Step = .idle
    @State private var plan = PiriquitoAppPlan()
    @State private var photo: PhotosPickerItem?
    @State private var analyzingPhoto = false
    @State private var photoAnalysis: String?
    @State private var photoPreview: UIImage?
    @State private var logoJpegBase64 = ""
    @State private var ownerToken = ""
    @State private var requestInFlight = false
    @State private var submitted = false
    @State private var lastWorkflowURL: URL?

    private var workflowURL: URL {
        URL(string: "https://github.com/\(repo)/actions/workflows/\(workflowFile)")!
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 8) {
                ScrollViewReader { scroll in
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 12) {
                            ForEach(conversation) { line in
                                HStack {
                                    if line.fromUser { Spacer(minLength: 45) }
                                    Text(line.text)
                                        .padding(12)
                                        .foregroundStyle(.white)
                                        .background(line.fromUser ? Color.blue : Color.indigo)
                                        .clipShape(RoundedRectangle(cornerRadius: 15))
                                    if !line.fromUser { Spacer(minLength: 45) }
                                }
                                .id(line.id)
                            }
                            if let photoPreview {
                                HStack {
                                    Spacer()
                                    Image(uiImage: photoPreview)
                                        .resizable()
                                        .scaledToFit()
                                        .frame(maxWidth: 180, maxHeight: 180)
                                        .clipShape(RoundedRectangle(cornerRadius: 12))
                                }
                            }
                            if analyzingPhoto { ProgressView("Analisando foto…") }
                            if step == .authorize {
                                authorizationControls
                            }
                            if step == .sending {
                                ProgressView("Enviando solicitação para o GitHub…")
                                    .padding(12)
                            }
                            if showMiningLink {
                                VStack(alignment: .leading, spacing: 12) {
                                    if #available(iOS 26.0, *) {
                                        PiriquitoNativeAlarmView()
                                    } else {
                                        Text("Despertador nativo disponível no iOS 26 ou superior.")
                                            .font(.caption)
                                    }
                                    Text("Painel de mineração de Bitcoin").font(.headline)
                                    Text("A mineração usa energia e pode aquecer o dispositivo. Não há garantia de ganhos. Use somente seu próprio equipamento, com autorização do responsável.").font(.caption)
                                    Text("O histórico pode ser consultado sem autorização. Para iniciar ou continuar os cálculos, autorize o uso do dispositivo e pressione Iniciar ou Continuar. Ao sair do app, os cálculos são pausados.")
                                        .font(.caption)
                                    Toggle("Autorizo a mineração neste dispositivo.", isOn: $miningConsent)
                                    PiriquitoMiningPanel(authorized: miningConsent && miningScenePhase == .active)
                                        .frame(height: 620)
                                    Button("Fechar painel") {
                                        miningConsent = false
                                        showMiningLink = false
                                    }
                                }
                                .padding(12)
                            }
                            if submitted {
                                Link("Ver compilação e baixar ZIP no GitHub", destination: lastWorkflowURL ?? workflowURL)
                                    .padding(12)
                            }
                        }
                        .padding()
                    }
                    .onChange(of: conversation.count) { _ in
                        if let id = conversation.last?.id {
                            withAnimation { scroll.scrollTo(id, anchor: .bottom) }
                        }
                    }
                }

                HStack(alignment: .bottom, spacing: 8) {
                    PhotosPicker(selection: $photo, matching: .images) {
                        Image(systemName: "plus.circle.fill")
                            .font(.title2)
                            .accessibilityLabel("Anexar foto para análise ou logo")
                    }
                    .disabled(requestInFlight || analyzingPhoto)
                    TextField("Mensagem para a Piriquito AI…", text: $input, axis: .vertical)
                        .lineLimit(1...5)
                        .textFieldStyle(.roundedBorder)
                        .submitLabel(.send)
                        .onSubmit(send)
                    Button(action: send) {
                        Image(systemName: "arrow.up.circle.fill").font(.title2)
                    }
                    .disabled(input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || requestInFlight)
                }
                .padding(.horizontal)
                .padding(.bottom, 8)
            }
            .navigationTitle("Piriquito Chat")
            .onChange(of: miningScenePhase) { phase in
                // Retain the panel's visibility across app restarts but always
                // revoke consent when the app leaves the foreground.
                if phase != .active { miningConsent = false }
            }
            .onDisappear { miningConsent = false }
            .sheet(isPresented: $showRewards) { RewardsBrowser() }
            .overlay {
                if let effect = secretEffect {
                    GeometryReader { geo in
                        TimelineView(.animation) { timeline in
                            let t = timeline.date.timeIntervalSinceReferenceDate
                            ZStack {
                                if effect == "🐱" {
                                    Color.pink.opacity(0.16)
                                }
                                ForEach(0..<16) { i in
                                    Text(effect)
                                        .font(.system(size: 32))
                                        .position(
                                            x: geo.size.width * (reduceMotion ? Double(i % 4 + 1) / 5 : (sin(t * 0.8 + Double(i)) + 1) / 2),
                                            y: geo.size.height * (reduceMotion ? Double(i / 4 + 1) / 5 : (cos(t * 0.6 + Double(i) * 2) + 1) / 2)
                                        )
                                }
                            }
                        }
                    }
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                }
            }
            .onChange(of: photo) { selected in
                guard let selected else { return }
                Task { await loadPhoto(selected); photo = nil }
            }
        }
    }

    private var authorizationControls: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Teste privado do servidor")
                .font(.headline)
            Text("Somente o proprietário pode testar esta versão. Digite a chave BUILD_ACCESS_KEY do Cloudflare. Não use seu token GitHub.")
                .font(.caption)
            SecureField("Chave de teste do servidor", text: $ownerToken)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .textFieldStyle(.roundedBorder)
            Button("Autorizar e iniciar compilação") {
                Task { await submitApp() }
            }
            .buttonStyle(.borderedProminent)
            .disabled(ownerToken.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || requestInFlight)
        }
        .padding(12)
        .background(Color.secondary.opacity(0.12))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func message(_ text: String, fromUser: Bool = false) {
        conversation.append(PiriquitoMessage(text: text, fromUser: fromUser))
    }

    private func normalize(_ text: String) -> String {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
            .lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func startsAppRequest(_ text: String) -> Bool {
        let lower = normalize(text)
        return ["crie um app", "criar app", "cria um app", "quero um app",
                "criar aplicativo", "crie um aplicativo", "cria um aplicativo",
                "quero um aplicativo", "fazer um aplicativo", "faca um aplicativo",
                "gerar ipa", "desenvolva um app"].contains(where: lower.contains)
    }

    private func beginWizard(_ idea: String) {
        plan = PiriquitoAppPlan()
        plan.purpose = idea
        logoJpegBase64 = ""
        photoPreview = nil
        submitted = false
        lastWorkflowURL = nil
        step = .name
        message("Vamos criar seu aplicativo! 🐦 Primeiro: qual será o nome dele?")
    }

    private func send() {
        let value = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty, !requestInFlight else { return }
        input = ""
        message(value, fromUser: true)
        let normalized = normalize(value)
        switch normalized {
        case "/ganhar", "<script> /ganhar", "<script>/ganhar":
            message("₿ Mineração solo experimental. Autorize abaixo para carregar o painel dentro do chat. Informe seu endereço público BTC e confirme o início no painel. Pode consumir energia e aquecer o aparelho. Não há garantia de recompensa; hashes não são saldo BTC.")
            showMiningLink = true
            return
        case "/ofertas":
            showRewards = true
            return
        case "/saldo":
            Task { await fetchRewardsBalance() }
            return
        case "/extrato":
            message("Extrato indisponível até a ativação do registro de transações verificadas.")
            return
        case "/sacar":
            message("Saques ainda indisponíveis. O cadastro financeiro deve ser feito pelo responsável autorizado, fora do repositório público.")
            return
        default:
            break
        }
        let secrets = ["kiwikito": "🦜", "bibihhhhhh": "🐱", "teddy": "🪶", "amora": "🐥", "mwezi": "🐍", "piricoins": "🪙", "pirinatal": "❄️", "pirimemz": "🪟"]
        if step == .idle, let effect = secrets[normalized] {
            secretEffect = effect
            let run = UUID()
            secretRun = run
            message("Easter egg descoberto! " + effect)
            Task { @MainActor in
                try? await Task.sleep(nanoseconds: 6_000_000_000)
                if secretRun == run { secretEffect = nil }
            }
            return
        }

        if normalized == "cancelar" {
            step = .idle
            message("Criação cancelada. Quando quiser, peça outro aplicativo.")
            return
        }
        if step == .idle {
            if let analysis = photoAnalysis, ["foto", "imagem", "analise", "texto", "leia", "ve", "descreva"].contains(where: normalized.contains) {
                message(analysis)
                return
            }
            if startsAppRequest(value) {
                beginWizard(value)
            } else {
                Task {
                    let researched = await researchAnswer(value)
                    message(researched ?? "Recebi: \(value). Posso ajudar a planejar um aplicativo. Diga «Crie um aplicativo…» para começar. Este chat local ainda não tem um modelo de linguagem geral.")
                }
            }
            return
        }
        if normalized == "recomecar" || normalized == "refazer" {
            beginWizard("Novo aplicativo")
            return
        }

        switch step {
        case .name:
            plan.name = String(value.prefix(80))
            step = .purpose
            message("Qual é a finalidade do \(plan.name)? Para quem ele será feito?")
        case .purpose:
            plan.purpose = String(value.prefix(1500))
            step = .features
            message("Quais funções você quer? Pode listar várias: galeria, pesquisa, chat, cadastro, mapas, notas, loja, IA etc. Descreva o comportamento desejado.")
        case .features:
            plan.features = String(value.prefix(1500))
            step = .screens
            message("Quais telas o aplicativo terá? Ex.: Início, Galeria, Perfil, Configurações. O que deve aparecer em cada uma?")
        case .screens:
            plan.screens = String(value.prefix(1200))
            step = .appearance
            message("Qual estilo você prefere: futurista, minimalista, divertido, realista ou outro? Conte os detalhes.")
        case .appearance:
            plan.appearance = String(value.prefix(800))
            step = .colors
            message("Quais cores e fontes você deseja?")
        case .colors:
            plan.colors = String(value.prefix(500))
            step = .accounts
            message("Precisa de contas, login ou dados compartilhados? Se sim, explique. Se não, diga «não».")
        case .accounts:
            plan.accounts = String(value.prefix(500))
            step = .logo
            if !logoJpegBase64.isEmpty {
                askStore()
            } else {
                message("Agora a logo! Toque no botão + ao lado da mensagem e escolha uma foto da galeria. Se não quiser usar foto, escreva PULAR.")
            }
        case .logo:
            if ["pular", "nao", "sem foto", "sem logo"].contains(normalized) {
                logoJpegBase64 = ""
                photoPreview = nil
                askStore()
            } else {
                message("Toque no + para selecionar uma foto da galeria ou digite PULAR.")
            }
        case .store:
            if ["sim", "publicar"].contains(normalized) {
                plan.storeListing = true
                step = .price
                message("Qual será o preço em reais? Digite 0 para grátis. Comissão fixa de R$ 0,30 por venda paga, antes de taxas.")
            } else if ["nao", "pular"].contains(normalized) {
                plan.storeListing = false
                plan.storePriceCents = 0
                showConfirmation()
            } else { message("Digite SIM ou NÃO.") }
        case .price:
            let clean = value.replacingOccurrences(of: "R$", with: "").trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: ".")
            guard let amount = Decimal(string: clean, locale: Locale(identifier: "en_US_POSIX")), amount >= 0, amount <= 10000, clean.range(of: "^[0-9]+([.][0-9]{1,2})?$", options: .regularExpression) != nil else {
                message("Digite um preço válido, por exemplo 5,00 ou 0."); return
            }
            let cents = NSDecimalNumber(decimal: amount * 100).intValue
            guard cents == 0 || cents > 30 else { message("O preço pago deve ser superior a R$ 0,30."); return }
            plan.storePriceCents = cents
            showConfirmation()
        case .confirm:
            if ["criar", "confirmar", "sim", "compilar", "gerar ipa"].contains(normalized) {
                step = .authorize
                message("Teste privado: informe a chave do servidor no campo seguro. A autorização pública ainda não está disponível.")
            } else {
                message("Digite CRIAR para compilar, RECOMEÇAR para refazer ou CANCELAR.")
            }
        case .authorize:
            message("Use o campo seguro de autorização abaixo. Não envie o token pelo chat.")
        case .sending:
            message("Uma solicitação já está sendo enviada.")
        case .idle:
            break
        }
    }

    @MainActor private func fetchRewardsBalance() async {
        do {
            guard let user = Auth.auth().currentUser, user.isEmailVerified else { message("Confirme seu e-mail."); return }
            let token = try await user.getIDToken()
            var request = URLRequest(url: URL(string: "https://piriquito-ai.professorakarinygeo.workers.dev/rewards/balance")!)
            request.setValue("Bearer " + token, forHTTPHeaderField: "Authorization")
            let (data, response) = try await URLSession.shared.data(for: request)
            guard (response as? HTTPURLResponse)?.statusCode == 200,
                  let result = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let balance = result["balance"] as? String else { message("Saldo temporariamente indisponível."); return }
            message("Saldo de recompensas: " + balance + " créditos virtuais. Saques indisponíveis.")
        } catch { message("Não foi possível consultar o saldo.") }
    }

    private func askStore() {
        step = .store
        message("Quer solicitar publicação na Piriquito Store? Digite SIM ou NÃO. A loja e os pagamentos ainda estão em desenvolvimento.")
    }

    private func showConfirmation() {
        step = .confirm
        message("Confira o projeto antes da compilação:\n\n\(plan.preview(hasLogo: !logoJpegBase64.isEmpty))")
    }

    @MainActor private func loadPhoto(_ selected: PhotosPickerItem) async {
        analyzingPhoto = true
        defer { analyzingPhoto = false }
        do {
            guard let file = try await selected.loadTransferable(type: PiriquitoPhotoFile.self) else {
                message("Não consegui abrir a imagem."); return
            }
            defer { try? FileManager.default.removeItem(at: file.url) }
            let result = try await Task.detached(priority: .userInitiated) { () -> (Data, String) in
                guard let source = CGImageSourceCreateWithURL(file.url as CFURL, [kCGImageSourceShouldCache: false] as CFDictionary),
                      let cg = CGImageSourceCreateThumbnailAtIndex(source, 0, [
                        kCGImageSourceCreateThumbnailFromImageAlways: true,
                        kCGImageSourceCreateThumbnailWithTransform: true,
                        kCGImageSourceThumbnailMaxPixelSize: 2048,
                        kCGImageSourceShouldCacheImmediately: true
                      ] as CFDictionary),
                      let jpeg = UIImage(cgImage: cg).jpegData(compressionQuality: 0.85) else {
                    throw CocoaError(.fileReadCorruptFile)
                }
                let props = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any]
                let width = props?[kCGImagePropertyPixelWidth] as? Int ?? cg.width
                let height = props?[kCGImagePropertyPixelHeight] as? Int ?? cg.height
                let ocr = VNRecognizeTextRequest()
                ocr.recognitionLevel = .accurate
                ocr.recognitionLanguages = ["pt-BR", "en-US"]
                let classify = VNClassifyImageRequest()
                let handler = VNImageRequestHandler(cgImage: cg, options: [:])
                try? handler.perform([ocr])
                try? handler.perform([classify])
                let words = (ocr.results ?? []).compactMap { $0.topCandidates(1).first?.string }.joined(separator: "\n")
                let labels = (classify.results ?? []).filter { $0.confidence >= 0.15 }.prefix(5).map { $0.identifier }
                var report = "📷 Análise local da foto (\(width) × \(height) pixels)."
                if !labels.isEmpty { report += "\nPossíveis elementos (rótulos do modelo): " + labels.joined(separator: ", ") }
                if !words.isEmpty { report += "\nTexto detectado:\n" + words }
                if labels.isEmpty && words.isEmpty { report += "\nNão identifiquei texto ou elementos com confiança." }
                report += "\nAnálise aproximada; detalhes pequenos podem se perder na redução automática."
                return (jpeg, report)
            }.value
            guard let image = UIImage(data: result.0) else { return }
            photoPreview = image
            if step == .idle {
                photoAnalysis = result.1
                message(result.1)
                return
            }
            let square = UIGraphicsImageRenderer(size: CGSize(width: 256, height: 256)).image { context in
                UIColor.white.setFill()
                context.fill(CGRect(x: 0, y: 0, width: 256, height: 256))
                let scale = min(256 / max(image.size.width, 1), 256 / max(image.size.height, 1))
                let w = image.size.width * scale, h = image.size.height * scale
                image.draw(in: CGRect(x: (256-w)/2, y: (256-h)/2, width: w, height: h))
            }
            for quality in [0.63, 0.45, 0.25, 0.1] {
                if let jpeg = square.jpegData(compressionQuality: quality), jpeg.count < 38_000 {
                    logoJpegBase64 = jpeg.base64EncodedString()
                    photoPreview = square
                    message("Foto preparada automaticamente para a logo.")
                    if step == .logo { askStore() } else if step == .confirm { showConfirmation() }
                    return
                }
            }
            message("Não consegui preparar a logo para a compilação.")
        } catch { message("Não consegui processar a foto. Confira o formato e o espaço disponível.") }
    }

    private func researchAnswer(_ question: String) async -> String? {
        let cleaned = question.replacingOccurrences(
            of: "^(pesquise|o que é|quem é|me fale sobre|explique)\\s+",
            with: "",
            options: [.regularExpression, .caseInsensitive]
        ).trimmingCharacters(in: .punctuationCharacters.union(.whitespacesAndNewlines))
        guard cleaned.count > 2, cleaned.count < 300 else { return nil }
        var components = URLComponents(string: "https://pt.wikipedia.org/w/api.php")!
        components.queryItems = [
            URLQueryItem(name: "action", value: "query"),
            URLQueryItem(name: "generator", value: "search"),
            URLQueryItem(name: "gsrsearch", value: cleaned),
            URLQueryItem(name: "gsrlimit", value: "2"),
            URLQueryItem(name: "prop", value: "extracts|info"),
            URLQueryItem(name: "exintro", value: "1"),
            URLQueryItem(name: "explaintext", value: "1"),
            URLQueryItem(name: "exsentences", value: "4"),
            URLQueryItem(name: "inprop", value: "url"),
            URLQueryItem(name: "format", value: "json")
        ]
        guard let url = components.url else { return nil }
        do {
            var request = URLRequest(url: url, timeoutInterval: 15)
            request.setValue("PiriquitoAI/4.0 (Wikipedia research)", forHTTPHeaderField: "User-Agent")
            let (data, _) = try await URLSession.shared.data(for: request)
            guard let root = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let query = root["query"] as? [String: Any],
                  let pages = query["pages"] as? [String: Any] else { return nil }
            let sorted = pages.values.compactMap { $0 as? [String: Any] }
                .sorted { ($0["index"] as? Int ?? 99) < ($1["index"] as? Int ?? 99) }
            let texts = sorted.compactMap { page -> String? in
                guard let title = page["title"] as? String,
                      let body = page["extract"] as? String, !body.isEmpty,
                      let source = page["fullurl"] as? String else { return nil }
                return "\(title): \(body.prefix(900))\nFonte: \(source)"
            }
            return texts.isEmpty ? nil : "Informações da Wikipédia (CC BY-SA):\n\n" + texts.joined(separator: "\n\n")
        } catch { return nil }
    }

    @MainActor private func submitApp() async {
        let token = ownerToken.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !token.isEmpty else {
            step = .authorize
            message("Informe a chave de teste do servidor.")
            return
        }
        requestInFlight = true
        step = .sending
        message("Enviando seu projeto ao GitHub Actions…")
        defer { requestInFlight = false }

        let workflowInputs = [
            "app_name": plan.name,
            "theme": String(plan.purpose.prefix(1500)),
            "features": plan.features,
            "screens": plan.screens,
            "appearance": plan.appearance,
            "colors": plan.colors,
            "accounts": String((plan.storeListing ? "Piriquito Store: preço em centavos: \(plan.storePriceCents); comissão fixa de 30 centavos por venda paga; publicação pendente.\n" : "").appending(plan.accounts).prefix(500)),
            "logo_base64": logoJpegBase64
        ]
        do {
            var request = URLRequest(url: URL(string: "https://piriquito-ai.professorakarinygeo.workers.dev/create-app")!)
            request.httpMethod = "POST"
            request.timeoutInterval = 30
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
            request.setValue("2022-11-28", forHTTPHeaderField: "X-GitHub-Api-Version")
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try JSONSerialization.data(withJSONObject: workflowInputs)
            let (data, response) = try await URLSession.shared.data(for: request)
            let code = (response as? HTTPURLResponse)?.statusCode ?? 0
            if code == 202 {
                ownerToken = ""
                step = .idle
                submitted = true
                lastWorkflowURL = workflowURL
                message("✅ Pedido aceito pelo GitHub! A compilação do protótipo começou. Use «Ver compilação e baixar ZIP» abaixo para acompanhar. O IPA será sem assinatura.")
            } else {
                step = .authorize
                let body = String(data: data.prefix(300), encoding: .utf8) ?? ""
                if code == 401 {
                    message("Chave de teste rejeitada (401). Confira BUILD_ACCESS_KEY no Cloudflare.")
                } else if code == 403 {
                    message("Servidor recusou a autorização (403).")
                } else {
                    message("O servidor respondeu HTTP \(code). \(body)")
                }
            }
        } catch {
            step = .authorize
            message("Não foi possível conectar ao servidor: \(error.localizedDescription)")
        }
    }
}

private struct RewardsBrowser: View {
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            VStack {
                Text("Ofertas opcionais. Créditos virtuais, sem saque disponível.").font(.caption).padding()
                RewardsWebView()
            }
            .navigationTitle("Piriquito Rewards")
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Fechar") { dismiss() } } }
        }
    }
}

private struct RewardsWebView: UIViewRepresentable {
    func makeCoordinator() -> Coordinator { Coordinator() }
    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.userContentController.add(context.coordinator, name: "rewardChallenge")
        let view = WKWebView(frame: .zero, configuration: config)
        context.coordinator.view = view
        view.load(URLRequest(url: URL(string: "https://piriquito-ai.professorakarinygeo.workers.dev/rewards/challenge")!))
        return view
    }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
    static func dismantleUIView(_ uiView: WKWebView, coordinator: Coordinator) {
        uiView.configuration.userContentController.removeScriptMessageHandler(forName: "rewardChallenge")
    }
    final class Coordinator: NSObject, WKScriptMessageHandler {
        weak var view: WKWebView?
        private var busy = false
        func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
            guard message.frameInfo.isMainFrame,
                  message.frameInfo.securityOrigin.host == "piriquito-ai.professorakarinygeo.workers.dev",
                  message.frameInfo.securityOrigin.protocol == "https",
                  let token = message.body as? String, !busy else { return }
            busy = true
            Task { @MainActor in
                defer { busy = false }
                do {
                    guard let user = Auth.auth().currentUser, user.isEmailVerified else { throw URLError(.userAuthenticationRequired) }
                    let idToken = try await user.getIDToken()
                    var request = URLRequest(url: URL(string: "https://piriquito-ai.professorakarinygeo.workers.dev/rewards/ads")!)
                    request.httpMethod = "POST"
                    request.setValue("Bearer " + idToken, forHTTPHeaderField: "Authorization")
                    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
                    request.httpBody = try JSONSerialization.data(withJSONObject: ["token": token])
                    let (data, response) = try await URLSession.shared.data(for: request)
                    guard (response as? HTTPURLResponse)?.statusCode == 200,
                          let result = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                          let link = result["url"] as? String, let url = URL(string: link),
                          url.scheme == "https", url.host == "offerwall.me" else { throw URLError(.badServerResponse) }
                    view?.configuration.userContentController.removeScriptMessageHandler(forName: "rewardChallenge")
                    view?.load(URLRequest(url: url))
                } catch {
                    view?.loadHTMLString("<p>Não foi possível conectar às ofertas. Feche e tente novamente.</p>", baseURL: nil)
                }
            }
        }
    }
}


private struct PiriquitoMiningPanel: UIViewRepresentable {
    let authorized: Bool
    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        // Persistent storage is required so the miner's localStorage checkpoint
        // survives closing/reopening the app and an unexpected battery shutdown.
        // Mining computation itself still stops when iOS terminates the app.
        config.websiteDataStore = .default()
        let script = WKUserScript(
            source: "window.piriquitoNativeAllowed = false;",
            injectionTime: .atDocumentStart,
            forMainFrameOnly: true
        )
        config.userContentController.addUserScript(script)
        let view = WKWebView(frame: .zero, configuration: config)
        let url = URL(string: "https://professorakarinygeo-cloud.github.io/Piriquito-Mining-Web/luckyhash/")!
        view.navigationDelegate = context.coordinator
        context.coordinator.webView = view
        context.coordinator.authorized = authorized
        view.load(URLRequest(url: url))
        return view
    }
    func makeCoordinator() -> Coordinator { Coordinator() }

    func updateUIView(_ uiView: WKWebView, context: Context) {
        // Grant/revoke only computing permission, not visibility of the web panel.
        context.coordinator.authorized = authorized
        context.coordinator.sendPermission()
    }

    final class Coordinator: NSObject, WKNavigationDelegate {
        weak var webView: WKWebView?
        var authorized = false

        func sendPermission() {
            let allowed = authorized ? "true" : "false"
            webView?.evaluateJavaScript(
                "window.piriquitoSetNativeAuthorization && window.piriquitoSetNativeAuthorization(\(allowed))",
                completionHandler: nil
            )
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            sendPermission()
        }
    }
    static func dismantleUIView(_ uiView: WKWebView, coordinator: Coordinator) {
        coordinator.authorized = false
        coordinator.sendPermission()
        uiView.stopLoading()
        uiView.loadHTMLString("", baseURL: nil)
    }
}
