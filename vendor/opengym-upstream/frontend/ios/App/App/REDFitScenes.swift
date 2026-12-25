import SwiftUI

// Home as four full-screen scenes: the gorilla with the week rising in green behind it, the next
// workout, water that fills the whole screen, and today's plates. Data and actions are the ones the
// card layout uses; that layout stays available as the look "Bisher" and for accessibility text sizes.
// Nothing moves on its own except the water surface while it is on screen.

struct RFSceneHome: View {
    @ObservedObject var model: RFAppModel
    let name: String
    let start: () -> Void
    let motion: Namespace.ID
    @State private var scene: Int? = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var home: RFRecord { model.data.record("home") }
    private static let titles = ["Gorilla", "Training", "Wasser", "Essen"]

    var body: some View {
        GeometryReader { geo in
            let insets = geo.safeAreaInsets
            let size = CGSize(width: geo.size.width, height: geo.size.height + insets.top + insets.bottom)
            ScrollView {
                VStack(spacing: 0) {
                    RFGorillaScene(model: model, home: home, name: name, start: start, motion: motion, insets: insets, next: next(0))
                        .frame(width: size.width, height: size.height).clipped().id(0)
                    RFExerciseScene(model: model, home: home, motion: motion, insets: insets, visible: scene == 1, next: next(1))
                        .frame(width: size.width, height: size.height).id(1)
                    RFWaterScene(model: model, insets: insets, visible: scene == 2, next: next(2))
                        .frame(width: size.width, height: size.height).clipped().id(2)
                    RFPlateScene(model: model, insets: insets)
                        .frame(width: size.width, height: size.height).clipped().id(3)
                }
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.paging)
            .scrollPosition(id: $scene)
            .scrollIndicators(.hidden)
            .ignoresSafeArea()
        }
        .background(RFTheme.background.ignoresSafeArea())
    }

    /// The quiet label at the bottom of a scene that names the next one.
    private func next(_ index: Int) -> RFNextScene {
        RFNextScene(title: Self.titles[index + 1]) {
            withAnimation(reduceMotion ? .easeInOut(duration: 0.2) : .spring(response: 0.6, dampingFraction: 0.9)) { scene = index + 1 }
        }
    }
}

struct RFNextScene: View {
    let title: String
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            VStack(spacing: 3) {
                Text(title).font(.footnote.weight(.semibold))
                Image(systemName: "chevron.compact.down").font(.title3)
            }
            .foregroundStyle(.primary.opacity(0.75))
            .frame(minWidth: 88, minHeight: 44).contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Weiter zu \(title)")
    }
}

// MARK: - gorilla

private struct RFGorillaScene: View {
    @ObservedObject var model: RFAppModel
    let home: RFRecord
    let name: String
    let start: () -> Void
    let motion: Namespace.ID
    let insets: EdgeInsets
    let next: RFNextScene
    @State private var hits = 0
    @State private var level = 0.0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private struct Blow { var scale = 1.0, x = 0.0, wave = 0.0 }

    private var widget: RFRecord { home.record("widget") }
    private var done: Int {
        let left = widget.record("weekLeft")
        return left.number("of") > 0 ? Int(left.number("of") - left.number("left")) : Int(widget.record("week").number("done"))
    }
    private var goal: Int {
        let left = widget.record("weekLeft").number("of")
        return Int(left > 0 ? left : widget.record("week").number("planned"))
    }
    private var progress: Double { goal > 0 ? min(1, Double(done) / Double(goal)) : done > 0 ? 0.5 : 0 }

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            KeyframeAnimator(initialValue: Blow(), trigger: hits) { blow in
                ZStack(alignment: .top) {
                    // The green rises with the week's goal; at the goal it fills the whole stage.
                    RFSurface(level: 0.6 + 0.4 * level, bend: 0.012 + 0.05 * blow.wave)
                        .fill(LinearGradient(colors: [Color(red: 0.05, green: 0.66, blue: 0.13), Color(red: 0.0, green: 0.42, blue: 0.06)], startPoint: .top, endPoint: .bottom))
                    Image("REDFitGorilla").resizable().scaledToFit()
                        .frame(width: w * 1.34)
                        .scaleEffect(blow.scale, anchor: .bottom)
                        .offset(x: blow.x - w * 0.02, y: h * 0.17)
                        .visualEffect { c, p in c.offset(y: Self.lag(p, 0.2)) }
                        .accessibilityHidden(true)
                }
                .frame(width: w, height: h, alignment: .top)
            } keyframes: { _ in
                KeyframeTrack(\.scale) { SpringKeyframe(1.075, duration: 0.12, spring: .snappy); SpringKeyframe(1, duration: 0.5, spring: .bouncy) }
                KeyframeTrack(\.x) { LinearKeyframe(-7, duration: 0.05); LinearKeyframe(6, duration: 0.06); LinearKeyframe(-3, duration: 0.06); SpringKeyframe(0, duration: 0.3) }
                KeyframeTrack(\.wave) { LinearKeyframe(1, duration: 0.12); LinearKeyframe(-0.6, duration: 0.2); SpringKeyframe(0, duration: 0.6) }
            }
            .contentShape(.rect)
            .onTapGesture { if !reduceMotion { hits += 1 } }
            .sensoryFeedback(.impact(weight: .heavy), trigger: hits)

