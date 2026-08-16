_:
let
  matrix = import ../matrix.nix;
in
{
  # Instagram DM bridge. Instagram and Facebook Messenger are one binary
  # upstream (mautrix-meta), configured per network by `network.mode`; the NixOS
  # module models that as named instances, so adding Messenger later is a second
  # instance beside this one rather than another service.
  #
  # Login is `!meta login` to the bridge bot, which asks for the session cookies
  # of a logged-in instagram.com browser session.
  services.mautrix-meta.instances.instagram = {
    enable = true;

    settings = {
      homeserver = {
        inherit (matrix) domain address;
      };

      appservice = {
        id = "instagram";
        bot = {
          username = "instagrambot";
          displayname = "Instagram bridge bot";
        };
        hostname = "localhost";
        port = 29319;
        address = "http://localhost:29319";
      };

      network.mode = "instagram";

      bridge.permissions = {
        "${matrix.domain}" = "user";
        "${matrix.admin}" = "admin";
      };

      # This module is the one that ships encryption *required* by default,
      # which would leave an unverified client unable to read its own portals.
      # Off here for the reason spelled out in ./mautrix-whatsapp.nix.
      encryption = {
        allow = false;
        default = false;
        require = false;
      };
    };
  };
}
