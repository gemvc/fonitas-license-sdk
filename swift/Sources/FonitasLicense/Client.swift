#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif

public enum Status: Int32, Error {
    case ok = 0
    case invalidArg = -1
    case cryptoFail = -2
    case expired = -3
    case clockRollback = -4
    case machineMismatch = -5
    case network = -6
    case storage = -7
    case internalPanic = -99

    public var message: String {
        switch self {
        case .ok: return "fonitas: ok"
        case .invalidArg: return "fonitas: invalid argument"
        case .cryptoFail: return "fonitas: cryptographic verification failed"
        case .expired: return "fonitas: lease expired"
        case .clockRollback: return "fonitas: clock rollback detected"
        case .machineMismatch: return "fonitas: machine fingerprint mismatch"
        case .network: return "fonitas: network error"
        case .storage: return "fonitas: secure storage error"
        case .internalPanic: return "fonitas: internal panic"
        }
    }

    public static func from(code: Int32) -> Status {
        Status(rawValue: code) ?? .internalPanic
    }
}

public enum Tier: Int32 {
    case none = 0
    case lite = 1
    case pro = 2
    case premium = 3
    case ultra = 4

    public static func from(code: Int32) -> Tier {
        Tier(rawValue: code) ?? .none
    }
}

public enum LoaderError: Error {
    case libraryLoadFailed(String)
    case missingSymbol(String)
}

/// Thin dlopen wrapper. A second init replaces the process-wide native runtime.
public final class Client {
    private typealias InitFn = @convention(c) (UnsafePointer<CChar>?, UnsafePointer<CChar>?) -> Int32
    private typealias ActivateFn = @convention(c) (UnsafePointer<CChar>?) -> Int32
    private typealias ValidFn = @convention(c) () -> CBool
    private typealias TierFn = @convention(c) () -> Int32
    private typealias FeatureFn = @convention(c) (UnsafePointer<CChar>?) -> CBool
    private typealias StatusFn = @convention(c) () -> Int32

    private let handle: UnsafeMutableRawPointer
    private let initFn: InitFn
    private let activateFn: ActivateFn
    private let refreshFn: StatusFn
    private let validFn: ValidFn
    private let tierFn: TierFn
    private let featureFn: FeatureFn
    private let syncFn: StatusFn
    private let deactivateFn: StatusFn

    public init(libPath: String) throws {
        guard let handle = dlopen(libPath, RTLD_NOW) else {
            let reason = dlerror().map { String(cString: $0) } ?? "unknown dlopen error"
            throw LoaderError.libraryLoadFailed(reason)
        }
        do {
            self.handle = handle
            initFn = try Self.bind(handle, "fonitas_init")
            activateFn = try Self.bind(handle, "fonitas_activate")
            refreshFn = try Self.bind(handle, "fonitas_refresh")
            validFn = try Self.bind(handle, "fonitas_is_valid")
            tierFn = try Self.bind(handle, "fonitas_get_tier")
            featureFn = try Self.bind(handle, "fonitas_has_feature")
            syncFn = try Self.bind(handle, "fonitas_sync_jwks")
            deactivateFn = try Self.bind(handle, "fonitas_deactivate")
        } catch {
            dlclose(handle)
            throw error
        }
    }

    deinit {
        dlclose(handle)
    }

    public func initRuntime(appSlug: String, storageDir: String) throws {
        try check(appSlug.withCString { slug in
            storageDir.withCString { dir in
                initFn(slug, dir)
            }
        })
    }

    public func activate(licenseCode: String) throws {
        try check(licenseCode.withCString { activateFn($0) })
    }

    public func refresh() throws {
        try check(refreshFn())
    }

    public func isValid() -> Bool {
        validFn()
    }

    public func getTier() -> Tier {
        Tier.from(code: tierFn())
    }

    public func hasFeature(_ featureKey: String) -> Bool {
        featureKey.withCString { featureFn($0) }
    }

    public func syncJwks() throws {
        try check(syncFn())
    }

    public func deactivate() throws {
        try check(deactivateFn())
    }

    private func check(_ code: Int32) throws {
        if code != Status.ok.rawValue {
            throw Status.from(code: code)
        }
    }

    private static func bind<T>(_ handle: UnsafeMutableRawPointer, _ name: String) throws -> T {
        guard let symbol = dlsym(handle, name) else {
            throw LoaderError.missingSymbol(name)
        }
        return unsafeBitCast(symbol, to: T.self)
    }
}
