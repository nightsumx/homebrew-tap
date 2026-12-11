# typed: false
# frozen_string_literal: true

class Wisp < Formula
  desc "Tiny 891 KiB Rust OS that boots in 60ms — instant Linux-compatible sandboxes"
  homepage "https://github.com/nightsumx/wisp"
  url "https://github.com/nightsumx/wisp/releases/download/v0.1.0/wisp-0.1.0-darwin-arm64.tar.gz"
  version "0.1.0"
  sha256 "b2642b6427088c84bc1299427c8f8ed90d664ac8b386a97f5da78fc45dd177f3"
  license any_of: ["MIT", "Apache-2.0"]
  head "https://github.com/nightsumx/wisp.git", branch: "main"

  depends_on "python@3.12"
  depends_on arch: :arm64

  def install
    # Host control-plane CLI & sandbox/proxy/trace/MCP modules
    host_bridge_dst = libexec/"tools/host-bridge"
    host_bridge_dst.mkpath
    host_bridge_dst.install Dir["tools/host-bridge/*.py"]
    chmod 0755, host_bridge_dst/"wisp_cli.py"

    # Zero-dependency TypeScript SDK (@wisp-os/sdk)
    if (buildpath/"packages/sdk").exist?
      sdk_dst = libexec/"packages/sdk"
      sdk_dst.mkpath
      sdk_dst.install Dir["packages/sdk/*"]
    end

    # Native macOS Apple Virtualization.framework runner & 4K Metal display host
    if OS.mac? && (buildpath/"tools/vz-runner/vz-runner").exist?
      vz_dst = libexec/"tools/vz-runner"
      vz_dst.mkpath
      vz_dst.install buildpath/"tools/vz-runner/vz-runner"
      vz_dst.install buildpath/"tools/vz-runner/entitlements.plist" if (buildpath/"tools/vz-runner/entitlements.plist").exist?
      chmod 0755, vz_dst/"vz-runner"
    end

    if OS.mac? && (buildpath/"target/wisp-display").exist?
      disp_dst = libexec/"target"
      disp_dst.mkpath
      disp_dst.install buildpath/"target/wisp-display"
      chmod 0755, disp_dst/"wisp-display"
    end

    if (buildpath/"tools/mac-display").exist?
      md_dst = libexec/"tools/mac-display"
      md_dst.mkpath
      md_dst.install Dir["tools/mac-display/*"]
    end

    # Bundled AArch64 kernel Image (when packaged in a release tarball)
    kernel_rel = "kernel/target/aarch64-unknown-none-softfloat/release/Image"
    if (buildpath/kernel_rel).exist?
      kernel_dst = libexec/"kernel/target/aarch64-unknown-none-softfloat/release"
      kernel_dst.mkpath
      kernel_dst.install buildpath/kernel_rel
    elsif (buildpath/"kernel").exist?
      (libexec/"kernel").install Dir["kernel/*"]
    end

    # Bundled initramfs.cpio, initramfs-desktop.cpio & Alpine Ext2 rootfs
    if (buildpath/"rootfs/build").exist?
      rootfs_files = %w[initramfs.cpio initramfs-desktop.cpio disk-alpine.ext2]
                     .map { |name| buildpath/"rootfs/build"/name }
                     .select(&:exist?)
      unless rootfs_files.empty?
        rootfs_dst = libexec/"rootfs/build"
        rootfs_dst.mkpath
        rootfs_dst.install rootfs_files
      end
    elsif (buildpath/"rootfs").exist?
      (libexec/"rootfs").install Dir["rootfs/*"]
    end

    # Documentation & license
    %w[LICENSE README.md README.zh-CN.md].each do |file|
      doc.install buildpath/file if (buildpath/file).exist?
    end

    # Executable wrapper pointing to libexec/tools/host-bridge/wisp_cli.py
    python = Formula["python@3.12"].opt_bin/"python3.12"
    (bin/"wisp").write <<~EOS
      #!/bin/bash
      exec "#{python}" "#{libexec}/tools/host-bridge/wisp_cli.py" "$@"
    EOS
    chmod 0755, bin/"wisp"
  end

  def caveats
    <<~EOS
      Quick start:
        1. Verify hypervisors & boot artifacts:
             wisp doctor
        2. Download or verify prebuilt kernel + Alpine rootfs artifacts (if installed from --HEAD):
             wisp setup
        3. Launch an isolated AI Coding Agent sandbox:
             wisp run claude --workspace /path/to/repo --policy dev
        4. Connect with stock OpenSSH / VS Code Remote-SSH:
             wisp ssh my-task

      Optional: install QEMU (`brew install qemu`) if you also want the QEMU HVF backend
      alongside native macOS Apple Silicon Virtualization.framework (`vz-runner`).
      Zero-dependency TypeScript SDK (`@wisp-os/sdk`) is installed at:
        #{libexec}/packages/sdk
    EOS
  end

  test do
    assert_match "wisp", shell_output("#{bin}/wisp --help")
  end
end
