{
  pkgs,
  prev,
  ...
}: {
  eclipse-dfa = pkgs.callPackage ./eclipse-dfa {};
  asbplayer = pkgs.callPackage ./asbplayer {};
  wonderdraft = pkgs.callPackage ./wonderdraft {};
  claude-desktop = pkgs.callPackage ./claude-desktop {};
  lnxlink = pkgs.callPackage ./lnxlink {};
  kobodl = pkgs.callPackage ./kobodl {};
  hyprland-preview-share-picker = pkgs.callPackage ./hyprland-preview-share-picker {};
  ffxiv-teamcraft = pkgs.callPackage ./ffxivteamcraft {};
  xivlauncher-rb = pkgs.callPackage ./xivlauncher-rb {};
  yomitan-api = pkgs.callPackage ./yomitan-api {};
  yomitan-mecab = pkgs.callPackage ./yomitan-mecab {};
  mecab-ipadic-neologd = pkgs.callPackage ./mecab-ipadic-neologd {mecab = prev.mecab;};
}