            LinearGradient(stops: [.init(color: .clear, location: 0.46), .init(color: RFTheme.background.opacity(0.88), location: 0.65), .init(color: RFTheme.background, location: 0.76)],
                           startPoint: .top, endPoint: .bottom)
                .allowsHitTesting(false)

            VStack(alignment: .leading, spacing: 14) {
                Spacer()
                HStack(alignment: .bottom) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(name.isEmpty ? "Hi" : "Hi \(name)").font(.title3.weight(.semibold)).lineLimit(1)
                            .accessibilityIdentifier("redfit-home-greeting")
                        VStack(alignment: .leading, spacing: 4) {
                            Text(headline).font(.system(.largeTitle, design: .rounded).weight(.heavy)).lineLimit(2).minimumScaleFactor(0.7)
                            TimelineView(.periodic(from: .now, by: 60)) { context in
                                Text("Check-in in \(timeLeft(context.date))").font(.subheadline).monospacedDigit().foregroundStyle(.primary.opacity(0.78))
                            }
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("redfit-weekly-goal")
                    }
                    Spacer(minLength: 12)
                    RFProgressPhotoTile(model: model, photo: home.record("latestPhoto"), size: CGSize(width: 64, height: 64), compact: true)
                }
                Button(action: start) { Label(startTitle, systemImage: "play.fill").lineLimit(1).minimumScaleFactor(0.7).padding(.horizontal, 16) }
                    .buttonStyle(RFMainButtonStyle())
                    .matchedTransitionSource(id: "workout-start", in: motion)
                    .disabled(model.pending > 0)
                    .accessibilityIdentifier("redfit-start-workout")
                next.frame(maxWidth: .infinity)
            }
            .padding(.horizontal, 20).padding(.bottom, insets.bottom + 6)
        }
        .onAppear { rise() }
        .onChange(of: progress) { _, _ in rise() }
    }

    /// Until the week closes, like the card's countdown.
    private func timeLeft(_ now: Date) -> String {
        let left = max(0, (RFDates.date(widget.string("weekUntil")) ?? now.addingTimeInterval(7 * 86400)).timeIntervalSince(now))
        let days = Int(left / 86400), hours = Int(left.truncatingRemainder(dividingBy: 86400) / 3600), minutes = Int(left.truncatingRemainder(dividingBy: 3600) / 60)
        if days == 0 { return "\(hours) Std. \(minutes) Min." }
        return (days == 1 ? "1 Tag" : "\(days) Tagen") + (hours > 0 ? " und \(hours) Std." : "")
    }
    private var headline: String {
        if goal > 0 { return done >= goal ? "Wochenziel geschafft" : "\(done) von \(goal) Trainings" }
        return done == 0 ? "Bereit für die Woche" : done == 1 ? "1 Training diese Woche" : "\(done) Trainings diese Woche"
    }
    private var startTitle: String {
        if model.hasActive { return "Weiter trainieren" }
        let plan = home.record("plan").string("name")
        return plan.isEmpty ? "Training starten" : "\(plan) starten"
    }
    private func rise() {
        if reduceMotion { level = progress } else { withAnimation(.spring(response: 1.1, dampingFraction: 0.78).delay(0.15)) { level = progress } }
    }
    /// Layers further back leave the screen more slowly.
    nonisolated private static func lag(_ proxy: GeometryProxy, _ amount: CGFloat) -> CGFloat {
        max(0, -proxy.frame(in: .scrollView).minY) * amount
    }
}

