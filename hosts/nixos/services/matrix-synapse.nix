{ config, pkgs, ... }:
let
  matrix = import ../matrix.nix;
in
{
  # The homeserver the bridges hang off. Private: reachable from the LAN only,
  # federating with nobody. Each bridge registers itself as an appservice from
  # its own file under ./mautrix-*.nix — the mautrix modules append their
  # registration file to app_service_config_files themselves, so this file never
  # mentions them.
  services.matrix-synapse = {
    enable = true;

    # registration_shared_secret, macaroon_secret_key and form_secret live here
    # rather than in `settings`: everything under settings is rendered into a
    # world-readable file in the Nix store.
    extraConfigFiles = [ config.age.secrets.matrix-synapse-secrets.path ];

    settings = {
      server_name = matrix.domain;
      public_baseurl = matrix.baseUrl;

      # One plaintext client listener. No TLS because there is no certificate to
      # have for a name that resolves nowhere — the port is reachable from the
      # LAN only. Clients that refuse a plain-http homeserver (Element X, and
      # Element Web unless served from localhost) need a cert in front of this;
      # a DNS-01 ACME cert for the domain above is the upgrade path, and it is
      # the reason server_name is a real domain.
      listeners = [
        {
          inherit (matrix) port;
          bind_addresses = [ "0.0.0.0" ];
          type = "http";
          tls = false;
          x_forwarded = false;
          resources = [
            {
              names = [ "client" ];
              compress = false;
            }
          ];
        }
      ];

      # Federation off in both directions: no "federation" resource above, so
      # there is nothing to serve, and an empty whitelist, so there is nothing to
      # dial. Empty trusted_key_servers follows from that — with no remote
      # servers to talk to there are no remote signing keys to verify, and
      # leaving matrix.org in the list only has this box phone it on every start.
      federation_domain_whitelist = [ ];
      trusted_key_servers = [ ];

      # Accounts are minted with register_new_matrix_user against the shared
      # secret in extraConfigFiles. Nothing self-serve on a single-user server.
      enable_registration = false;

      # The preview spider would follow links out of bridged messages from
      # inside the LAN. Not a trade worth making for link thumbnails.
      url_preview_enabled = false;
    };
  };

  # Synapse's database — not the bridges', which each keep SQLite in their own
  # state directory (the mautrix modules' default, and plenty for one account
  # per network).
  #
  # The C collation is a hard Synapse requirement: it refuses to start against a
  # database created with any other, because string ordering would disagree with
  # what its indexes assume. initialScript runs only on the cluster's *first*
  # startup, which is right for a box where postgres exists for Synapse alone —
  # but on an already-initialised cluster these two statements have to be run by
  # hand instead. Auth is peer over the unix socket, so the role takes no
  # password: it is only reachable by the system user of the same name.
  services.postgresql = {
    enable = true;
    initialScript = pkgs.writeText "matrix-synapse-init.sql" ''
      CREATE ROLE "matrix-synapse" WITH LOGIN;
      CREATE DATABASE "matrix-synapse" WITH OWNER "matrix-synapse"
        TEMPLATE template0
        LC_COLLATE = "C"
        LC_CTYPE = "C";
    '';
  };

  # Clients only. The appservice ports stay on loopback and are never opened.
  networking.firewall.allowedTCPPorts = [ matrix.port ];

  # For register_new_matrix_user, which is how accounts get created here.
  environment.systemPackages = [ config.services.matrix-synapse.package ];
}
