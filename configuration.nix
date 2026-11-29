# System, usługi i jedna lista ręcznie dodawanych programów.
{
  config,
  lib,
  pkgs,
  inputs,
  niriPackage,
  ...
}:
let
  system = pkgs.stdenv.hostPlatform.system;
  syncthingCfg = config.services.syncthing;
in
{
  imports = [
    ./hardware.nix
    inputs.home-manager.nixosModules.home-manager
    inputs.noctalia-greeter.nixosModules.default
  ];

  nixpkgs.config.allowUnfree = true;

  # Tylko pi i Codex z unstable; pozostałe pakiety z 26.05.
  nixpkgs.overlays = [
    (final: prev: {
      inherit (inputs.nixpkgs-unstable.legacyPackages.${prev.stdenv.hostPlatform.system})
        pi-coding-agent
        codex
        ;
    })
  ];

  # Bootloader
  boot.loader.systemd-boot.enable = true;
  boot.loader.systemd-boot.configurationLimit = 5;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.loader.timeout = 0;

  # Sieć i czas
  networking.hostName = "echo";
  networking.networkmanager.enable = true;
  time.timeZone = "Europe/Warsaw";

  # Sprzęt i zasilanie
  services.fwupd.enable = true;
  hardware.bluetooth.enable = true;
  services.power-profiles-daemon.enable = true;
  services.upower.enable = true;

  environment.variables = {
    XKB_DEFAULT_LAYOUT = "pl";
    DISABLE_TELEMETRY = "1";
    DISABLE_ERROR_REPORTING = "1";
    CLAUDE_CODE_DISABLE_FEEDBACK_SURVEY = "1";
  };

  # Dźwięk
  security.rtkit.enable = true;
  services.pulseaudio.enable = false;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  # Magazyn kluczy
  services.gnome.gnome-keyring.enable = true;
  security.pam.services.login.enableGnomeKeyring = true;

  users.users.echo = {
    isNormalUser = true;
    extraGroups = [
      "wheel"
      "networkmanager"
      "plugdev"
    ];
  };

  fonts.packages = with pkgs; [ nerd-fonts.jetbrains-mono ];

  # Nix i cache Noctalii
  nix.settings = {
    experimental-features = [
      "nix-command"
      "flakes"
    ];
    extra-substituters = [ "https://noctalia.cachix.org" ];
    extra-trusted-public-keys = [
      "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
    ];
  };

  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 30d";
  };

  # Syncthing — foldery i urządzenia nadal ustawiasz w panelu.
  services.syncthing = {
    enable = true;
    user = "echo";
    group = "users";
    dataDir = "/home/echo";
    configDir = "/home/echo/.local/state/syncthing";
    guiAddress = "127.0.0.1:8384";
    openDefaultPorts = true;
    overrideDevices = false;
    overrideFolders = false;
    settings.options = {
      localAnnounceEnabled = true;
      globalAnnounceEnabled = true;
      relaysEnabled = true;
      natEnabled = false;
      urAccepted = -1;
    };
  };

  # Wyłącza mapowanie portów routera jeszcze przed startem Syncthinga.
  systemd.services.syncthing.serviceConfig.ExecStartPre =
    pkgs.writeShellScript "syncthing-prestart" ''
      umask 0077
      ${lib.getExe syncthingCfg.package} generate --config ${lib.escapeShellArg syncthingCfg.configDir} --data ${lib.escapeShellArg syncthingCfg.databaseDir} >/dev/null
      ${pkgs.xmlstarlet}/bin/xmlstarlet ed -L -u /configuration/options/natEnabled -v false ${lib.escapeShellArg "${syncthingCfg.configDir}/config.xml"}
    '';

  # WireGuard — tylko sieć 10.100.0.0/24 idzie przez tunel.
  networking.wireguard.interfaces.wg0 = {
    ips = [ "10.100.0.2/24" ];
    privateKeyFile = "/var/lib/secrets/wg-laptop-private";
    peers = [
      {
        publicKey = "vaWpDuPHsQtGDMPC3SyqGaDPISriLzc8QVSJL3EmqXM=";
        allowedIPs = [ "10.100.0.0/24" ];
        endpoint = "192.168.1.24:51820";
        persistentKeepalive = 25;
      }
    ];
  };

  # Tor — lokalne proxy SOCKS do połączeń z serwerem przez .onion.
  services.tor = {
    enable = true;
    client.enable = true;
  };

  # Noctalia — ekran logowania. Samą powłokę uruchamia konfiguracja Niri.
  programs.noctalia-greeter = {
    enable = true;
    settings.keyboard.layout = "pl";
  };
  services.displayManager.sessionPackages = [ niriPackage ];

  # Programy na stałe dopisujesz tutaj. Zwykły pakiet = jedna nazwa z Nixpkgs.
  environment.systemPackages = with pkgs; [
    # Terminal i narzędzia
    vim
    vis
    emacs-nox
    wget
    git
    gh
    tree
    jq
    ripgrep
    fd
    nixfmt

    # Aplikacje
    obsidian
    ghostty
    foliate
    tor-browser
    librewolf
    pavucontrol
    fastfetch
    cpufetch
    prismlauncher

    # Agenci AI
    claude-code
    pi-coding-agent
    codex

    # C/C++
    clang
    llvm
    cmake
    ninja

    # Rust
    cargo
    rustc
    rustfmt
    clippy
    rust-analyzer

    # Zig
    zig
    zls

    # Perl
    perl

    # OCaml
    ocaml
    ocamlPackages.ocaml-lsp

    # Python z PyMuPDF dla pdf-reader; Node.js także dla narzędzi.
    (python3.withPackages (ps: [ ps.pymupdf ]))
    nodejs_22

    # Multimedia
    yt-dlp
    ffmpeg
    sox

    # Narzędzia pulpitu i zrzuty ekranu
    grim
    slurp
    wl-clipboard
    xwayland-satellite

    # VM w terminalu: qemu-system-x86_64 -nographic
    qemu_kvm

    # SSH przez SOCKS: wariant OpenBSD obsługuje nc -X 5.
    netcat-openbsd

    # Wyjątki: skonfigurowany pakiet, zewnętrzne źródła i lokalna definicja.
    niriPackage
    inputs.noctalia.packages.${system}.default
    inputs.zen-browser.packages.${system}.default
    (callPackage ./keybr-tui.nix { })
  ];

  # Ustawienia konta są w home.nix, nie na drugiej liście programów.
  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    backupFileExtension = "backup";
    users.echo = import ./home.nix;
  };

  system.stateVersion = "26.05";
}
