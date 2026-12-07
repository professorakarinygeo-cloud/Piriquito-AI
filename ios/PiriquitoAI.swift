import SwiftUI
import NaturalLanguage
struct Entry: Codable, Identifiable { var id = UUID(); var role: String; var text: String }
@main struct PiriquitoAI: App { var body: some Scene { WindowGroup { Chat() } } }
struct Chat: View {
 @AppStorage("history") var history = Data()
 @State var entries: [Entry] = []
 @State var prompt = ""
 let facts = ["calopsita":"Calopsitas precisam de água fresca, alimentação equilibrada, enriquecimento e companhia.", "cobra":"Serpentes são répteis ectotérmicos. Cada espécie precisa de condições ambientais específicas.", "swift":"Swift é uma linguagem de programação usada para criar aplicativos Apple.", "fotossíntese":"Na fotossíntese, plantas utilizam luz, água e dióxido de carbono para produzir açúcares.", "piriquito":"Piriquito AI é um assistente experimental offline."]
 var body: some View {
 NavigationStack {
 VStack {
 Text("Offline • conhecimento local").font(.caption).foregroundStyle(.mint)
 ScrollView { LazyVStack(alignment:.leading) { ForEach(entries) { e in VStack(alignment:.leading) { Text(e.role).font(.caption).foregroundStyle(.mint); Text(e.text).textSelection(.enabled) }.padding().frame(maxWidth:.infinity,alignment:e.role == "Você" ? .trailing : .leading).background(.thinMaterial,in:RoundedRectangle(cornerRadius:16)) } }.padding() }
 HStack { TextField("Digite sua mensagem",text:$prompt).textFieldStyle(.roundedBorder).onSubmit(send); Button(action:send) { Image(systemName:"arrow.up.circle.fill").font(.largeTitle) }.disabled(prompt.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty) }.padding()
 }.navigationTitle("Piriquito AI").toolbar { Button("Limpar") { entries=[]; save() } }
 }.preferredColorScheme(.dark).onAppear { entries=(try? JSONDecoder().decode([Entry].self,from:history)) ?? [] }
 }
 func save(){ if let data=try? JSONEncoder().encode(entries){history=data} }
 func send(){ let q=prompt.trimmingCharacters(in:.whitespacesAndNewlines); guard !q.isEmpty else{return}; prompt=""; entries.append(Entry(role:"Você",text:q)); let lower=q.lowercased(); let answer=facts.keys.sorted().first(where:{lower.contains($0)}).flatMap{facts[$0]} ?? "Ainda não tenho conhecimento local sobre esse assunto. Esta versão experimental não possui um modelo generativo."; entries.append(Entry(role:"Piriquito AI",text:answer)); save() }
}
