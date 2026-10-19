# Edit this configuration file to define what should be installed on
# your system. Help is available in the configuration.nix(5) man page, on
# https://search.nixos.org/options and in the NixOS manual (`nixos-help`).

{ pkgs, ... }:

{
  imports = [
    # Include the results of the hardware scan.
    ./hardware-configuration.nix
    ./services/tailscale.nix
    ./services/matrix-synapse.nix
    ./services/mautrix-whatsapp.nix
    ./services/mautrix-telegram.nix
    ./services/mautrix-instagram.nix
    ../../profiles/nixos/base.nix
  ];

  # Use the systemd-boot EFI boot loader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  networking = {
    hostName = "nixos";
    networkmanager.enable = true;
  };

  # Set your time zone.
  # time.timeZone = "Europe/Amsterdam";

  services.openssh = {
    enable = true;
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "no";
    };
  };

  security.sudo.wheelNeedsPassword = false;

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users.kasada = {
    isNormalUser = true;
    extraGroups = [
      "wheel"
      "networkmanager"
    ]; # Enable ‘sudo’ for the user.
    packages = with pkgs; [
      tree
      vim
      git
    ];
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIGTzdbcvGlOFncCHcBN91i/JvY1X9YBmj1ZNhbElfv+e sasha@diarkis.io"
    ];
  };

  environment.enableAllTerminfo = true;

  # Decrypted at activation into /run/agenix using this host's
  # /etc/ssh/ssh_host_ed25519_key. Never enters the Nix store. Each is owned by
  # the service that reads it, since both are read by a hardened unit running as
  # its own user rather than by root.
  age.secrets = {
    matrix-synapse-secrets = {
      file = ./secrets/matrix-synapse-secrets.age;
      owner = "matrix-synapse";
      group = "matrix-synapse";
    };
    mautrix-telegram-env = {
      file = ./secrets/mautrix-telegram-env.age;
      owner = "mautrix-telegram";
      group = "mautrix-telegram";
    };
  };

  # List packages installed in system profile.
  environment.systemPackages = with pkgs; [
    vim
  ];

  # Sandy Bridge is old enough that the shipped CPU microcode has known errata
  # fixed only by a runtime update.
  hardware.cpu.intel.updateMicrocode = true;

  # Every mautrix bridge links libolm, which nixpkgs marks insecure: its known
  # vulnerabilities are side-channel attacks on the Olm/Megolm implementation,
  # i.e. they are reachable only through end-to-end encryption. The bridges here
  # all run with encryption disabled (see ./services/mautrix-whatsapp.nix), so
  # the library is linked but never called. Turning E2EE on for any bridge makes
  # this line load-bearing again and it should be reconsidered then — the Go
  # bridges can be built with `withGoolm = true` to drop libolm entirely, though
  # upstream calls that implementation experimental.
  nixpkgs.config.permittedInsecurePackages = [ "olm-3.2.16" ];

  # List services that you want to enable:

  # Open ports in the firewall.
  # networking.firewall.allowedTCPPorts = [ ... ];
  # networking.firewall.allowedUDPPorts = [ ... ];
  # Or disable the firewall altogether.
  # networking.firewall.enable = false;

  # This option defines the first version of NixOS you have installed on this particular machine,
  # and is used to maintain compatibility with application data (e.g. databases) created on older NixOS versions.
  #
  # Most users should NEVER change this value after the initial install, for any reason,
  # even if you've upgraded your system to a new NixOS release.
  #
  # This value does NOT affect the Nixpkgs version your packages and OS are pulled from,
  # so changing it will NOT upgrade your system - see https://nixos.org/manual/nixos/stable/#sec-upgrading for how
  # to actually do that.
  #
  # This value being lower than the current NixOS release does NOT mean your system is
  # out of date, out of support, or vulnerable.
  #
  # Do NOT change this value unless you have manually inspected all the changes it would make to your configuration,
  # and migrated your data accordingly.
  #
  # For more information, see `man configuration.nix` or https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion .
  system.stateVersion = "26.05"; # Did you read the comment?

}
