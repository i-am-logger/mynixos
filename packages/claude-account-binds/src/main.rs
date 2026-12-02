//! claude-account-binds: root's only job in the Claude accounts layout (decisions 0250; AC8;
//! security AC7 C2, C3). It binds the user's `~/.claude/projects` onto each active account's
//! `~/.claude/accounts/<domain>/<account>/projects`.
//!
//! ```text
//! claude-account-binds <home> <accounts-file> <uid>
//! ```
//!
//! - Every name comes from the accounts file as an [`AccountId`], parsed once; no other string
//!   reaches a path.
//! - Everything beneath the home is opened by descriptor with no symbolic link allowed at any
//!   level (`openat2` with `RESOLVE_BENEATH | RESOLVE_NO_SYMLINKS | RESOLVE_NO_MAGICLINKS`), and
//!   the bind is made from those descriptors (`open_tree`, then `move_mount`), never by path.
//! - The clone inherits the source mount's flags, so a bind never grants more than
//!   `~/.claude/projects` already does. The flags are compared on the detached clone, before it is
//!   moved; nothing is undone after a move, and nothing is ever unmounted.
//! - A target that is already a mount root is left alone, so binds are only ever added.
//!
//! Exit 0 when every active account is bound, 1 when any line or bind was refused, 2 on usage.
#![forbid(unsafe_code)]

use std::io::Read as _;
use std::os::fd::AsFd as _;
use std::process::ExitCode;

use rustix::fs::{
    self, AtFlags, FileType, Mode, OFlags, StatVfsMountFlags, StatxAttributes, StatxFlags,
};
use rustix::mount::{self, MoveMountFlags, OpenTreeFlags};

/// The accounts file's size cap, in bytes.
const MAX_BYTES: u64 = 4096;
/// The accounts file's line cap.
const MAX_LINES: usize = 64;
/// A login record's size cap, in bytes.
const MAX_LOGIN_BYTES: u64 = 8 << 20;

/// What a login record (`.claude.json`) holds (owner, decisions 0250; security #8, #9).
#[derive(Debug, PartialEq, Eq)]
enum Login {
    /// No record, or no login in it yet: an empty folder that asks to log in. Silent.
    None,
    /// A record that exists but can't be read as a login: one plain line, no ALERT.
    Unreadable,
    /// The login's account and domain, lower case.
    Is(String, String),
}

/// The login in a record's text: the first `"emailAddress"` value, split at its LAST `@`; the domain
/// must be at least two labels, each at most 63 bytes, at most 253 in all; the account part any
/// non-empty text of at most 64 bytes. No key is no login yet; anything else malformed is unreadable.
fn login_in(text: &str) -> Login {
    let key = "\"emailAddress\"";
    let Some(at) = text.find(key) else {
        return Login::None;
    };
    let value = text[at + key.len()..]
        .trim_start()
        .strip_prefix(':')
        .map(str::trim_start)
        .and_then(|r| r.strip_prefix('"'))
        .and_then(|r| r.find('"').map(|end| &r[..end]));
    let Some((account, domain)) = value.and_then(|v| v.rsplit_once('@')) else {
        return Login::Unreadable;
    };
    let (account, domain) = (account.to_ascii_lowercase(), domain.to_ascii_lowercase());
    let labels_ok =
        domain.split('.').count() >= 2 && domain.split('.').all(|l| l.len() <= 63 && label(l));
    if account.is_empty() || account.len() > 64 || domain.len() > 253 || !labels_ok {
        return Login::Unreadable;
    }
    Login::Is(account, domain)
}

/// Reads a login record from its opened descriptor: a regular file of his under the cap. A missing
/// file (ENOENT) is no login yet; any other failure to open or read it is unreadable.
fn login_of(record: rustix::io::Result<std::os::fd::OwnedFd>, uid: u32) -> Login {
    let fd = match record {
        Ok(fd) => fd,
        Err(e) if e == rustix::io::Errno::NOENT => return Login::None,
        Err(_) => return Login::Unreadable,
    };
    let ok = fs::fstat(&fd).is_ok_and(|st| {
        FileType::from_raw_mode(st.st_mode).is_file()
            && st.st_uid == uid
            && u64::try_from(st.st_size).is_ok_and(|n| n <= MAX_LOGIN_BYTES)
    });
    let mut text = String::new();
    if !ok
        || std::fs::File::from(fd)
            .take(MAX_LOGIN_BYTES)
            .read_to_string(&mut text)
            .is_err()
    {
        return Login::Unreadable;
    }
    login_in(&text)
}

