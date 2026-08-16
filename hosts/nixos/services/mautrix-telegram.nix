{ config, ... }:
let
  matrix = import ../matrix.nix;
in
{
  # Telegram puppeting bridge. Unlike the other two this one needs credentials
  # before it will start: a Telegram API id and hash, issued per-developer at
  # https://my.telegram.org/apps. They arrive as environment variables rather
  # than settings — mautrix-python reads MAUTRIX_TELEGRAM_<SECTION>_<KEY> over
  # the config file, which keeps them out of the Nix store.
  #
  # Login is `!tg login` to the bridge bot, then the code Telegram sends to the
  # account's other sessions.
  services.mautrix-telegram = {
    enable = true;

    environmentFile = config.age.secrets.mautrix-telegram-env.path;

    settings = {
      homeserver = {
        inherit (matrix) domain address;
      };

      appservice = {
        id = "telegram";
        bot_username = "telegrambot";
        bot_displayname = "Telegram bridge bot";
        # The module's defaults are 0.0.0.0:8080 — bind loopback instead, and
        # move off a port something else on this box will eventually want.
        hostname = "localhost";
        port = 29317;
        address = "http://localhost:29317";

        # Both exist for an external web UI to drive; the bot's chat commands
        # cover everything a single user needs.
        provisioning.enabled = false;
        public.enabled = false;
      };

      bridge = {
        # "full" is puppeting plus room creation; the module's default leaves
        # everyone else at "relaybot", which is inert with no relaybot token set.
        permissions = {
          "${matrix.domain}" = "full";
          "${matrix.admin}" = "admin";
        };

        # Off for the same reason as the other two bridges — see the note in
        # ./mautrix-whatsapp.nix.
        encryption = {
          allow = false;
          default = false;
        };
      };
    };
  };
}
