# label: C#
{ pkgs, ... }:
{
  languages.dotnet.enable = true;

  # Conventional name the <leader>tr nvim keymap runs project-agnostically
  # (via `devenv shell run`) -- rename/add scripts as the project grows
  # past a single runnable project, but keep `run` pointing at "the thing
  # to run" so that keymap keeps working.
  scripts.run.exec = "dotnet run";
}
