# claude-account-binds: root's only job in the Claude accounts layout (decisions 0250; AC8,
# security AC7 C2/C3): bind ~/.claude/projects onto each active account's projects folder, from
# descriptors opened with no symbolic links beneath the home. Safe Rust (#![forbid(unsafe_code)],
# decision 0109) on rustix; see src/main.rs.
{ lib, rustPlatform }:
rustPlatform.buildRustPackage {
  pname = "claude-account-binds";
  version = "0.1.0";
  src = lib.fileset.toSource {
    root = ./.;
    fileset = lib.fileset.unions [ ./Cargo.toml ./Cargo.lock ./src ];
  };
  cargoLock.lockFile = ./Cargo.lock;
  meta = {
    description = "Bind ~/.claude/projects onto each Claude account's projects, from descriptors";
    mainProgram = "claude-account-binds";
    platforms = lib.platforms.linux;
  };
}
