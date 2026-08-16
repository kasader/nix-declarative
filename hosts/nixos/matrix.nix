# The homeserver facts Synapse and all three bridges share. A plain attrset, NOT
# a module — the files under ./services read it with `import`, so it must never
# appear in an `imports` list.
#
# Same reasoning as nixbox's tunnel.nix: these values are repeated by four
# services, and a bridge pointed at a domain the homeserver does not answer to
# fails as a permission error at runtime, not as a build error.
let
  # Baked into every user and room ID this server ever mints, and unchangeable
  # afterwards — which is why it is a domain I own rather than a .vpn or .local
  # name. The server is private today; this keeps federation and a real
  # certificate available later without re-minting every account. Nothing has to
  # resolve it: clients are handed baseUrl below explicitly.
  domain = "matrix.kasader.dev";

  port = 8008;
in
{
  inherit domain port;

  # Where the appservices reach the homeserver. Loopback — all four run here.
  address = "http://localhost:${toString port}";

  # What *clients* dial. Synapse only uses it to build the links it hands out,
  # so a wrong value fails quietly; update it if the box gains a LAN name or the
  # homeserver ever moves behind a proxy.
  baseUrl = "http://nixos:${toString port}/";

  admin = "@kasada:${domain}";
}
