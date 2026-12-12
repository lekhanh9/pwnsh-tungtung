# Building pwnsh without a Mac

The iOS app itself still needs Xcode, but you do **not** need a Mac in front of
you: GitHub can run the macOS build for you and hand you a ready `.ipa`.

A workflow is included at `.github/workflows/build-ipa.yml`.

## 1. Push this repo (with the workflow) to GitHub

```bash
unzip pwnsh-tungtung-20H392.zip
cd pwnsh-tungtung
git add -A
git commit -m "build: add GitHub Actions IPA workflow"
git push
```

## 2. Run the build

- Open the repo on GitHub → **Actions** → **Build IPA** → **Run workflow**.
- It also runs automatically on pushes that touch `pwnsh/**` or `project.yml`.
- Wait ~10–20 minutes (first run resolves Swift packages: Citadel, swift-nio).

When it finishes:

- Download the **pwnsh-ipa** artifact (contains `pwnsh.ipa` + `pwnsh.ipa.sha256`).

The workflow:

- runs on `macos-14`,
- `xcodegen generate`,
- builds `Release` for `iphoneos` with code signing disabled,
- **ad-hoc signs** the `.app` with `pwnsh/pwnsh.entitlements` (`codesign -s -`),
  so the `IOSurfaceRootUserClient` / app-group entitlements are embedded without
  any Apple Developer certificate,
- zips `Payload/` into a normal `.ipa`.

## 3. Install on the jailbroken iPhone

Since the device is already jailbroken, install the fake-signed IPA directly:

- copy `pwnsh.ipa` to the device (AirDrop/Files/scp), then from a root shell:
  ```sh
  ipainstaller /var/mobile/Downloads/pwnsh.ipa
  ```
- or use Sileo/Zebra's “Install from file” if your repo has an installer that
  accepts local IPAs.

If `ipainstaller` is not installed:

```sh
sileo install ipainstaller
# or: apt-get install ipainstaller   (Procursus)
```

If installation is rejected by `installd`, install it as a jailbreak package
(`.deb`) instead — put the already-signed `pwnsh.app` in `/Applications` and
`ldid`/`codesign` it in `postinst`. Ask and this can be added to the workflow.

## 4. Important

- `ClearSwordMethod.enabled` is still **false**, so this build runs the normal
  `JailbreakMethod` and never starts the ClearSword kernel exploit.
- The IPA is ad-hoc signed, not signed with an Apple certificate. That is fine
  on a jailbroken device, but it will **not** install on a stock device.
- The build only proves it compiles/links. Kernel exploits still need a spare
  device and a real test.