/// A filled area with a softly bent surface. `level` 0…1 is the height, `bend` the size of the curve.
struct RFSurface: Shape {
    var level: Double
    var bend: Double
    var phase = 0.0
    var animatableData: AnimatablePair<Double, Double> {
        get { .init(level, bend) }
        set { level = newValue.first; bend = newValue.second }
    }
    func path(in r: CGRect) -> Path {
        let y = r.maxY - r.height * level, a = r.height * bend
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.maxY))
        for step in 0...36 {
            let t = Double(step) / 36
            p.addLine(to: CGPoint(x: r.minX + r.width * t, y: y + a * (sin(t * 2 * .pi + phase * 1.6) * 0.7 + sin(t * 3.4 * .pi - phase * 1.1) * 0.3)))
        }
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
        p.closeSubpath()
        return p
    }
}

// MARK: - workout

private struct RFExerciseScene: View {
    @ObservedObject var model: RFAppModel
    let home: RFRecord
    let motion: Namespace.ID
    let insets: EdgeInsets
    let visible: Bool
    let next: RFNextScene
    @State private var centered: String?

    var body: some View {
        let plan = home.record("plan")
        let exercises = home.records("exercises")
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 4) {
                Text(model.hasActive ? "Läuft gerade" : plan.bool("today") ? "Heute dran" : plan.bool("planned") ? "Als Nächstes" : "Dein Training")
                    .font(.title3.weight(.semibold)).foregroundStyle(RFTheme.accent)
                Text(plan.string("name").isEmpty ? "Bau dir deinen Plan" : plan.string("name"))
                    .font(.system(size: 46, weight: .heavy, design: .rounded)).lineLimit(2).minimumScaleFactor(0.6)
                    .accessibilityAddTraits(.isHeader)
            }
            .padding(.horizontal, 20)
            if exercises.isEmpty {
                Spacer()
                Text("Stell deine Übungen einmal zusammen. Danach startest du mit einem Tipp.").font(.title3).foregroundStyle(.secondary).padding(.horizontal, 20)
                Button { model.selected = "training" } label: { Label("Plan erstellen", systemImage: "plus") }
                    .buttonStyle(RFMainButtonStyle()).padding(.horizontal, 20)
                Spacer()
            } else {
                GeometryReader { geo in
                    // One exercise fills the scene; the next one looks in from the side.
                    let width = min(geo.size.width - 56, geo.size.height - 150)
                    ScrollView(.horizontal) {
                        LazyHStack(alignment: .top, spacing: 14) {
                            ForEach(Array(exercises.enumerated()), id: \.offset) { index, ex in
                                RFExerciseCard(model: model, entry: ex, animate: visible && (centered ?? "0") == "\(index)", motion: motion, sourceID: "exercise-\(index)", poster: width, position: "\(index + 1) von \(exercises.count)")
                                    .id("\(index)")
                            }
                        }
                        .scrollTargetLayout()
                    }
                    .scrollTargetBehavior(.viewAligned)
                    .scrollPosition(id: $centered, anchor: .leading)
                    .scrollIndicators(.hidden)
                    .contentMargins(.horizontal, 20, for: .scrollContent)
                    .sensoryFeedback(.selection, trigger: centered)
                    .accessibilityIdentifier("redfit-exercise-carousel")
                }
            }
            next.frame(maxWidth: .infinity)
        }
        .padding(.top, insets.top + 8).padding(.bottom, insets.bottom + 6)
    }
}

// MARK: - water

/// The screen is the bottle. Drag the handle on the surface or tap the drop.
private struct RFWaterScene: View {
    @ObservedObject var model: RFAppModel
    let insets: EdgeInsets
    let visible: Bool
    let next: RFNextScene
    @StateObject private var water = RFWaterActions()
    @State private var dragML: Double?
    @State private var showGoal = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var phase

    private var ml: Double { model.data.number("waterToday") }
    private var goal: Double { max(250, model.data.record("goal").number("water", 2500)) }
    private var shown: Double { dragML ?? ml }

