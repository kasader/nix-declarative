{
  config,
  lib,
  pkgs,
  isDarwin,
  ...
}:
let
  cfg = config.custom.documents;

  # TODO:  poppler 26.05 added a std::mutex to PopplerPage but never constructs it,
  # so the zeroed GObject memory fails to lock on macOS and aborts every render.
  # Fixed upstream in 26.07 (poppler#1743); drop once nixpkgs stable has it.
  pdfarranger =
    if isDarwin then
      pkgs.pdfarranger.override {
        poppler_gi = pkgs.poppler_gi.overrideAttrs (old: {
          patches = (old.patches or [ ]) ++ [ ./poppler-page-mutex.patch ];
        });
      }
    else
      pkgs.pdfarranger;
in
{
  # PDF and document tooling.
  options.custom.documents.enable = lib.mkEnableOption "PDF / document tools (pdfarranger)";

  config = lib.mkIf cfg.enable {
    home.packages = [ pdfarranger ];
  };
}