/// An id in label form, for lines that may be shown: `account@<first label of the domain>`.
fn label_form(account: &str, domain: &str) -> String {
    format!("{account}@{}", domain.split('.').next().unwrap_or_default())
}

/// A Claude account, written `account@domain`, kept on disk at `<domain>/<account>`.
///
/// The account is one label and the domain at least two, joined by dots. Each label starts with a
/// lower-case letter or digit, then holds only those, `-` and `_`. So neither part can hold `/`,
/// `..` or a leading dot, and a domain folder can never be mistaken for a bare account folder.
#[derive(Debug, Clone, PartialEq, Eq)]
struct AccountId {
    /// The domain, at least two labels.
    domain: String,
    /// The account, one label.
    account: String,
}

/// Why a token isn't an [`AccountId`].
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
enum ParseError {
    /// No `@`, or more than one.
    NotAccountAtDomain,
    /// The part before the `@` isn't one label.
    Account,
    /// The part after the `@` isn't two or more labels.
    Domain,
}

/// One label: a lower-case letter or digit, then lower-case letters, digits, `-` or `_`.
fn label(s: &str) -> bool {
    let mut chars = s.chars();
    chars
        .next()
        .is_some_and(|c| c.is_ascii_lowercase() || c.is_ascii_digit())
        && chars.all(|c| c.is_ascii_lowercase() || c.is_ascii_digit() || c == '-' || c == '_')
}

impl AccountId {
    /// Parses `account@domain`, the only way to make an [`AccountId`].
    fn parse(token: &str) -> Result<Self, ParseError> {
        let (account, domain) = token
            .split_once('@')
            .ok_or(ParseError::NotAccountAtDomain)?;
        if domain.contains('@') {
            return Err(ParseError::NotAccountAtDomain);
        }
        if !label(account) {
            return Err(ParseError::Account);
        }
        if domain.split('.').count() < 2 || !domain.split('.').all(label) {
            return Err(ParseError::Domain);
        }
        Ok(Self {
            domain: domain.to_owned(),
            account: account.to_owned(),
        })
    }
}

impl std::fmt::Display for AccountId {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        write!(f, "{}@{}", self.account, self.domain)
    }
}

/// The home and the folders beneath it, each opened by descriptor with no symbolic link allowed.
mod layout {
    use std::os::fd::{AsFd, BorrowedFd, OwnedFd};

    use rustix::fs::{self, FileType, Mode, OFlags, ResolveFlags};

    use super::AccountId;

    /// The user's home, opened without following a link, and the user who must own what's in it.
    #[derive(Debug)]
    pub(super) struct Home {
        /// The home, an `O_PATH` descriptor.
        fd: OwnedFd,
        /// The user's id.
        uid: u32,
    }

    /// A directory beneath the home, opened with no link at any level and owned by the user.
    /// Only [`Home::projects`] and [`Home::account_projects`] make one.
    #[derive(Debug)]
    pub(super) struct CheckedDir(OwnedFd);