    var body: some View {
        GeometryReader { geo in
            let h = geo.size.height
            // The buttons always stand in water, and at the goal the surface is still below the clock.
            let span = h * 0.565, base = h * 0.275
            let level = (base + span * min(1.03, shown / goal)) / h
            ZStack(alignment: .top) {
                info(.primary)
                TimelineView(.animation(minimumInterval: 1 / 30, paused: reduceMotion || !visible || phase != .active)) { context in
                    let t = reduceMotion ? 0 : context.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 6000)
                    let surface = RFSurface(level: level, bend: dragML == nil ? 0.008 : 0.016, phase: t)
                    ZStack(alignment: .top) {
                        surface.fill(RFTheme.water.opacity(0.35)).offset(y: -10)
                        surface.fill(LinearGradient(colors: [Color(red: 0.2, green: 0.52, blue: 1), Color(red: 0.03, green: 0.2, blue: 0.72)], startPoint: .top, endPoint: .bottom))
                        // The same words again in white, only where they are under water.
                        info(.white).frame(maxHeight: .infinity, alignment: .top).mask(surface).accessibilityHidden(true)
                    }
                }
                .animation(reduceMotion ? nil : dragML == nil ? .spring(response: 0.7, dampingFraction: 0.7) : .interactiveSpring, value: shown)
                .allowsHitTesting(false)

                handle(span: span)
                    .position(x: geo.size.width - 62, y: h * (1 - level))
                    .animation(reduceMotion ? nil : dragML == nil ? .spring(response: 0.7, dampingFraction: 0.7) : .interactiveSpring, value: shown)
            }
            .overlay(alignment: .bottom) { controls.padding(.horizontal, 20).padding(.bottom, insets.bottom + 6) }
        }
        .sheet(isPresented: $showGoal) { RFWaterGoalSheet(model: model, current: goal).presentationDetents([.height(320)]) }
    }

    private func info(_ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Wasser").font(.title3.weight(.semibold))
            Text(litres(shown)).font(.system(size: 116, weight: .black, design: .rounded)).monospacedDigit()
                .lineLimit(1).minimumScaleFactor(0.5).contentTransition(.numericText()).animation(RFMotion.spring, value: shown)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Wasser heute: \(Int(ml)) von \(Int(goal)) Milliliter")
                .accessibilityAddTraits(.isStaticText)
                .accessibilityValue(String(Int(ml)))
                .accessibilityAdjustableAction { direction in
                    switch direction {
                    case .increment: water.add(250, model)
                    case .decrement: water.setTotal(max(0, ml - 250), model)
                    @unknown default: break
                    }
                }
                .accessibilityAction(named: "Wasserziel ändern") { showGoal = true }
                .accessibilityIdentifier("redfit-water-total")
            Text(shown >= goal ? "Ziel von \(litres(goal)) l erreicht" : "von \(litres(goal)) Litern").font(.title2.weight(.semibold))
        }
        .foregroundStyle(color)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 20).padding(.top, insets.top + 8)
    }

    private func handle(span: CGFloat) -> some View {
        Image(systemName: "chevron.up.chevron.down").font(.headline).foregroundStyle(.white)
            .frame(width: 76, height: 48)
            .glassEffect(.regular.tint(RFTheme.water.opacity(0.7)).interactive(), in: .capsule)
            .contentShape(.capsule)
            .highPriorityGesture(DragGesture(minimumDistance: 2, coordinateSpace: .global)
                .onChanged { value in
                    let raw = ml - value.translation.height * goal / span
                    dragML = min(goal * 1.5, max(0, (raw / 50).rounded() * 50))
                }
                .onEnded { _ in
                    if let target = dragML { water.setTotal(target, model) }
                    // Hold the dragged value until the core confirms, so the surface does not jump back.
                    Task { try? await Task.sleep(for: .milliseconds(450)); withAnimation(RFMotion.spring) { dragML = nil } }
                })
            .sensoryFeedback(.selection, trigger: Int(shown / 250))
            .accessibilityHidden(true)
    }

    private var controls: some View {
        VStack(spacing: 14) {
            HStack(spacing: 12) {
                Button { water.add(250, model) } label: { Label("250 ml", systemImage: "drop.fill") }
                    .buttonStyle(RFMainButtonStyle(fill: .white, text: Color(red: 0.02, green: 0.16, blue: 0.55)))
                    .accessibilityLabel("250 ml hinzufügen")
                    .accessibilityIdentifier("redfit-add-water")
                    .sensoryFeedback(.increase, trigger: ml)
                if let last = water.lastAdded {
                    Button { water.undo(model) } label: { Image(systemName: "arrow.uturn.backward").font(.headline).frame(width: 58, height: 58) }
                        .buttonStyle(RFPressStyle()).glassEffect(.regular.tint(RFTheme.water.opacity(0.75)).interactive(), in: .circle)
                        .accessibilityLabel("\(last.ml) ml rückgängig").accessibilityIdentifier("redfit-undo-water")
                        .transition(.scale.combined(with: .opacity))
                }
                Menu {
                    ForEach([150, 330, 500, 750], id: \.self) { amount in
                        Button("\(amount) ml", systemImage: amount >= 500 ? "waterbottle" : "cup.and.saucer") { water.add(amount, model) }
                    }
                    Button("Wasserziel ändern", systemImage: "target") { showGoal = true }
                } label: { Image(systemName: "ellipsis").font(.headline).frame(width: 58, height: 58).contentShape(.circle) }
                    .buttonStyle(.plain).glassEffect(.regular.tint(RFTheme.water.opacity(0.75)).interactive(), in: .circle)
                    .accessibilityLabel("Andere Menge oder Ziel")
            }
            next.environment(\.colorScheme, .dark)
        }
        .foregroundStyle(.white)
    }

    private func litres(_ value: Double) -> String { (value / 1000).formatted(.number.precision(.fractionLength(1...2)).locale(Locale(identifier: "de_DE"))) }
}

