import AppKit
import SwiftUI
import ServiceManagement
import UserNotifications
import CoreGraphics

let defaults = UserDefaults.standard
defaults.register(defaults: ["eye":20,"walk":45,"first":11,"second":14,"from":0,"to":24])
let names = ["Nghỉ mắt","Đi một vòng hành lang","Hít thở chậm"]
let durations = [20, 300, 120]
let hints = ["Nhìn xa 6 m, chớp mắt vài lần · 20 giây",
             "Rời màn hình, đi nhẹ nhàng · 5 phút",
             "Hít nhẹ, thở ra chậm, vừa sức · 2 phút"]
func hour(_ key:String) -> Int { defaults.integer(forKey:key) }
func day(_ date:Date) -> String {
    let c = Calendar.current.dateComponents([.year,.month,.day],from:date)
    return "\(c.year!)-\(c.month!)-\(c.day!)"
}

struct Settings: View {
    @AppStorage("eye") var eye = 20
    @AppStorage("walk") var walk = 45
    @AppStorage("first") var first = 11
    @AppStorage("second") var second = 14
    @AppStorage("from") var from = 0
    @AppStorage("to") var to = 24
    @AppStorage("system") var system = false
    private var login = State(initialValue: SMAppService.mainApp.status == .enabled)
    private var message = State(initialValue: "")
    func time(_ title:String,_ value:Binding<Int>,_ range:ClosedRange<Int>,off:Bool=false) -> some View {
        Picker(title,selection:value) {
            if off { Text("Tắt").tag(-1) }
            ForEach(range,id: \.self) { Text("\($0):00").tag($0) }
        }
    }
    var body: some View {
        VStack(alignment:.leading,spacing:14) {
            Label("Short Break",systemImage:"leaf.fill").font(.title.bold()).foregroundStyle(.green)
            Form {
                Picker("Nghỉ mắt",selection:$eye) {
                    Text("Tắt").tag(0)
                    ForEach([10,15,20,25,30,45,60],id: \.self) { Text("\($0) phút").tag($0) }
                }
                Picker("Đi bộ",selection:$walk) {
                    Text("Tắt").tag(0)
                    ForEach([30,45,60,90,120],id: \.self) { Text("\($0) phút").tag($0) }
                }
                time("Thở lần 1",$first,0...23,off:true)
                time("Thở lần 2",$second,0...23,off:true)
                Divider()
                time("Bắt đầu làm việc",$from,0...23)
                time("Kết thúc",$to,1...24)
                if from >= to { Text("Khung giờ qua đêm. Hai mốc bằng nhau là cả ngày.").font(.caption) }
                Divider()
                Toggle("Dùng thông báo macOS",isOn:$system).onChange(of:system) { enabled in
                    if enabled {
                        UNUserNotificationCenter.current().requestAuthorization(options:[.alert]) { granted,_ in
                            if !granted { DispatchQueue.main.async {
                                defaults.set(false,forKey:"system")
                                message.wrappedValue = "Hãy cho phép thông báo trong Cài đặt hệ thống."
                            }}
                        }
                    }
                }
                Toggle("Mở khi đăng nhập",isOn:login.projectedValue).onChange(of:login.wrappedValue) { enabled in
                    do {
                        if enabled { try SMAppService.mainApp.register() }
                        else { try SMAppService.mainApp.unregister() }
                        message.wrappedValue = SMAppService.mainApp.status == .requiresApproval ? "Cho phép trong Cài đặt hệ thống → Mục đăng nhập." : ""
                    } catch { message.wrappedValue = error.localizedDescription }
                }
            }
            if !message.wrappedValue.isEmpty { Text(message.wrappedValue).font(.caption) }
            Text("Bộ đếm làm việc đặt lại sau 5 phút không thao tác.").font(.caption).foregroundStyle(.secondary)
        }.padding(24).frame(width:390)
    }
}

