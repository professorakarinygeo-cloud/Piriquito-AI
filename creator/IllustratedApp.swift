import SwiftUI
@main struct IllustratedApp: App {
    var body: some Scene { WindowGroup { Gallery() } }
}
struct Theme: Decodable { let name: String; let theme: String }
struct Gallery: View {
    let info: Theme = {
        if let url = Bundle.main.url(forResource:"theme",withExtension:"json"), let data = try? Data(contentsOf:url), let value = try? JSONDecoder().decode(Theme.self,from:data) { return value }
        return Theme(name:"Meu aplicativo",theme:"Natureza")
    }()
    var symbol: String {
        let t = info.theme.lowercased()
        if t.contains("cobra") { return "leaf.fill" }
        if t.contains("ave") || t.contains("calopsita") { return "bird.fill" }
        if t.contains("gato") { return "pawprint.fill" }
        if t.contains("espaço") { return "moon.stars.fill" }
        if t.contains("mar") { return "water.waves" }
        return "sparkles"
    }
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing:20) {
                    Text(info.name).font(.largeTitle.bold())
                    Text(info.theme).multilineTextAlignment(.center)
                    ForEach(0..<4) { i in
                        ZStack {
                            RoundedRectangle(cornerRadius:24).fill(LinearGradient(colors:[.indigo,.mint,.purple],startPoint:.topLeading,endPoint:.bottomTrailing))
                            ForEach(0..<8) { j in
                                Circle().fill(.white.opacity(0.12)).frame(width:CGFloat(20+j*9)).offset(x:CGFloat((j*47+i*23)%180-90),y:CGFloat((j*31)%100-50))
                            }
                            Image(systemName:symbol).font(.system(size:76)).foregroundStyle(.white).rotationEffect(.degrees(Double(i*12-18)))
                        }.frame(height:190).accessibilityLabel("Ilustração temática \(i+1)")
                    }
                }.padding()
            }.navigationTitle("Galeria")
        }
    }
}