/// Adding, undoing and setting today's water through the original core. Shared by bottle and scene.
@MainActor final class RFWaterActions: ObservableObject {
    /// The last entry added here, offered for undo for a few seconds.
    @Published private(set) var lastAdded: (id: String, ml: Int)?
    private var undoTask: Task<Void, Never>?

    func add(_ amount: Int, _ model: RFAppModel) {
        let id = UUID().uuidString
        model.perform("water", ["id": id, "date": model.data.string("date"), "ml": amount])
        withAnimation(RFMotion.spring) { lastAdded = (id, amount) }
        undoTask?.cancel()
        undoTask = Task { try? await Task.sleep(for: .seconds(8)); if !Task.isCancelled { withAnimation(RFMotion.spring) { lastAdded = nil } } }
    }

    func undo(_ model: RFAppModel) {
        guard let last = lastAdded else { return }
        model.perform("removeWater", ["id": last.id])
        undoTask?.cancel()
        withAnimation(RFMotion.spring) { lastAdded = nil }
    }

    /// Sets today's total to `target` with the existing actions: more is one new entry, less removes
    /// the newest entries and adds back what was taken too much. Nothing else is rewritten.
    func setTotal(_ target: Double, _ model: RFAppModel) {
        let today = model.data.string("date")
        let diff = Int(target.rounded()) - Int(model.data.number("waterToday").rounded())
        guard diff != 0 else { return }
        if diff > 0 { add(diff, model); return }
        let entries = model.data.record("extras").records("water").filter { $0.string("date") == today }
        Task {
            do {
                var left = -diff
                for entry in entries.reversed() where left > 0 {
                    _ = try await model.request("removeWater", ["id": entry.id])
                    left -= Int(entry.number("ml"))
                }
                if left < 0 { _ = try await model.request("water", ["id": UUID().uuidString, "date": today, "ml": -left]) }
            } catch { model.error = error.localizedDescription }
        }
    }
}

// MARK: - plates

/// One meal picture cut to its plate, with a clear colour taken from the food by hand: averaging
/// the picture turns almost every meal brown.
struct RFPlate {
    let type: String, asset: String
    let center: UnitPoint
    let radius: Double
    let hue: Double
    static let all: [RFPlate] = [
        .init(type: "Frühstück", asset: "RFMeal-breakfast", center: .init(x: 0.504, y: 0.503), radius: 0.445, hue: 222),
        .init(type: "Mittagessen", asset: "RFMeal-lunch", center: .init(x: 0.496, y: 0.501), radius: 0.44, hue: 84),
        .init(type: "Abendessen", asset: "RFMeal-dinner", center: .init(x: 0.469, y: 0.433), radius: 0.368, hue: 18),
        .init(type: "Snack", asset: "RFMeal-snack", center: .init(x: 0.468, y: 0.518), radius: 0.395, hue: 350)]
    /// The meal that fits the time of day.
    static var now: Int {
        switch Calendar.current.component(.hour, from: .now) { case 4..<11: 0; case 11..<15: 1; case 17..<22: 2; default: 3 }
    }
}

struct RFPlateImage: View {
    let plate: RFPlate
    let size: CGFloat
    var body: some View {
        let edge = size / (2 * plate.radius)
        Image(plate.asset).resizable()
            .frame(width: edge, height: edge)
            .offset(x: (0.5 - plate.center.x) * edge, y: (0.5 - plate.center.y) * edge)
            .frame(width: size, height: size)
            .clipShape(.circle)
            .accessibilityHidden(true)
    }
}

