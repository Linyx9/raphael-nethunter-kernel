# Linyx-NH — Kali NetHunter Kernel for Xiaomi raphael (crDroid Android 16)

A NetHunter-capable Android kernel for the **Xiaomi Redmi K20 Pro / Mi 9T Pro
(`raphael`)**, built on the **crDroid Android 16** kernel source
(`4.14.357-openela`). It keeps crDroid's KernelSU-Next + SUSFS root and adds the
wireless, HID and USB features Kali NetHunter needs — plus three fixes to
crDroid's own `clone3` backport that are required for the Kali chroot to run.

> **Scope / ethics:** this kernel is for **authorized** security testing,
> learning and research on hardware and networks **you own or have explicit
> permission to test**. Wireless injection, deauth and HID attacks are illegal
> against systems you do not control.

Kernel string: `4.14.357-openela-Linyx-NH`

---

## Features

| Area | What works |
|------|------------|
| **Root** | KernelSU-Next v3.3.0 + SUSFS v2.2.0 (inherited from crDroid source) |
| **WiFi monitor + injection** | mac80211 injection patch; USB adapters below |
| **USB WiFi adapters** | Atheros AR9271/AR7010 (`ath9k_htc`), AR9170 (`carl9170`), Ralink RT2800/RT73, Realtek RTL8187, **RTL8188EUS** (TL-WN722N v2/v3, aircrack-ng driver), RTL8xxxu, MediaTek MT7601U, ZyDAS ZD1211 |
| **Firmware built-in** | MT7601U, RT2870/RT73, AR9271, AR7010, AR9170 compiled into the kernel (`CONFIG_EXTRA_FIRMWARE`) — no separate firmware module, no udev/metamodule dependency |
| **HID attacks** | USB HID gadget (`CONFIG_USB_CONFIGFS_F_HID`) — phone acts as a USB keyboard; works with NetHunter DuckHunter HID and the CLI tools in [`nethunter/hid-tools`](nethunter/hid-tools) |
| **Bluetooth** | USB Bluetooth dongles (CSR, Broadcom, Realtek) |
| **USB serial / Ethernet** | FTDI, CH340, CP210x, PL2303, CDC-ACM; ASIX / RTL8152 USB Ethernet |
| **SDR** | RTL-SDR dongles (`rtl28xxu`) |
| **Kali chroot** | Full glibc threading fixed (see below) — `apt`, `dpkg`, `wifite`, `airmon-ng`, Python, hashcat all run |

### Verified on-device
- Boots on crDroid Android 16, root intact (KernelSU-Next "Working").
- TL-WN722N v2/v3: monitor mode + injection (`aireplay-ng --test` 100%), WPS crack via `wifite`.
- MT7601U: firmware loads from kernel, device enumerates.
- HID: phone typed into a PC as a USB keyboard end-to-end.

### Known limitations
- The phone's **internal** Qualcomm WiFi (`qcacld`) does **not** support monitor
  mode or injection — use a USB adapter.
- RTL8812AU/8821AU, RTL88x2BU, MT7610U/MT7612U are **not** included (need
  out-of-tree drivers on 4.14).
- Inside the Kali chroot plain `lsusb` prints nothing (no udev) — use `lsusb -t`.
- `CONFIG_FW_LOADER_USER_HELPER_FALLBACK` **must stay `=y`** (stock default);
  disabling it breaks Qualcomm IPA firmware loading and bootloops the device.

---

## What this adds over stock crDroid

Base: `crdroidandroid/android_kernel_xiaomi_sm8150`, branch `16.0-raphael`.
On top of it (`git log`):

