import SwiftUI

@main
struct IllustratedApp: App {
    var body: some Scene {
        WindowGroup { Gallery() }
    }
}

struct Theme: Decodable {
    let name: String
    let theme: String
    let features: String?
    let screens: String?
    let appearance: String?
    let colors: String?
    let accounts: String?
}

struct Gallery: View {
    @AppStorage("myAppNotes") private var notes = ""
    @State private var checked = Set<Int>()
    let info: Theme = {
        if let url = Bundle.main.url(forResource: "theme", withExtension: "json"),
           let data = try? Data(contentsOf: url),
           let value = try? JSONDecoder().decode(Theme.self, from: data) {
            return value
        }
        return Theme(name: "Meu aplicativo", theme: "Natureza",
                     features: "", screens: "", appearance: "Moderno",
                     colors: "Roxo", accounts: "Não")
    }()

    private var plannedFeatures: [String] {
        (info.features ?? "")
            .components(separatedBy: CharacterSet(charactersIn: ",;\n"))
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    private var symbol: String {
        let t = (info.theme + " " + (info.features ?? "")).lowercased()
        if t.contains("cobra") { return "leaf.fill" }
        if t.contains("ave") || t.contains("calopsita") || t.contains("piriquito") { return "bird.fill" }
        if t.contains("gato") || t.contains("pet") { return "pawprint.fill" }
        if t.contains("espaço") { return "moon.stars.fill" }
        if t.contains("mar") || t.contains("praia") { return "water.waves" }
        if t.contains("música") { return "music.note" }
        if t.contains("jogo") { return "gamecontroller.fill" }
        return "sparkles"
    }

    private var logo: UIImage? { UIImage(named: "Logo") }

    var body: some View {
        TabView {
            NavigationStack {
                ScrollView {
                    VStack(spacing: 18) {
                        if let logo {
                            Image(uiImage: logo)
                                .resizable()
                                .scaledToFit()
                                .frame(width: 138, height: 138)
                                .clipShape(RoundedRectangle(cornerRadius: 25))
                                .accessibilityLabel("Logo enviada pelo criador")
                        } else {
                            Image(systemName: symbol)
                                .font(.system(size: 70))
                                .foregroundStyle(.indigo)
                                .frame(width: 138, height: 138)
                        }
                        Text(info.name)
                            .font(.largeTitle.bold())
                            .multilineTextAlignment(.center)
                        Text(info.theme)
                            .multilineTextAlignment(.center)
                        Divider()
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Seu projeto").font(.title2.bold())
                            detail("Telas planejadas", info.screens)
                            detail("Aparência", info.appearance)
                            detail("Cores", info.colors)
                            detail("Contas solicitadas", info.accounts)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding()
                        .background(.indigo.opacity(0.08), in: RoundedRectangle(cornerRadius: 20))
                        Text("Esta é uma versão ilustrativa inicial. As funções avançadas pedidas no briefing ainda precisam ser desenvolvidas.")
                            .font(.caption)
                            .multilineTextAlignment(.center)
                            .foregroundStyle(.secondary)
                    }
                    .padding()
                }
                .navigationTitle("Início")
            }
            .tabItem { Label("Início", systemImage: "house.fill") }

            NavigationStack {
                ScrollView {
                    LazyVStack(spacing: 14) {
                        ForEach(0..<4, id: \.self) { index in
                            ZStack {
                                RoundedRectangle(cornerRadius: 24)
                                    .fill(LinearGradient(
                                        colors: [.indigo, .mint, .purple],
                                        startPoint: .topLeading, endPoint: .bottomTrailing))
                                ForEach(0..<8, id: \.self) { j in
                                    Circle()
                                        .fill(.white.opacity(0.12))
                                        .frame(width: CGFloat(20 + j * 9))
                                        .offset(x: CGFloat((j * 47 + index * 23) % 180 - 90),
                                                y: CGFloat((j * 31) % 100 - 50))
                                }
                                Image(systemName: symbol)
                                    .font(.system(size: 76))
                                    .foregroundStyle(.white)
                                    .rotationEffect(.degrees(Double(index * 12 - 18)))
                            }
                            .frame(height: 190)
                            .accessibilityLabel("Ilustração temática \(index + 1)")
                        }
                    }
                    .padding()
                }
                .navigationTitle("Galeria")
            }
            .tabItem { Label("Galeria", systemImage: "photo.on.rectangle") }

            NavigationStack {
                Form {
                    Section("Requisitos informados") {
                        if plannedFeatures.isEmpty {
                            Text("Nenhuma função específica informada.")
                        } else {
                            ForEach(plannedFeatures.indices, id: \.self) { index in
                                Button {
                                    if checked.contains(index) {
                                        checked.remove(index)
                                    } else {
                                        checked.insert(index)
                                    }
                                } label: {
                                    Label(plannedFeatures[index], systemImage: checked.contains(index) ? "checkmark.circle.fill" : "circle")
                                }
                            }
                        }
                    }
                    Section {
                        Text("Esta lista serve para revisar os requisitos; marcar uma função não a implementa.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .navigationTitle("Planejamento")
            }
            .tabItem { Label("Plano", systemImage: "checklist") }

            NavigationStack {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Anotações locais").font(.headline)
                    TextEditor(text: $notes)
                        .scrollContentBackground(.hidden)
                        .background(.quaternary.opacity(0.3), in: RoundedRectangle(cornerRadius: 12))
                    Text("Estas anotações são guardadas somente neste dispositivo.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding()
                .navigationTitle("Notas")
            }
            .tabItem { Label("Notas", systemImage: "note.text") }
        }
        .tint(.indigo)
    }

    @ViewBuilder
    private func detail(_ heading: String, _ content: String?) -> some View {
        if let content, !content.isEmpty {
            VStack(alignment: .leading, spacing: 3) {
                Text(heading).font(.caption.bold()).foregroundStyle(.secondary)
                Text(content)
            }
        }
    }
}