    impl AsFd for CheckedDir {
        fn as_fd(&self) -> BorrowedFd<'_> {
            self.0.as_fd()
        }
    }

    /// Whether a descriptor is a directory owned by `uid`.
    fn owned_dir(fd: &OwnedFd, uid: u32) -> bool {
        fs::fstat(fd)
            .is_ok_and(|st| FileType::from_raw_mode(st.st_mode).is_dir() && st.st_uid == uid)
    }

    impl Home {
        /// Opens the home at an absolute path, refusing a link or a home the user doesn't own.
        pub(super) fn open(path: &str, uid: u32) -> Option<Self> {
            let flags = OFlags::PATH | OFlags::DIRECTORY | OFlags::NOFOLLOW | OFlags::CLOEXEC;
            let fd = fs::open(path, flags, Mode::empty()).ok()?;
            owned_dir(&fd, uid).then_some(Self { fd, uid })
        }

        /// The user's id.
        pub(super) const fn uid(&self) -> u32 {
            self.uid
        }

        /// Opens `rel` beneath the home with no symbolic or magic link at any level.
        pub(super) fn open_beneath(&self, rel: &str, flags: OFlags) -> rustix::io::Result<OwnedFd> {
            let resolve =
                ResolveFlags::BENEATH | ResolveFlags::NO_SYMLINKS | ResolveFlags::NO_MAGICLINKS;
            fs::openat2(
                &self.fd,
                rel,
                flags | OFlags::CLOEXEC,
                Mode::empty(),
                resolve,
            )
        }

        /// A directory beneath the home that the user owns.
        fn dir(&self, rel: &str) -> Option<CheckedDir> {
            let fd = self
                .open_beneath(rel, OFlags::PATH | OFlags::DIRECTORY)
                .ok()?;
            owned_dir(&fd, self.uid).then_some(CheckedDir(fd))
        }

        /// `~/.claude/projects`, the source of every bind.
        pub(super) fn projects(&self) -> Option<CheckedDir> {
            self.dir(".claude/projects")
        }

        /// `~/.claude/accounts/<domain>/<account>/projects`, built from a parsed id only.
        pub(super) fn account_projects(&self, id: &AccountId) -> Option<CheckedDir> {
            self.dir(&format!(
                ".claude/accounts/{}/{}/projects",
                id.domain, id.account
            ))
        }

        /// Whether that folder simply doesn't exist yet (ENOENT): the user step hasn't made it.
        /// A link, a wrong owner or type is not "missing" (row `AC8n`).
        pub(super) fn account_projects_missing(&self, id: &AccountId) -> bool {
            let rel = format!(".claude/accounts/{}/{}/projects", id.domain, id.account);
            matches!(
                self.open_beneath(&rel, OFlags::PATH | OFlags::DIRECTORY),
                Err(e) if e == rustix::io::Errno::NOENT
            )
        }

        /// An account folder's login record, `.claude.json`, opened like the accounts file: beneath the
        /// home, no link, non-blocking (owner, decisions 0250: a login in the wrong place must show).
        pub(super) fn account_login(&self, id: &AccountId) -> rustix::io::Result<OwnedFd> {
            let rel = format!(".claude/accounts/{}/{}/.claude.json", id.domain, id.account);
            self.open_beneath(&rel, OFlags::RDONLY | OFlags::NONBLOCK | OFlags::NOCTTY)
        }

        /// The plain ~/.claude account's login record, `~/.claude.json`, opened the same way.
        pub(super) fn home_login(&self) -> rustix::io::Result<OwnedFd> {
            self.open_beneath(
                ".claude.json",
                OFlags::RDONLY | OFlags::NONBLOCK | OFlags::NOCTTY,
            )
        }
    }
}

/// The flags a bind must not lose against its source.
const GUARDED: StatVfsMountFlags = StatVfsMountFlags::NOSUID.union(StatVfsMountFlags::NODEV);

/// A descriptor's mount flags, among [`GUARDED`].
fn guarded_flags(fd: impl std::os::fd::AsFd) -> rustix::io::Result<StatVfsMountFlags> {
    Ok(fs::fstatvfs(fd)?.f_flag & GUARDED)
}

/// Whether the directory is a mount root: `None` if the kernel can't say.
fn mount_root(dir: &layout::CheckedDir) -> Option<bool> {
    let stx = fs::statx(dir, "", AtFlags::EMPTY_PATH, StatxFlags::BASIC_STATS).ok()?;
    stx.stx_attributes_mask
        .contains(StatxAttributes::MOUNT_ROOT)
        .then(|| stx.stx_attributes.contains(StatxAttributes::MOUNT_ROOT))
}