| Commit | Purpose |
|--------|---------|
| `build: fix compile.h when clang -v prints extra lines` | Build fix when the host has CUDA (clang prints an extra `-v` line). |
| `nethunter: mac80211 injection` | Kali's mac80211 packet-injection patch. |
| `nethunter: fix ath9k naming conflict` | Resolve an AR9271 symbol clash so the kernel links. |
| `staging: add aircrack-ng rtl8188eus …` | In-tree [aircrack-ng/rtl8188eus](https://github.com/aircrack-ng/rtl8188eus) driver for TL-WN722N v2/v3 (monitor + injection); 4.14's `rtl8xxxu` doesn't support this chip. |
| `fork: fix clone3 backport (copy args from user, adjust stack)` | crDroid's `clone3` never copied its args from userspace and started threads at the wrong end of the stack — glibc threads hung or aborted. |
| `arm64: implement copy_thread_tls (required by clone3)` | `clone3` passes TLS in `struct clone_args`; arm64 read it from `x3`, so glibc threads segfaulted. |

The last two are **crDroid bugs**, not NetHunter changes — Android's bionic never
uses `clone3`, so they were invisible until Kali's glibc exercised it.

NetHunter config fragment: [`nethunter/nethunter.config`](nethunter/nethunter.config).

---

## Building

Requirements: Linux host, `git`, `make`, `bc`, `bison`, `flex`, `cpio`, `ccache`,
system `dtc` (the in-tree 1.4.4 can't parse Xiaomi overlays), and a
[Proton Clang](https://github.com/kdrag0n/proton-clang) toolchain.

```bash
git clone <this-repo> raphael-crdroid-kernel
cd raphael-crdroid-kernel

# point to your toolchain (default: ~/toolchain/proton-clang)
export TOOLCHAIN=$HOME/toolchain/proton-clang

./nethunter/build.sh nethunter     # NetHunter build
./nethunter/build.sh stock         # plain crDroid kernel
./nethunter/build.sh clean         # wipe out/
```

The script sets `DTC_EXT=/usr/bin/dtc`, keeps Proton Clang **off** `PATH` (its
old `ld` breaks host-tool linking against newer glibc) via a shim dir, embeds the
USB-WiFi firmware from [`firmware-blobs/`](firmware-blobs), and packages the
result with AnyKernel3. Output: a flashable `raphael-nethunter-<version>.zip`.

> **AnyKernel3:** clone [osm0sis/AnyKernel3](https://github.com/osm0sis/AnyKernel3)
> next to the kernel (or point `AK3=` at it). This repo's `anykernel.sh` is set
> for raphael (A-only, replaces `Image` only, leaves ramdisk/dtb untouched).

---

## Installing

1. Flash crDroid Android 16 for `raphael`.
2. Boot it once (confirm it starts on its own kernel).
3. In recovery (OrangeFox/TWRP) or Kernel Flasher, flash
   `raphael-nethunter-<version>.zip`. It only replaces the kernel `Image`.
4. Boot, open **KernelSU Next Manager** → confirm "Working".
5. Install a mounting metamodule (e.g. `hybrid_mount`) so modules mount, then
   install the Kali NetHunter module and set up the chroot.

> crDroid OTA updates overwrite the kernel — re-flash the NetHunter zip after each update.

**Back up `boot` first:**
```bash
adb shell su -c "dd if=/dev/block/bootdevice/by-name/boot of=/sdcard/boot-backup.img"
```
If it won't boot, re-flash crDroid's zip (restores the stock kernel, keeps data).

---

## HID attack usage

See [`nethunter/hid-tools`](nethunter/hid-tools). After plugging the phone into
a target over USB (Android reverts the gadget on connect, so set up **after**
plugging in), as root:

```bash
sh hid_setup.sh                       # creates /dev/hidg0 (once per connection)
python3 hid_type.py "some text"
python3 hid_type.py --key ENTER
python3 hid_type.py --combo GUI r
```

NetHunter's **DuckHunter HID** works too (it manages the gadget itself).

---

## Credits

- [crDroid](https://github.com/crdroidandroid) — kernel source
- [Kali NetHunter](https://gitlab.com/kalilinux/nethunter) — injection patch, chroot
- [aircrack-ng/rtl8188eus](https://github.com/aircrack-ng/rtl8188eus) — TL-WN722N v2/v3 driver
- [KernelSU-Next](https://github.com/KernelSU-Next/KernelSU-Next) + SUSFS — root (via crDroid)
- [osm0sis/AnyKernel3](https://github.com/osm0sis/AnyKernel3) — packaging

## License

GPL-2.0 — same as the Linux kernel. See [`COPYING`](COPYING).
