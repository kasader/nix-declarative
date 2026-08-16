_:
let
  matrix = import ../matrix.nix;
in
{
  # WhatsApp puppeting bridge. The module generates the appservice registration
  # on first start and adds it to Synapse's app_service_config_files itself, so
  # linking the two takes no configuration here beyond pointing at the domain.
  #
  # Login is `!wa login` to the bridge bot from a Matrix client, which prints a
  # QR code to pair as a linked device — the phone stays the primary device.
  services.mautrix-whatsapp = {
    enable = true;

    settings = {
      homeserver = {
        inherit (matrix) domain address;
      };

      appservice = {
        id = "whatsapp";
        bot = {
          username = "whatsappbot";
          displayname = "WhatsApp bridge bot";
        };
        # The module binds [::] by default. Nothing outside this box has any
        # business talking to an appservice.
        hostname = "localhost";
        port = 29318;
        address = "http://localhost:29318";
      };

      bridge = {
        # The module's default grants everyone "relay"; these two lines add the
        # levels that matter. Relaying is off below, so the leftover default is
        # inert — and with registration disabled there are no other accounts.
        permissions = {
          "${matrix.domain}" = "user";
          "${matrix.admin}" = "admin";
        };
        relay.enabled = false;
      };

      # Portals are left unencrypted. On a single-user homeserver that no one
      # else can reach, E2EE buys little and costs a lot: mautrix requires
      # cross-signed devices by default, so an unverified client silently stops
      # decrypting its own bridged messages. Turning this on means setting the
      # three flags below *and* moving pickle_key into an agenix environmentFile
      # — it is in the world-readable store here precisely because it currently
      # protects nothing.
      encryption = {
        allow = false;
        default = false;
        require = false;
        pickle_key = "mautrix.bridge.e2ee";
      };

      # No provisioning API: that exists for a web UI to drive logins, and the
      # bridge bot's chat commands do the same job here.
      provisioning.shared_secret = "disable";
    };
  };
}