private struct RFPlateScene: View {
    @ObservedObject var model: RFAppModel
    let insets: EdgeInsets
    @State private var current: Int?
    @State private var showWeek = false
    @State private var addMeal = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let plate = RFPlate.all[current ?? RFPlate.now]
        let entries = model.data.record("nutrition").records("entries").filter { $0.string("date") == model.data.string("date") }
        let items = entries.filter { $0.string("mealType") == plate.type }
        let kcal = model.data.record("totals").number("kcal").rounded(), goal = model.data.record("goal").number("kcal")
        let roll = reduceMotion ? 0.0 : 150.0
        GeometryReader { geo in
            let size = min(geo.size.width * 0.86, geo.size.height * 0.42)
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Heute gegessen").font(.title3.weight(.semibold))
                        Text(goal > 0 ? "\(Int(kcal)) von \(Int(goal)) kcal" : "\(Int(kcal)) kcal").font(.title2.weight(.bold)).monospacedDigit()
                            .contentTransition(.numericText()).animation(RFMotion.spring, value: Int(kcal))
                    }
                    Spacer()
                    Button { showWeek = true } label: { Image(systemName: "chart.bar.fill").font(.headline).frame(width: 48, height: 48) }
                        .buttonStyle(RFPressStyle()).glassEffect(.regular.interactive(), in: .circle).accessibilityLabel("Woche ansehen")
                }
                .padding(.horizontal, 20)
                Spacer(minLength: 10)
                ScrollView(.horizontal) {
                    HStack(spacing: 18) {
                        ForEach(Array(RFPlate.all.enumerated()), id: \.offset) { index, item in
                            let logged = entries.contains { $0.string("mealType") == item.type }
                            Button { model.selected = "nutrition" } label: { RFPlateImage(plate: item, size: size) }
                                .buttonStyle(RFPressStyle())
                                .scrollTransition(.interactive, axis: .horizontal) { c, phase in
                                    c.rotationEffect(.degrees(phase.value * roll)).scaleEffect(1 - abs(phase.value) * 0.18)
                                }
                                .shadow(color: .black.opacity(0.45), radius: 26, y: 18)
                                .overlay(alignment: .topTrailing) {
                                    if logged { Image(systemName: "checkmark.circle.fill").font(.largeTitle).symbolRenderingMode(.palette).foregroundStyle(.black, .white).padding(10) }
                                }
                                .accessibilityLabel(item.type + (logged ? ", erfasst" : ", noch nichts erfasst"))
                                .accessibilityHint("Öffnet die Ernährung")
                                .accessibilityIdentifier(index == current ? "redfit-meals-card" : "redfit-plate-\(index)")
                                .id(index)
                        }
                    }
                    .scrollTargetLayout()
                }
                .scrollTargetBehavior(.viewAligned)
                .scrollPosition(id: $current, anchor: .center)
                .contentMargins(.horizontal, (geo.size.width - size) / 2, for: .scrollContent)
                .scrollIndicators(.hidden)
                .scrollClipDisabled()
                .frame(height: size)
                .sensoryFeedback(.selection, trigger: current) { old, _ in old != nil }
                // A position given before the row has its size is ignored, so it is set right after.
                .task { if current == nil { try? await Task.sleep(for: .milliseconds(60)); current = RFPlate.now } }
                Spacer(minLength: 16)
                VStack(alignment: .leading, spacing: 6) {
                    Text(plate.type).font(.system(size: 46, weight: .heavy, design: .rounded)).lineLimit(1).minimumScaleFactor(0.6)
                        .contentTransition(.opacity).accessibilityAddTraits(.isHeader)
                    Text(items.isEmpty ? "Noch nichts erfasst" : items.map { $0.string("foodName") }.joined(separator: ", "))
                        .font(.body).foregroundStyle(.primary.opacity(0.78)).lineLimit(2)
                    if !items.isEmpty { Text("\(Int(items.reduce(0) { $0 + $1.number("kcal") }.rounded())) kcal").font(.headline).monospacedDigit() }
                }
                .padding(.horizontal, 20)
                .animation(RFMotion.snappy, value: current)
                Button { addMeal = true } label: { Label("\(plate.type) erfassen", systemImage: "plus").lineLimit(1) }
                    .buttonStyle(RFMainButtonStyle(fill: tint(plate), text: scheme == .dark ? .black : .white))
                    .padding(.horizontal, 20).padding(.top, 18)
                    .accessibilityIdentifier("redfit-home-add-meal")
            }
            .padding(.top, insets.top + 8).padding(.bottom, insets.bottom + 18)
        }
        .background {
            LinearGradient(colors: [RFTheme.background, Color(hue: plate.hue / 360, saturation: scheme == .dark ? 0.85 : 0.22, brightness: scheme == .dark ? 0.3 : 0.94), RFTheme.background], startPoint: .top, endPoint: .bottom)
                .animation(.easeInOut(duration: 0.6), value: current)
        }
        .sheet(isPresented: $addMeal) { RFMealEditor(model: model, date: .now, planned: false, meal: plate.type) }
        .sheet(isPresented: $showWeek) {
            NavigationStack {
                RFNutritionWeek(model: model).padding(20).navigationTitle("Deine Woche").navigationBarTitleDisplayMode(.inline)
                    .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Fertig") { showWeek = false } } }
            }
            .presentationDetents([.medium])
        }
    }

    private func tint(_ plate: RFPlate) -> Color {
        Color(hue: plate.hue / 360, saturation: scheme == .dark ? 0.5 : 0.95, brightness: scheme == .dark ? 1 : 0.42)
    }
}