/// Binds the source onto one account's projects. Returns false when it was refused.
fn bind(
    home: &layout::Home,
    src: &layout::CheckedDir,
    want: StatVfsMountFlags,
    id: &AccountId,
) -> bool {
    let Some(tgt) = home.account_projects(id) else {
        println!(
            "ALERT claude-account-binds: {id}: its projects folder is missing, a link or not his"
        );
        return false;
    };
    match mount_root(&tgt) {
        Some(true) => return true,
        None => {
            println!("ALERT claude-account-binds: {id}: can't tell if it is mounted");
            return false;
        }
        Some(false) => {}
    }
    let flags = OpenTreeFlags::OPEN_TREE_CLONE
        | OpenTreeFlags::OPEN_TREE_CLOEXEC
        | OpenTreeFlags::AT_EMPTY_PATH;
    let tree = match mount::open_tree(src, "", flags) {
        Ok(tree) => tree,
        Err(e) => {
            println!("ALERT claude-account-binds: {id}: the clone failed: {e}");
            return false;
        }
    };
    // The clone inherits the source's flags. When rustix has mount_setattr, setting nosuid,nodev
    // on the clone here replaces this inherit rule.
    match guarded_flags(&tree) {
        Ok(got) if got.contains(want) => {}
        _ => {
            // Dropping the detached clone's descriptor discards it; nothing was mounted.
            println!(
                "ALERT claude-account-binds: {id}: the clone is more permissive than its source; refused"
            );
            return false;
        }
    }
    let to = MoveMountFlags::MOVE_MOUNT_F_EMPTY_PATH | MoveMountFlags::MOVE_MOUNT_T_EMPTY_PATH;
    match mount::move_mount(tree.as_fd(), "", tgt.as_fd(), "", to) {
        Ok(()) => {
            println!("claude-account-binds: {id} bound");
            true
        }
        Err(e) => {
            println!("ALERT claude-account-binds: {id}: the bind failed: {e}");
            false
        }
    }
}

/// Reads the accounts file: beneath the home, no link, a regular 0600 file of his, capped.
fn read_accounts(home: &layout::Home, rel: &str) -> Option<String> {
    // NONBLOCK: a FIFO there opens at once and fails the regular-file check below, instead of
    // holding root's unit (security AC8 #2). NOCTTY: a terminal device never becomes ours.
    let fd = home
        .open_beneath(rel, OFlags::RDONLY | OFlags::NONBLOCK | OFlags::NOCTTY)
        .ok()?;
    let st = fs::fstat(&fd).ok()?;
    let ok = FileType::from_raw_mode(st.st_mode).is_file()
        && st.st_uid == home.uid()
        && (Mode::from_raw_mode(st.st_mode) & (Mode::RWXG | Mode::RWXO)).is_empty()
        && u64::try_from(st.st_size).is_ok_and(|n| n <= MAX_BYTES);
    if !ok {
        return None;
    }
    let mut text = String::new();
    std::fs::File::from(fd)
        .take(MAX_BYTES)
        .read_to_string(&mut text)
        .ok()?;
    Some(text)
}

/// One line of the accounts file.
#[derive(Debug, PartialEq, Eq)]
enum Line {
    /// A blank line or a comment.
    Skip,
    /// An account to bind.
    Active(AccountId),
    /// An account the user step archives; root does nothing with it.
    Retired,
}

/// Parses one line: `account@domain active|retired`, optionally followed by `shared` (row `AC8l`),
/// which the user step reads and root ignores.
fn parse_line(line: &str) -> Result<Line, String> {
    let line = line.trim();
    if line.is_empty() || line.starts_with('#') {
        return Ok(Line::Skip);
    }
    let words: Vec<&str> = line.split_whitespace().collect();
    let ([token, state] | [token, state, "shared"]) = words.as_slice() else {
        return Err("is not \"account@domain state [shared]\"".to_owned());
    };
    let id =
        AccountId::parse(token).map_err(|e| format!("is not a valid account@domain ({e:?})"))?;
    match *state {
        "active" => Ok(Line::Active(id)),
        "retired" => Ok(Line::Retired),
        _ => Err("has a state that is not active or retired".to_owned()),
    }
}