struct BreathGuide: View {
    let deadline: Date

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30)) { context in
            let elapsed = max(0, Double(durations[2]) - deadline.timeIntervalSince(context.date))
            let phase = elapsed.truncatingRemainder(dividingBy: 10)
            let inhale = phase < 4
            let fraction = inhale ? phase / 4 : (10 - phase) / 6
            let scale = 0.42 + 0.58 * (1 - cos(.pi * fraction)) / 2
            HStack(spacing: 18) {
                ZStack {
                    Circle().stroke(Color.green.opacity(0.2), lineWidth: 1)
                    Circle()
                        .fill(RadialGradient(colors: [.mint, .green], center: .center,
                                             startRadius: 0, endRadius: 34))
                        .scaleEffect(scale)
                }.frame(width: 68, height: 68)
                Text(inhale ? "Hít vào" : "Thở ra")
                    .font(.title2.bold())
            }
        }
    }
}

struct Banner: View {
    let kind:Int
    let combined:Bool
    let deadline: Date?
    let action:(Int)->Void
    var body: some View {
        VStack(alignment:.leading,spacing:9) {
            Label(combined ? "Đi bộ và nghỉ mắt" : names[kind],systemImage:["eye","figure.walk","wind"][kind])
                .font(.headline).foregroundStyle(.green)
            if kind == 2, let deadline {
                BreathGuide(deadline: deadline)
            } else {
                Text(hints[kind]).font(.subheadline)
            }
            if let deadline {
                TimelineView(.periodic(from: Date(), by: 1)) { context in
                    let seconds = max(0, Int(ceil(deadline.timeIntervalSince(context.date))))
                    HStack {
                        Text(String(format: "%02d:%02d", seconds / 60, seconds % 60))
                            .font(.title2.monospacedDigit().bold())
                            .foregroundStyle(.green)
                        Spacer()
                        Button("Kết thúc nghỉ") { action(2) }
                    }
                    ProgressView(value: Double(seconds), total: Double(durations[kind]))
                        .tint(.green)
                }
            } else {
                HStack {
                    Button("Bắt đầu"){action(0)}.buttonStyle(.borderedProminent).tint(.green)
                    Button("Nhắc sau 5 phút"){action(1)}
                    Button("Bỏ qua"){action(2)}
                }
            }
        }.padding(16).frame(width:330,alignment:.leading)
        .background(.regularMaterial,in:RoundedRectangle(cornerRadius:17))
    }
}

