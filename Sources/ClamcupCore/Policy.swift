import Foundation

/// Режим, который пользователь выбирает в приложении.
public enum Mode: String, CaseIterable, Sendable {
    /// Не засыпать, пока Mac на зарядке
    case auto
    /// Не засыпать ни на зарядке, ни на батарее
    case always
    /// Не засыпать только на батарее
    case battery
    /// Обычный сон
    case off

    public init(onPower: Bool, onBattery: Bool) {
        switch (onPower, onBattery) {
        case (true, false): self = .auto
        case (true, true): self = .always
        case (false, true): self = .battery
        case (false, false): self = .off
        }
    }

    /// Разбирает содержимое файла режима. Неизвестные строки считаются `auto`
    /// (не засыпать только от сети): файл пишет пользовательский процесс,
    /// и мусор в нём не должен ни ломать службу, ни отключать сон на батарее.
    public init(fileContents: String?) {
        let firstLine = fileContents?
            .split(separator: "\n", maxSplits: 1, omittingEmptySubsequences: false)
            .first?
            .trimmingCharacters(in: .whitespaces)
        switch firstLine {
        case "off": self = .off
        case "always": self = .always
        case "battery": self = .battery
        default: self = .auto
        }
    }

    public var staysAwakeOnPower: Bool {
        self == .auto || self == .always
    }

    public var staysAwakeOnBattery: Bool {
        self == .battery || self == .always
    }

    public func staysAwake(onAC: Bool) -> Bool {
        onAC ? staysAwakeOnPower : staysAwakeOnBattery
    }

    public var fileContents: String { rawValue + "\n" }
}

/// Состояние, по которому служба решает, что делать со сном.
public struct PowerSnapshot: Equatable, Sendable {
    public var mode: Mode
    public var onAC: Bool
    public var sleepDisabled: Bool
    public var lidClosed: Bool

    public init(mode: Mode, onAC: Bool, sleepDisabled: Bool, lidClosed: Bool) {
        self.mode = mode
        self.onAC = onAC
        self.sleepDisabled = sleepDisabled
        self.lidClosed = lidClosed
    }
}

public enum PowerAction: Equatable, Sendable {
    case setSleepDisabled(Bool)
    case sleepNow
}

/// Что сделать, чтобы привести систему к нужному состоянию.
///
/// Сон отключён, когда текущий источник питания выбран в режиме. Отдельный случай:
/// Mac на батарее с уже закрытой крышкой, и сон для батареи не отключён (например,
/// выдернули кабель в режиме `auto` и убрали ноутбук в рюкзак, или выключили
/// удержание на батарее). Событие закрытия крышки уже прошло, сама macOS его
/// не повторит, поэтому Mac нужно усыпить явно.
public func plannedActions(for snapshot: PowerSnapshot) -> [PowerAction] {
    let wantDisabled = snapshot.mode.staysAwake(onAC: snapshot.onAC)
    var actions: [PowerAction] = []

    if snapshot.sleepDisabled != wantDisabled {
        actions.append(.setSleepDisabled(wantDisabled))
    }
    if snapshot.sleepDisabled, !wantDisabled, !snapshot.onAC, snapshot.lidClosed {
        actions.append(.sleepNow)
    }
    return actions
}