// MARK: - rest

/// The rest as a charging gorilla: green climbs through it until the next set.
struct RFRestGorilla: View {
    @ObservedObject var model: RFAppModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if model.data.raw["timer"] is [String: Any] {
            let timer = model.data.record("timer")
            TimelineView(.animation(minimumInterval: reduceMotion ? 1 : 1.0 / 30, paused: timer.bool("paused"))) { timeline in
                let total = max(1, timer.number("total", 60))
                let left = timer.bool("paused") ? timer.number("left") : max(0, timer.number("endsAt") / 1000 - timeline.date.timeIntervalSince1970)
                let finished = timer.bool("ready") || left <= 0
                let charge = finished ? 1 : 1 - left / total
                let wobble = reduceMotion ? 0 : timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 6000)
                VStack(spacing: 0) {
                    ZStack(alignment: .bottom) {
                        Color.clear.frame(height: 330)
                            .overlay(alignment: .top) {
                                ZStack {
                                    Image("REDFitGorilla").resizable().scaledToFit().opacity(0.26)
                                    Image("REDFitGorilla").resizable().scaledToFit()
                                        .overlay { RFTheme.accent.blendMode(.multiply) }
                                        .mask { Image("REDFitGorilla").resizable().scaledToFit() }
                                        .mask(RFSurface(level: charge, bend: finished ? 0 : 0.012, phase: wobble))
                                }
                                .frame(width: 390, height: 390)
                            }
                            .clipped()
                            .mask(LinearGradient(stops: [.init(color: .black, location: 0.66), .init(color: .clear, location: 1)], startPoint: .top, endPoint: .bottom))
                            .mask(LinearGradient(stops: [.init(color: .clear, location: 0), .init(color: .black, location: 0.16), .init(color: .black, location: 0.84), .init(color: .clear, location: 1)], startPoint: .leading, endPoint: .trailing))
                            .accessibilityHidden(true)
                        VStack(spacing: -6) {
                            Text(finished ? "Los!" : Duration.seconds(left.rounded(.up)).formatted(.time(pattern: .minuteSecond)))
                                .font(.system(size: 88, weight: .black, design: .rounded)).monospacedDigit()
                                .lineLimit(1).minimumScaleFactor(0.5)
                                .contentTransition(.numericText(countsDown: true))
                                .shadow(color: RFTheme.background, radius: 14)
                            Text(finished ? "Pause beendet" : timer.bool("paused") ? "Pause angehalten" : "Pause").font(.headline)
                                .shadow(color: RFTheme.background, radius: 8)
                        }
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(finished ? "Pause beendet" : "Pause, noch \(Int(left)) Sekunden")
                    }
                    .sensoryFeedback(.success, trigger: finished)
                    HStack(spacing: 14) {
                        control("−15", "Pause 15 Sekunden kürzer") { rest(["operation": "add", "seconds": -15]) }
                        control(timer.bool("paused") ? "play.fill" : "pause.fill", timer.bool("paused") ? "Pause fortsetzen" : "Pause anhalten", symbol: true, big: true) {
                            rest(["operation": timer.bool("paused") ? "resume" : "pause"])
                        }
                        control("+15", "Pause 15 Sekunden länger") { rest(["operation": "add", "seconds": 15]) }
                        control("forward.end.fill", "Pause überspringen", symbol: true) { rest(["operation": finished ? "stop" : "skip"]) }
                    }
                    .padding(.top, 14)
                }
                .frame(maxWidth: .infinity)
            }
            .transition(.opacity)
        }
    }

    private func rest(_ payload: [String: Any]) { model.perform("rest", payload) }

    private func control(_ title: String, _ label: String, symbol: Bool = false, big: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Group { if symbol { Image(systemName: title) } else { Text(title).monospacedDigit() } }
                .font(big ? .title2.weight(.bold) : .headline)
                .foregroundStyle(big ? RFTheme.onAccent : .primary)
                .frame(width: big ? 72 : 56, height: big ? 72 : 56)
                .background(big ? RFTheme.accent : RFTheme.card, in: .circle)
                .contentShape(.circle)
        }
        // Several buttons in one List row: .borderless keeps each tap to its own button.
        .buttonStyle(.borderless)
        .accessibilityLabel(label)
    }
}

