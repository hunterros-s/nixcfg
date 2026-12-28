# Lets the machines in users/hunter.nix SSH into this one. For machines without
# NixOS, which does this itself (hosts/common.nix).
#
# sshd refuses a key file that links into /nix/store, so this writes a real one.
# Only the marked block is ours; keys added by hand stay.
{ lib, pkgs, ... }:
let
  user = import ../users/hunter.nix;
  begin = "# BEGIN nixcfg";
  end = "# END nixcfg";
  block = pkgs.writeText "authorized-keys-block" (
    lib.concatLines ([ begin ] ++ user.sshKeys ++ [ end ])
  );
  update = pkgs.writeShellScript "update-authorized-keys" ''
    set -euo pipefail
    export PATH=${lib.makeBinPath [ pkgs.coreutils pkgs.gawk ]}
    umask 077
    mkdir -p "$HOME/.ssh"
    keys="$HOME/.ssh/authorized_keys"
    new=$(mktemp "$HOME/.ssh/authorized_keys.XXXXXX")
    trap 'rm -f "$new"' EXIT
    if [ -e "$keys" ]; then
      awk '$0 == "${begin}" { skip = 1 } !skip { print } $0 == "${end}" { skip = 0 }' "$keys" > "$new"
    fi
    cat ${block} >> "$new"
    mv "$new" "$keys"
  '';
in
{
  home.activation.authorizedKeys = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run ${update}
  '';
}