/// Where a binds run records, per user, the hash of the bytes it parsed, for the check (row `AC8m`).
const STATE_DIR: &str = "/run/claude-account-binds";

/// The check re-runs the chain at most this many times in a row for the same content (row `AC8n`).
const MAX_RERUNS: u32 = 3;

/// FNV-1a, 64 bits: tells two reads of the file apart. Not a security property.
fn fnv1a(bytes: &[u8]) -> u64 {
    bytes.iter().fold(0xcbf2_9ce4_8422_2325, |h, b| {
        (h ^ u64::from(*b)).wrapping_mul(0x0100_0000_01b3)
    })
}

/// The check's decision after a run (row `AC8n`): run the chain again when the file changed since
/// the run parsed it, or an active account's folder wasn't made yet; at most [`MAX_RERUNS`] times
/// in a row for the same content. True means run again.
fn rerun(reruns_path: &str, last_hash: &str, hash: &str, last_missing: u32) -> bool {
    let reruns = std::fs::read_to_string(reruns_path)
        .ok()
        .and_then(|r| r.trim().parse::<u32>().ok())
        .unwrap_or(0);
    // No record yet (binds hasn't run since boot) is not a change: only a run can make one, and a
    // re-run requested without one could loop (security AC8 #5).
    let why = if !last_hash.is_empty() && last_hash != hash {
        Some("the accounts file changed during the run")
    } else if last_missing > 0 {
        Some("an active account's folder isn't made yet")
    } else {
        None
    };
    if let Some(why) = why {
        if reruns < MAX_RERUNS {
            // A re-run that can't be counted can't be bounded: report it and don't run again.
            if let Err(e) = std::fs::write(reruns_path, (reruns + 1).to_string()) {
                println!(
                    "ALERT claude-account-binds: {why}, but the re-run can't be counted ({e}); not running again"
                );
                return false;
            }
            println!(
                "claude-account-binds: {why}; running it again ({} of {MAX_RERUNS})",
                reruns + 1
            );
            return true;
        }
        println!("claude-account-binds: {why}, after {MAX_RERUNS} re-runs; not running again");
    } else {
        let _ = std::fs::write(reruns_path, "0");
    }
    false
}

/// A login of another account in a folder never passes quietly (owner, 0250; the architect: the
/// whole id). Only the folder's own id, in label form, is printed.
fn check_login(home: &layout::Home, id: &AccountId) {
    let shown = label_form(&id.account, &id.domain);
    match login_of(home.account_login(id), home.uid()) {
        Login::Is(a, d) if a != id.account || d != id.domain => println!(
            "ALERT claude-account-binds: {shown}: its folder holds another account's login"
        ),
        Login::Unreadable => {
            println!("claude-account-binds: {shown}: its login record can't be read");
        }
        _ => {}
    }
}

/// Checks the plain ~/.claude account's login against the label map's single `home` line (the
/// architect, 0250): the map is read like the accounts file, and only label forms are printed.
fn check_home(home: &layout::Home, home_path: &str, labels_path: &str) {
    let ids: Vec<AccountId> = labels_path
        .strip_prefix(&format!("{home_path}/"))
        .and_then(|rel| read_accounts(home, rel))
        .unwrap_or_default()
        .lines()
        .filter_map(|l| l.strip_prefix("home "))
        .filter_map(|id| AccountId::parse(id.trim()).ok())
        .collect();
    let [id] = ids.as_slice() else {
        println!(
            "claude-account-binds: the label map has no single home line; ~/.claude isn't checked"
        );
        return;
    };
    match login_of(home.home_login(), home.uid()) {
        Login::Is(a, d) if a != id.account || d != id.domain => println!(
            "ALERT claude-account-binds: ~/.claude holds another account's login (expected {})",
            label_form(&id.account, &id.domain)
        ),
        Login::Unreadable => {
            println!("claude-account-binds: ~/.claude's login record can't be read");
        }
        _ => {}
    }
}