// MARK: - nutrition header

/// The plate of the last meal of the day next to what is left to eat.
struct RFNutritionHero: View {
    let meals: [RFRecord]
    let kcal: Double
    let goal: Double
    private var plate: RFPlate { RFPlate.all.last { p in meals.contains { $0.string("mealType") == p.type } } ?? RFPlate.all[RFPlate.now] }

    var body: some View {
        let left = (goal - kcal).rounded()
        VStack(alignment: .leading, spacing: 2) {
            Text(goal > 0 ? "\(Int(abs(left)))" : "\(Int(kcal.rounded()))")
                .font(.system(size: 66, weight: .black, design: .rounded)).monospacedDigit().lineLimit(1).minimumScaleFactor(0.5)
                .contentTransition(.numericText()).animation(RFMotion.spring, value: Int(kcal))
            Text(goal <= 0 ? "kcal gegessen" : left >= 0 ? "kcal noch offen" : "kcal über dem Ziel").font(.headline)
        }
        .shadow(color: RFTheme.background, radius: 12)
        .frame(maxWidth: .infinity, minHeight: 200, alignment: .leading)
        .padding(.leading, 4).padding(.trailing, 194)
        .background(alignment: .trailing) {
            RFPlateImage(plate: plate, size: 186).shadow(color: .black.opacity(0.4), radius: 18, y: 8)
                .id(plate.type).transition(.opacity)
        }
        .animation(RFMotion.spring, value: plate.type)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - plans

/// A training plan as a poster: its name large, its exercises as pictures, one button to start.
struct RFPlanPoster: View {
    @ObservedObject var model: RFAppModel
    let routine: RFRecord
    let edit: () -> Void
    let start: () -> Void
    @State private var stills: [UIImage] = []

    var body: some View {
        let ids = routine.records("ex").map(\.id)
        VStack(alignment: .leading, spacing: 14) {
            Button(action: edit) {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(routine.string("name")).font(.system(.title, design: .rounded).weight(.heavy)).lineLimit(2).minimumScaleFactor(0.7).multilineTextAlignment(.leading)
                        Spacer(minLength: 12)
                        Image(systemName: "chevron.right").foregroundStyle(.secondary)
                    }
                    HStack(spacing: 8) {
                        ForEach(0..<min(4, max(1, ids.count)), id: \.self) { index in
                            Color.white
                                .overlay { if index < stills.count { Image(uiImage: stills[index]).resizable().scaledToFit().transition(.opacity) } }
                                .aspectRatio(1, contentMode: .fit)
                                .clipShape(.rect(cornerRadius: 18))
                        }
                    }
                    .accessibilityHidden(true)
                }
                .contentShape(.rect)
            }
            .buttonStyle(.borderless).foregroundStyle(.primary)
            .accessibilityLabel("\(routine.string("name")), \(ids.count) Übungen, bearbeiten")
            HStack {
                Text(ids.count == 1 ? "1 Übung" : "\(ids.count) Übungen").font(.subheadline).foregroundStyle(.secondary)
                Spacer()
                Button(action: start) {
                    Label("Starten", systemImage: "play.fill").font(.headline).foregroundStyle(RFTheme.onAccent)
                        .padding(.horizontal, 22).frame(minHeight: 48).background(RFTheme.accent, in: .capsule)
                }
                .buttonStyle(.borderless).disabled(model.pending > 0)
                .accessibilityLabel("\(routine.string("name")) trainieren")
            }
        }
        .padding(.vertical, 10)
        .alignmentGuide(.listRowSeparatorLeading) { _ in 0 }
        .task(id: ids) {
            var loaded: [UIImage] = []
            for id in ids.prefix(4) {
                guard let result = try? await model.request("exercise", ["id": id]), let raw = result["exercise"] as? [String: Any] else { continue }
                let record = RFRecord(raw)
                if let still = await Task.detached(priority: .utility, operation: { RFExerciseStill.load(record, edge: 240) }).value { loaded.append(still) }
            }
            if !Task.isCancelled { withAnimation(RFMotion.snappy) { stills = loaded } }
        }
    }
}
