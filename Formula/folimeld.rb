class Folimeld < Formula
  desc "Visual PDF page editor"
  homepage "https://github.com/tyamada/Folimeld"
  url "https://github.com/tyamada/Folimeld/releases/download/macos-source-v0.3.11/folimeld-0.3.11-source.tar.gz"
  version "0.3.11"
  sha256 "82758338b774f596a1bd66cd2809a6e4854cc97ff99985ed9416d4a8a4e8deea"
  license "AGPL-3.0-only"

  depends_on "python@3.14"
  depends_on arch: :arm64
  depends_on macos: :sequoia

  resource "pyside6" do
    url "https://files.pythonhosted.org/packages/ae/b5/99ff75f604d69eda1c5d1fe85cc43fb697d95eabc30ba86af099c2ddcd96/pyside6-6.11.2-cp310-abi3-macosx_13_0_universal2.whl"
    sha256 "13a3c79816879d9743672a669f1988f74459a78f89a97a2624fae4fe059ffa3a"
  end

  resource "pyside6-addons" do
    url "https://files.pythonhosted.org/packages/e3/91/339fe9f7c94163815004ccd6b5c58b926b2dfb4e51c3b5563d412eab151f/pyside6_addons-6.11.2-cp310-abi3-macosx_13_0_universal2.whl"
    sha256 "354c574a839f7d0751960ba03f33bec87c95e0f2796dca3287f54d03abe97dac"
  end

  resource "pyside6-essentials" do
    url "https://files.pythonhosted.org/packages/6f/16/0b7ecf89ebada82ed0430be33809ff325761ece83104f8635b1bd101fcd0/pyside6_essentials-6.11.2-cp310-abi3-macosx_13_0_universal2.whl"
    sha256 "77795c145202e65a78d88f7cd409d186e3ba23d159bdb3ba2dcd159ae5e5f0d9"
  end

  resource "cffi" do
    url "https://files.pythonhosted.org/packages/b3/a9/9db617d05d7367c1ad0ab00b3aa6e6f9281edd689b4ee9ea0e5a84e89c97/cffi-2.1.1-cp314-cp314-macosx_11_0_arm64.whl"
    sha256 "661c298b4821edebead0c91edd2b00374d67ad7c5a1f7a91d4442633b79d6a72"
  end

  resource "cryptography" do
    url "https://files.pythonhosted.org/packages/e5/56/d194340cc4a57535e82e1bee9e89667ac4b7c13b5d3f59686deae3094dd5/cryptography-50.0.2-cp311-abi3-macosx_11_0_arm64.whl"
    sha256 "fa8f5efb344d6908a1ce62f4a24e2e5780f825d6f53f5f50ec5ffacac72936cb"
  end

  resource "pillow" do
    url "https://files.pythonhosted.org/packages/c7/da/32c752228ae345f489e3a42499d817b6c3996da7e8a3bc7a04fc806b243b/pillow-12.3.0-cp314-cp314-macosx_11_0_arm64.whl"
    sha256 "e158cb00350dc278f3b91551101aa7d12415a66ebf2c91d8d5ac14e56ddd3ad0"
  end

  resource "pycparser" do
    url "https://files.pythonhosted.org/packages/b6/ae/315bbeee126a769cbde43cf4908acb4b40408d8bf8bbf334dd7368d8dadf/pycparser-3.12-py3-none-any.whl"
    sha256 "a076f3f489b39b43ed13563a1dafe42447445bec2e294154ec5c57fcdda4c85e"
  end

  resource "pymupdf" do
    url "https://files.pythonhosted.org/packages/fa/01/3591f781b417b382a8487a2356e927acfe858b1043bab0ec47f6805bb109/pymupdf-1.28.2-cp310-abi3-macosx_11_0_arm64.whl"
    sha256 "7113846b35dbf0a033f088e4f4fb543dabeb4b0b12c112966a1ca1ee2d5eacae"
  end

  resource "shiboken6" do
    url "https://files.pythonhosted.org/packages/47/44/11bf71c36e71936ab4e923e5dd23599dab527c4488b01860b0f689ce9947/shiboken6-6.11.2-cp310-abi3-macosx_13_0_universal2.whl"
    sha256 "53659683b1f7a08e9f87eff9b1065f1ceb7110cd7a4bc09fdf5efe43d286604d"
  end

  def install
    app = libexec/"app"
    app.install "main.py", "launch_homebrew.py", "folimeld", "assets", "locales", "licenses", "LICENSE"

    system Formula["python@3.14"].opt_bin/"python3.14", "-m", "venv", libexec
    mkdir "wheelhouse" do
      wheels = resources.map do |dependency|
        # Preserve the original wheel filename when copying from Homebrew's cache.
        wheel = Pathname.pwd/File.basename(dependency.url)
        dependency.verify_download_integrity(dependency.cached_download)
        cp dependency.cached_download, wheel
        wheel.to_s
      end
      system libexec/"bin/python", "-m", "pip", "--isolated", "install",
        "--no-index", "--no-deps", *wheels
    end
    system libexec/"bin/python", "-m", "pip", "--isolated", "check"

    # Folimeld uses Qt Widgets and does not need these optional SQL plugins.
    # The wheel links them to database clients outside its own distribution.
    sql_plugins = libexec/"lib/python3.14/site-packages/PySide6/Qt/plugins/sqldrivers"
    %w[libqsqlmimer.dylib libqsqlodbc.dylib libqsqlpsql.dylib].each do |plugin|
      rm_f sql_plugins/plugin
    end

    (bin/"folimeld").write <<~SH
      #!/bin/sh
      exec "#{libexec}/bin/python" "#{app}/launch_homebrew.py" "$@"
    SH
  end

  test do
    ENV["QT_QPA_PLATFORM"] = "offscreen"
    system libexec/"bin/python", "-c", <<~PYTHON
      import sys
      sys.path.insert(0, "#{libexec}/app")
      from folimeld import __version__
      from folimeld.app import QApplication
      from cryptography.hazmat.primitives import hashes
      import pymupdf

      assert __version__ == "#{version}"
      app = QApplication([])
      with pymupdf.open() as document:
          document.new_page()
          assert document.page_count == 1
      assert hashes.SHA256().digest_size == 32
    PYTHON
  end
end