/// Binds every active account (exit 0 unless the home or the file can't be read; refusals are
/// ALERT lines), or with `--check`, after a run: exit 3 when the file changed since the run
/// parsed it (run again), otherwise one ALERT per active account that isn't bound.
fn main() -> ExitCode {
    let args: Vec<String> = std::env::args().collect();
    let check = args.get(1).is_some_and(|a| a == "--check");
    let rest = args.get(if check { 2 } else { 1 }..).unwrap_or_default();
    let (home_path, file_path, uid, labels_path) = match rest {
        [h, f, u] => (h, f, u, None),
        [h, f, u, l] if check => (h, f, u, Some(l)),
        _ => {
            eprintln!(
                "usage: claude-account-binds [--check] <home> <accounts-file> <uid> [<labels-file>]"
            );
            return ExitCode::from(2);
        }
    };
    let (Some(rel), Ok(uid)) = (
        file_path.strip_prefix(&format!("{home_path}/")),
        uid.parse::<u32>(),
    ) else {
        println!(
            "ALERT claude-account-binds: the accounts file is not beneath the home, or the uid is not a number"
        );
        return ExitCode::FAILURE;
    };
    let Some(home) = layout::Home::open(home_path, uid) else {
        println!("ALERT claude-account-binds: the home is missing, a link or not his");
        return ExitCode::FAILURE;
    };
    let Some(text) = read_accounts(&home, rel) else {
        println!(
            "ALERT claude-account-binds: the accounts file is missing, a link, not a 0600 regular file of his, or over {MAX_BYTES} bytes"
        );
        return ExitCode::FAILURE;
    };
    let hash = format!("{:016x}", fnv1a(text.as_bytes()));
    // The run's record: "<hash> <accounts whose folder isn't made yet>"; and the check's count of
    // re-runs in a row for the same content, at most MAX_RERUNS (row `AC8n`).
    let state = format!("{STATE_DIR}/{uid}");
    let reruns_path = format!("{STATE_DIR}/{uid}.reruns");
    let record = std::fs::read_to_string(&state).unwrap_or_default();
    let mut record = record.split_whitespace();
    let last_hash = record.next().unwrap_or_default().to_owned();
    let last_missing = record
        .next()
        .and_then(|m| m.parse::<u32>().ok())
        .unwrap_or(0);
    if check && rerun(&reruns_path, &last_hash, &hash, last_missing) {
        return ExitCode::from(3);
    }
    let mut source = None;
    let mut missing = 0_u32;
    let mut unbound = Vec::new();
    for (n, line) in text.lines().enumerate() {
        if n >= MAX_LINES {
            println!(
                "ALERT claude-account-binds: the accounts file has over {MAX_LINES} lines; the rest is ignored"
            );
            break;
        }
        match parse_line(line) {
            Ok(Line::Skip | Line::Retired) => {}
            Err(why) => println!("ALERT claude-account-binds: line {} {why}", n + 1),
            Ok(Line::Active(id)) if check => {
                if home.account_projects(&id).as_ref().and_then(mount_root) != Some(true) {
                    unbound.push(id.to_string());
                }
                check_login(&home, &id);
            }
            Ok(Line::Active(id)) if home.account_projects_missing(&id) => {
                println!("claude-account-binds: {id}: its folder isn't made yet");
                missing += 1;
            }
            Ok(Line::Active(id)) => {
                if source.is_none() {
                    source = source_of(&home);
                }
                if let Some((src, want)) = source.as_ref() {
                    bind(&home, src, *want, &id);
                }
            }
        }
    }
    if check {
        if let Some(labels) = labels_path {
            check_home(&home, home_path, labels);
        }
        if !unbound.is_empty() {
            println!(
                "ALERT claude-account-binds: active but not bound: {}",
                unbound.join(" ")
            );
        }
    } else {
        if let Err(e) = std::fs::write(&state, format!("{hash} {missing}")) {
            println!("ALERT claude-account-binds: can't record the run for its check: {e}");
        }
        // New content, or a complete run: the re-runs start fresh.
        if last_hash != hash || missing == 0 {
            let _ = std::fs::write(&reruns_path, "0");
        }
    }
    ExitCode::SUCCESS
}

