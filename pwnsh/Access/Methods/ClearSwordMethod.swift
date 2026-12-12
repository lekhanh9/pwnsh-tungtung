import Foundation

/// ClearSword kernel exploit (CVE-2025-43520), ported for iPhone X / A11 on
/// iOS 16.7.16 (build 20H392).
///
/// `activate()` establishes kernel read/write and then calls
/// `cs_unsandbox_self()`. That last step is intentionally a stub in
/// `pwnsh/Exploit/ClearSword/cs_shim.c`; until it is implemented this method
/// throws, and `AccessResolver` falls back to the next method (normally
/// `JailbreakMethod` on a Dopamine device). That keeps a half-finished kernel
/// exploit from ever reporting bogus filesystem access.
struct ClearSwordMethod: AccessMethod {
    let id = "clear_sword"
    let name = "ClearSword (kernel r/w)"
    let credit = "TheRealClarity / opa334 (DarkSword CVE-2025-43520)"
    let sourceURL = "https://github.com/TheRealClarity/ClearSword"

    /// Flip to `true` only after you have implemented `cs_unsandbox_self()`.
    /// While `false`, the method is not selectable at all (empty version range),
    /// so pwnsh never runs a half-finished kernel exploit on launch.
    static let enabled = false

    // Only the exact build this port was reconciled against. Widen deliberately.
    var supportedVersions: [ClosedRange<IOSVersion>] {
        Self.enabled ? [IOSVersion(16, 7, 16)...IOSVersion(16, 7, 16)] : []
    }

    /// Build stamped into the offsets in `utils.c` (`offsets_init`). The exploit
    /// offsets are build-specific, so refuse to run on anything else.
    static let supportedBuild = "20H392"

    /// iPhone X is d22ap / d221ap (iPhone10,3 / iPhone10,6). iPhone 8/8 Plus are
    /// also A11 (iPhone10,1/10,4); allow the whole iPhone10 family but log it.
    static let supportedMachinePrefix = "iPhone10,"

    let requiredEntitlements: [String] = []
    let accessLevel: AccessLevel = .kernelRW

    let mechanism =
        "ClearSword kernel r/w (DarkSword race in cluster_write_contig / " +
        "cluster_read_contig), then patch the current process out of its " +
        "App Sandbox. Offsets reconciled for iOS 16.7.16 build 20H392 / A11."

    func activate() throws -> FileHandle {
        guard Self.enabled else {
            throw AccessError.notImplemented(
                "ClearSword is scaffolded but disabled — set ClearSwordMethod.enabled = true " +
                "after implementing cs_unsandbox_self()"
            )
        }

        let version = IOSVersion.current()
        guard supports(version) else {
            throw AccessError.unsupportedVersion(version)
        }

        let build = IOSVersion.systemBuildIdentifier() ?? "unknown"
        guard build == Self.supportedBuild else {
            throw AccessError.activationFailed(
                "ClearSword offsets are for build \(Self.supportedBuild), device reports \(build)"
            )
        }

        let machine = Self.deviceMachine()
        guard machine.hasPrefix(Self.supportedMachinePrefix) else {
            throw AccessError.activationFailed(
                "ClearSword offsets are for A11 (\(Self.supportedMachinePrefix)*), device reports \(machine)"
            )
        }

        // 1. Establish kernel read/write (may take a few seconds).
        let r = cs_init()
        guard r == 0, cs_is_ready() else {
            throw AccessError.activationFailed("ClearSword exploit failed (code \(r))")
        }

        // 2. Turn kernel r/w into filesystem access. NOT IMPLEMENTED YET.
        guard cs_unsandbox_self() == 0 else {
            throw AccessError.notImplemented(
                "ClearSword: kernel r/w OK (base \(String(format: "%#llx", cs_kernel_base()))), " +
                "but cs_unsandbox_self() is still a stub — see pwnsh/Exploit/ClearSword/cs_shim.c"
            )
        }

        // 3. Only claim success if we can actually touch the target tree.
        guard access("/var/mobile", R_OK | W_OK) == 0 else {
            throw AccessError.activationFailed(
                "ClearSword: kernel r/w OK but /var/mobile is still not writable"
            )
        }

        return PosixFileHandle()
    }

    func canRead(path: String) -> Bool { true }
    func canWrite(path: String) -> Bool { true }

    private static func deviceMachine() -> String {
        var size = 0
        guard sysctlbyname("hw.machine", nil, &size, nil, 0) == 0, size > 0 else {
            return "unknown"
        }
        var buffer = [CChar](repeating: 0, count: size)
        guard sysctlbyname("hw.machine", &buffer, &size, nil, 0) == 0 else {
            return "unknown"
        }
        return String(cString: buffer)
    }
}