final class App: NSObject, NSMenuDelegate, NSApplicationDelegate, UNUserNotificationCenterDelegate {
    let item = NSStatusBar.system.statusItem(withLength:NSStatusItem.variableLength)
    let menu = NSMenu()
    let center = UNUserNotificationCenter.current()
    var panel:NSPanel?
    var window:NSWindow?
    var elapsed = [0,0]
    var snooze = [Date?](repeating:nil,count:3)
    var queue = [Int]()
    var active:Int?
    var until = Date.distantPast
    var pause = Date.distantPast
    var last = Date()
    var expired = Date.distantPast
    var combined = false
    var previewing = false
    var countdownEnd: Date?
    var waitingForActivity = false
    var locked = false
    var tracking = false
    func menuWillOpen(_ menu:NSMenu) { tracking = true }
    func menuDidClose(_ menu:NSMenu) { tracking = false }
    var token = ""
    func applicationDidFinishLaunching(_ notification:Notification) {
        menu.delegate = self
        item.menu = menu
        item.button?.image = NSImage(systemSymbolName:"leaf.fill",accessibilityDescription:"Short Break")
        center.delegate = self
        let actions = ["Bắt đầu","Nhắc sau 5 phút","Bỏ qua"].enumerated().map {
            UNNotificationAction(identifier:String($0.offset),title:$0.element)
        }
        center.setNotificationCategories([UNNotificationCategory(identifier:"break",actions:actions,intentIdentifiers:[])])
        for name in ["com.apple.screenIsLocked","com.apple.screenIsUnlocked"] {
            DistributedNotificationCenter.default().addObserver(forName:NSNotification.Name(name),object:nil,queue:.main) { note in
                self.locked = note.name.rawValue == "com.apple.screenIsLocked"
                self.reset()
            }
        }
        Timer.scheduledTimer(withTimeInterval:1,repeats:true) { _ in self.tick() }
        tick()
    }
    func reset() {
        elapsed = [0,0]
        snooze = [nil,nil,nil]
        queue.removeAll()
        close()
    }
    func close() {
        panel?.orderOut(nil)
        panel = nil
        if !token.isEmpty { center.removeDeliveredNotifications(withIdentifiers:[token]) }
        token = ""
        active = nil
        previewing = false
        countdownEnd = nil
    }
    func tick() {
        let now = Date()
        if let end = countdownEnd, now >= end { close() }
        let delta = now.timeIntervalSince(last)
        last = now
        let h = Calendar.current.component(.hour,from:now)
        let start = hour("from"), end = hour("to")
        let working = start < end ? h >= start && h < end : h >= start || h < end
        let idle = [CGEventType.mouseMoved,.keyDown,.leftMouseDown,.scrollWheel,.rightMouseDown,.leftMouseDragged].map {
            CGEventSource.secondsSinceLastEventType(.combinedSessionState,eventType:$0)
        }.min() ?? 0
        waitingForActivity = locked || !working || idle >= 300
        if delta > 300 || waitingForActivity || pause > now {
            if countdownEnd == nil || locked { reset() }
        } else if now >= until {
            if active != nil && now >= expired { close() }
            for i in 0...2 where snooze[i] != nil && snooze[i]! <= now {
                queue.append(i)
                snooze[i] = nil
            }
            if [hour("first"),hour("second")].contains(h) && Calendar.current.component(.minute,from:now) == 0 {
                let key = "breath-\(h)"
                if defaults.string(forKey:key) != day(now) {
                    defaults.set(day(now),forKey:key)
                    queue.append(2)
                }
            }
            let limits = [hour("eye")*60,hour("walk")*60]
            for i in 0...1 where limits[i] > 0 && snooze[i] == nil && active != i && !queue.contains(i) {
                elapsed[i] += min(2,max(1,Int(delta.rounded())))
            }
            let walkDue = limits[1] > 0 && elapsed[1] >= limits[1]
            if walkDue { queue.append(1); elapsed[1] = 0 }
            if limits[0] > 0 && elapsed[0] >= limits[0] {
                if !walkDue && !(limits[1] > 0 && limits[1] - elapsed[1] < 300) { queue.append(0) }
                elapsed[0] = 0
            }
            if walkDue && elapsed[0] > limits[0] - 300 { elapsed[0] = 0 }
            if active == nil && !queue.isEmpty { show(queue.removeFirst()) }
        }
        updateMenu(now)
    }
    func show(_ kind:Int, preview:Bool = false) {
        previewing = preview
        active = kind
        combined = kind == 1 && hour("eye") > 0
        expired = Date().addingTimeInterval(12)
        if !preview && defaults.bool(forKey:"system") {
            let content = UNMutableNotificationContent()
            content.title = combined ? "Đi bộ và nghỉ mắt" : names[kind]
            content.body = hints[kind]
            content.categoryIdentifier = "break"
            token = UUID().uuidString
            center.add(UNNotificationRequest(identifier:token,content:content,trigger:nil))
            expired = Date().addingTimeInterval(60)
            return
        }
        displayBanner(kind)
    }
    func displayBanner(_ kind: Int) {
        let view = NSHostingView(rootView: Banner(kind: kind, combined: combined, deadline: countdownEnd, action: respond))
        let size = view.fittingSize
        let screen = NSScreen.main ?? NSScreen.screens[0]
        let frame = screen.visibleFrame
        let rect = NSRect(x:frame.maxX-size.width-14,y:frame.maxY-size.height-12,width:size.width,height:size.height)
        if let panel {
            panel.contentView = view
            panel.setFrame(rect, display: true)
            return
        }
        let p = NSPanel(contentRect:rect,styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:false)
        p.isOpaque = false
        p.backgroundColor = .clear
        p.hasShadow = true
        p.level = .floating
        p.hidesOnDeactivate = false
        p.collectionBehavior = [.canJoinAllSpaces,.fullScreenAuxiliary]
        p.contentView = view
        p.orderFrontRegardless()
        panel = p
    }
    func respond(_ action:Int) {
        guard let kind = active else { return }
        if action == 0 {
            let end = Date().addingTimeInterval(Double(durations[kind]))
            countdownEnd = end
            expired = end
            if !token.isEmpty {
                center.removeDeliveredNotifications(withIdentifiers: [token])
                token = ""
            }
            displayBanner(kind)
            if previewing { return }
            until = end
        } else {
            if countdownEnd != nil && !previewing { until = .distantPast }
            let testOnly = previewing
            close()
            if testOnly { return }
        }
        if action == 1 { snooze[kind] = Date().addingTimeInterval(300) }
        if action == 0 {
            if kind != 2 { elapsed[0] = 0 }
            if kind == 1 {
                elapsed[1] = 0
                snooze[0] = nil
                queue.removeAll{$0 == 0}
            }
            let key = day(Date())+names[kind]
            defaults.set(defaults.integer(forKey:key)+1,forKey:key)
        }
        updateMenu(Date())
    }
    func userNotificationCenter(_ center:UNUserNotificationCenter,willPresent notification:UNNotification,withCompletionHandler done:@escaping (UNNotificationPresentationOptions)->Void) { done(.banner) }
    func userNotificationCenter(_ center:UNUserNotificationCenter,didReceive response:UNNotificationResponse,withCompletionHandler done:@escaping ()->Void) {
        DispatchQueue.main.async {
            if response.notification.request.identifier == self.token { self.respond(Int(response.actionIdentifier) ?? 0) }
            done()
        }
    }
    func add(_ title:String,_ selector:Selector?=nil,_ tag:Int=0) {
        let row = menu.addItem(withTitle:title,action:selector,keyEquivalent:"")
        row.target = self
        row.tag = tag
    }
    func updateMenu(_ now:Date) {
        let remaining = Int(ceil(until.timeIntervalSince(now)))
        item.button?.title = remaining > 0 ? String(format:" %d:%02d",remaining/60,remaining%60) : ""
        if tracking { return }
        menu.removeAllItems()
        add("Short Break · Hôm nay")
        for i in 0...2 {
            let count = defaults.integer(forKey:day(now)+names[i])
            var title = "\(names[i]) · \(count) lần"
            if i < 2 {
                let limit = hour(i == 0 ? "eye" : "walk") * 60
                if limit == 0 { title += " · Tắt" }
                else if pause <= now && !waitingForActivity && remaining <= 0 {
                    let seconds = snooze[i].map { Int(ceil($0.timeIntervalSince(now))) } ?? (limit - elapsed[i])
                    title += " · Còn \(max(1,(seconds + 59) / 60)) phút"
                }
            }
            add(title)
        }
        if waitingForActivity && pause <= now { add("Chờ bạn quay lại làm việc") }
        let samples = NSMenu()
        for i in 0...2 {
            let sample = samples.addItem(withTitle:names[i],action:#selector(preview),keyEquivalent:"")
            sample.target = self
            sample.tag = i
        }
        if countdownEnd == nil {
            add("Thử banner")
            menu.items.last?.submenu = samples
        }
        menu.addItem(.separator())
        if remaining > 0 || countdownEnd != nil { add("Kết thúc nghỉ",#selector(resume)) }
        if pause > now { add("Tiếp tục nhắc",#selector(resume)) }
        else {
            for minutes in [30,60,0] {
                add(minutes == 0 ? "Tạm dừng đến hết ngày" : "Tạm dừng \(minutes) phút",#selector(stop),minutes)
            }
        }
        add("Cài đặt…",#selector(settings))
        add("Thoát",#selector(quit))
    }
    @objc func preview(_ row:NSMenuItem) {
        guard countdownEnd == nil else { return }
        close()
        show(row.tag, preview:true)
    }
    @objc func resume() {
        if countdownEnd != nil { close() }
        pause = .distantPast
        until = .distantPast
    }
    @objc func stop(_ row:NSMenuItem) {
        reset()
        pause = row.tag == 0 ? Calendar.current.startOfDay(for:Date().addingTimeInterval(86400)) : Date().addingTimeInterval(Double(row.tag*60))
    }
    @objc func settings() {
        if window == nil {
            let w = NSWindow(contentViewController:NSHostingController(rootView:Settings()))
            w.title = "Cài đặt"
            w.styleMask = [.titled,.closable]
            w.setContentSize(NSSize(width:390,height:480))
            w.center()
            window = w
        }
        NSApp.activate(ignoringOtherApps:true)
        window?.makeKeyAndOrderFront(nil)
        if let view = window?.contentView {
            view.layoutSubtreeIfNeeded()
            window?.setContentSize(view.fittingSize)
        }
    }
    @objc func quit() { NSApp.terminate(nil) }
}
let app = NSApplication.shared
let delegate = App()
app.delegate = delegate
app.run()