/// Opens the bind source and reads the flags every clone must keep. ALERTs, and still binds, when
/// the source itself lacks nosuid or nodev: that is the home mount's property, not this helper's.
fn source_of(home: &layout::Home) -> Option<(layout::CheckedDir, StatVfsMountFlags)> {
    let Some(src) = home.projects() else {
        println!("ALERT claude-account-binds: ~/.claude/projects is missing, a link or not his");
        return None;
    };
    let Ok(want) = guarded_flags(&src) else {
        println!("ALERT claude-account-binds: can't read ~/.claude/projects's mount flags");
        return None;
    };
    if want != GUARDED {
        println!(
            "ALERT claude-account-binds: ~/.claude/projects's mount lacks nosuid or nodev; its binds inherit that"
        );
    }
    Some((src, want))
}

#[cfg(test)]
mod tests {
    use super::{AccountId, Line, ParseError, parse_line};

    #[test]
    fn parses_account_at_domain() {
        let id = AccountId::parse("one@example.com").unwrap();
        assert_eq!(
            (id.account.as_str(), id.domain.as_str()),
            ("one", "example.com")
        );
        assert_eq!(id.to_string(), "one@example.com");
        assert!(AccountId::parse("a_b-1@sub.example-1.com").is_ok());
    }

    #[test]
    fn refuses_what_could_name_a_path() {
        for bad in [
            "cdev3",
            "one@example",
            "one@@example.com",
            "a@b@example.com",
            "../x@example.com",
            "one@../example.com",
            "one@example..com",
            "one@.example.com",
            "one@example.com.",
            "On@example.com",
            "one@exa/mple.com",
            "o.ne@example.com",
            "-one@example.com",
            "one@-x.example.com",
            "",
            "@example.com",
            "one@",
        ] {
            assert!(AccountId::parse(bad).is_err(), "accepted {bad:?}");
        }
        assert_eq!(
            AccountId::parse("cdev3"),
            Err(ParseError::NotAccountAtDomain)
        );
    }

    #[test]
    fn reads_a_login_by_its_last_at() {
        use super::{Login, login_in};
        let rec = |v: &str| format!("{{\"oauthAccount\":{{\"emailAddress\" : \"{v}\"}}}}");
        let is = |a: &str, d: &str| Login::Is(a.to_owned(), d.to_owned());
        assert_eq!(login_in(&rec("One@Example.COM")), is("one", "example.com"));
        assert_eq!(
            login_in(&rec("first.last+x@other.example.org")),
            is("first.last+x", "other.example.org")
        );
        assert_eq!(login_in("{\"oauthAccount\":{}}"), Login::None);
        for bad in [
            "noat",
            "a@nodot",
            "@example.com",
            "a@-x.example.com",
            "a@ex ample.com",
        ] {
            assert_eq!(login_in(&rec(bad)), Login::Unreadable, "{bad}");
        }
        assert_eq!(
            login_in(&rec(&format!("a@{}.com", "x".repeat(64)))),
            Login::Unreadable
        );
        assert_eq!(
            login_in(&rec(&format!("a@{}.com", "x.".repeat(130)))),
            Login::Unreadable
        );
        assert_eq!(login_in("{\"emailAddress\": 3}"), Login::Unreadable);
    }

    #[test]
    fn parses_lines() {
        assert_eq!(parse_line("  # a comment"), Ok(Line::Skip));
        assert_eq!(parse_line(""), Ok(Line::Skip));
        assert_eq!(parse_line("old@example.com retired"), Ok(Line::Retired));
        assert!(matches!(
            parse_line("one@example.com active"),
            Ok(Line::Active(_))
        ));
        assert!(parse_line("one@example.com").is_err());
        assert!(parse_line("one@example.com active extra").is_err());
        assert!(parse_line("one@example.com paused").is_err());
        // AC8l: an optional third word, `shared`, for the user step; root binds it like any active one.
        assert!(matches!(
            parse_line("one@example.com active shared"),
            Ok(Line::Active(_))
        ));
        assert!(parse_line("one@example.com active other").is_err());
        assert!(parse_line("one@example.com active shared extra").is_err());
        assert!(parse_line("cdev3 active").is_err());
    }
}
