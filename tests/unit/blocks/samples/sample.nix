{ pkgs }:
let
  settings = rec {
    options = {
      ports = [
        80
        443
      ];
      label =
        "hello
         world
        ";
    };
    enabled = true;
    message = ''
      hello
      world
    '';
  };
in
with pkgs;
assert settings ? options;
if settings.enabled then
  settings.options
else
  { }
