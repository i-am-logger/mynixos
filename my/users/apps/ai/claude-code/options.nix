# Claude Code option.
#
# Declared beside ./default.nix, which is the only thing that reads it. Common,
# because the CLI runs on both platforms.

{ lib, ... }:

let
  appLib = import ../../../../../lib/app-options.nix { inherit lib; };
in
{
  options.my.users = lib.mkOption {
    type = lib.types.attrsOf (lib.types.submodule (_: {
      options.apps.ai.tools.claude-code = appLib.mkAppOption {
        name = "Claude Code";
        default = false;
        description = "Claude Code AI coding assistant";
        persistedDirectories = [ ".claude" ];
        persistedFiles = [ ".claude.json" ];
        extraOptions = {
          cloneConfigRepo = lib.mkOption {
            type = lib.types.nullOr lib.types.nonEmptyStr;
            default = null;
            description = "Git URL to clone into ~/.claude on first boot (syncs settings, memory, todos across machines)";
          };

          mergedSettings = lib.mkOption {
            type = lib.types.attrsOf lib.types.anything;
            default = {
              # Session transcripts are kept, not deleted after 30 days:
              # about a thousand years.
              cleanupPeriodDays = 365000;
              # No co-author trailer or generated-by line in commits and PRs.
              includeCoAuthoredBy = false;
              attribution = { commit = ""; pr = ""; };
              # Compact the conversation only as it nears an 800k-token window.
              autoCompactWindow = 800000;
            };
            description = ''
              Keys deep-merged into ~/.claude/settings.json at activation.
              Every other key there stays Claude Code's own, and the file
              stays writable (it is never a store link), so Claude Code can
              still save its settings. An empty set leaves the file alone.
            '';
          };

          usageRecord.enable = lib.mkEnableOption ''
            a status line that records usage: a store script, added to
            mergedSettings as statusLine, that writes the rate_limits Claude
            Code hands it to usage-latest.json in the running account's
            folder (CLAUDE_CONFIG_DIR, or ~/.claude when unset), atomically,
            then prints the line. settings.json is shared by every account
            folder, so every account records into its own folder
          '';

          accountProjects = lib.mkOption {
            type = lib.types.enum [ "link" "bind-mount" ];
            default = "link";
            description = ''
              How each account's projects folder (memory and transcripts) is
              shared with ~/.claude/projects. "link": a symlink, made by the
              claudeAccounts step. "bind-mount" (Linux): a bind mount, so a
              write through ~/.claude/accounts/<name>/projects keeps its real path
              inside the account's folder (Claude Code resolves a symlink and
              then asks permission for a path outside it; decision 0209).
              Retire an account by removing it and switching, which unmounts
              its bind first: `rm -rf` of a mounted folder deletes the shared
              projects.
            '';
          };

          retiredAccounts = lib.mkOption {
            type = lib.types.listOf (lib.types.strMatching "[a-z0-9][a-z0-9-]*");
            default = [ ];
            description = ''
              Accounts given up: at boot each old ~/.claude-<name> folder is
              moved to ~/.claude/archive/accounts/<date>/<name>, never
              deleted, and never mounted again. A name can't also be in
              `accounts`.
            '';
          };

          accounts = lib.mkOption {
            type = lib.types.listOf (lib.types.strMatching "[a-z0-9][a-z0-9-]*");
            default = [ ];
            description = ''
              Extra Claude Code accounts. Each name gets its own folder,
              ~/.claude/accounts/<name> (decision 0251), to run with
              CLAUDE_CONFIG_DIR pointing at it; the default account keeps
              ~/.claude and runs with CLAUDE_CONFIG_DIR unset. The folders sit
              inside the persisted ~/.claude, and each holds that account's
              login (.claude.json,
              .credentials.json); projects, sessions, CLAUDE.md and
              settings.json in it are links to ~/.claude's. Names are one
              path segment and unique. An empty list changes nothing.
            '';
          };

          accountsFile = lib.mkOption {
            type = lib.types.nullOr (lib.types.strMatching "/.+");
            default = null;
            example = "/home/alice/Code/secrets/claude-accounts";
            description = ''
              The private list of Claude accounts, read at run time (decision
              0250). A string, never a Nix path value, so the file never enters
              the store. One line per account: `account@domain`, then `active`
              or `retired` (blank lines and `#` comments allowed). The account
              has no dot, the domain has one; lower-case letters, digits, `.`,
              `-` and `_` only. An active account's folder is
              ~/.claude/accounts/<domain>/<account>/, and its `projects` is a
              bind of ~/.claude/projects (with that mount's own flags) made by a root helper
              from descriptors and only ever added, so editing the file adds
              binds live and leaves the others alone. A retired one is moved, as
              the user, to ~/.claude/archive/accounts/<date>/<domain>/<account>:
              log out of it first, or its token stays valid in the archive. The
              file must be beneath the user's home, a regular file of mode 0600,
              at most 64 lines. Set, it replaces `accounts`, `retiredAccounts`
              and `accountProjects`.
            '';
          };

          accountLabelsFile = lib.mkOption {
            type = lib.types.nullOr (lib.types.strMatching "/.+");
            default = null;
            description = ''
              The private label map (decisions 0250), a string like `accountsFile`, never a Nix path.
              Its `home <account@domain>` line names the plain ~/.claude account; the check compares
              ~/.claude.json's login with it, as it compares each account folder's login with that
              folder's own id, and ALERTs a login of another account in either place.
            '';
          };

          accountsMapFile = lib.mkOption {
            type = lib.types.nullOr (lib.types.strMatching "/.+");
            default = null;
            description = ''
              A one-time map for `accountsFile`, a string like it: one line per
              old folder, `<bare-name> account@domain`. The move step renames
              ~/.claude/accounts/<bare-name> to its domain folder (no-replace,
              same file system), then rewrites paths to the old folder inside
              plugins/known_marketplaces.json (whole paths only; the original is
              archived first). A line whose old folder is gone changes nothing.
            '';
          };
        };
      };

    }));
  };
}
