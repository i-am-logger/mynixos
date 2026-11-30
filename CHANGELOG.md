# Changelog

All notable changes to mynixos will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.45.2](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.45.1...mynixos-v0.45.2) (2026-11-30)


### Bug Fixes

* **security:** a full audit backlog never stalls a writer (AUD1) ([517c3a9](https://github.com/i-am-logger/mynixos/commit/517c3a961a078e6e921a68ce1cc643076bc7f337))
* **security:** audit unlocked by default, a 262144 backlog, and changed rules load on a switch (AUD1b) ([7b44a3e](https://github.com/i-am-logger/mynixos/commit/7b44a3ef5260b33017ee4392c59ec27368f2e9f4))

## [0.45.1](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.45.0...mynixos-v0.45.1) (2026-11-30)


### Bug Fixes

* **headscale:** listen on every address, open on tailscale0 only; create-users never ends failed (RD8j) ([53c9c5e](https://github.com/i-am-logger/mynixos/commit/53c9c5ebc7f2dddb832f87866b5dc930c54b943a))

## [0.45.0](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.44.1...mynixos-v0.45.0) (2026-11-30)


### Features

* **git:** ignore Claude Code's .claude/worktrees/ in every repo ([e0b00ca](https://github.com/i-am-logger/mynixos/commit/e0b00ca1f1723da915d6f728da7dd7910243bd2f))
* **apps:** a shell in a herdr pane says which session it is ([ef7c98a](https://github.com/i-am-logger/mynixos/commit/ef7c98a2bbe7085ce380090ed99ebc29e13c9601))
* **hardware:** a sensors manifest for the desktop (my.hardware.sensors) ([ea9b480](https://github.com/i-am-logger/mynixos/commit/ea9b48061d1d84979c4d486cb222f541f464f132))
* **infra:** signing services that hold a key their clients can't read ([d1af93d](https://github.com/i-am-logger/mynixos/commit/d1af93deeac78354d219d17980ad6f674986668e))
* **infra:** a signing service generates its own key ([6ec9432](https://github.com/i-am-logger/mynixos/commit/6ec94322ab8875d8cc25fc0d8ddbec6711de961e))
* **infra:** a signing service's handler can run the programs it names ([5a97111](https://github.com/i-am-logger/mynixos/commit/5a971118ce2ee5684d361d8017c966ec1612d5e7))
* **infra:** one signing key serves several repositories, a socket each ([94620d9](https://github.com/i-am-logger/mynixos/commit/94620d98b059dd3b399caba474b07457391e1449))
* **infra:** the machine declares its releasable signer ([88dc4e4](https://github.com/i-am-logger/mynixos/commit/88dc4e4e383c78ebf49e5d6d63e78a480cf6b354))
* **claude-code:** account projects folders as bind mounts (accountProjects) ([e0de862](https://github.com/i-am-logger/mynixos/commit/e0de8624de83a5d4f4444f96cade6db45c131208))
* **apps:** each herdr pane runs in a scope of its own under panes.slice ([9ec24f6](https://github.com/i-am-logger/mynixos/commit/9ec24f682f98af58dda6098efed8fc00f37de368))
* **claude-code:** a boot check that every account projects bind is there (BR1c) ([440fc7d](https://github.com/i-am-logger/mynixos/commit/440fc7db39357ff2505827865d956c29db40f0af))
* **dev:** cargo-gc, from a pinned commit (CG2) ([f8ada39](https://github.com/i-am-logger/mynixos/commit/f8ada39d41481ac524802c3cf61fce5a9a7e88a9))
* **boot:** my.boot.defaultSpecialisation, the systemd-boot default (BL2) ([ef3403c](https://github.com/i-am-logger/mynixos/commit/ef3403c50ca7094c42c1b5e82bde9820cd54d50a))
* **performance:** the desktop keeps the CPU under build load (LD2e) ([7cb5f01](https://github.com/i-am-logger/mynixos/commit/7cb5f01dd460bdf2655b26a602eeb65eed9f5a0e))
* **performance:** the desktop's memory, a slow disk's own dirty limit, the build dir (LD2d) ([b9bd14c](https://github.com/i-am-logger/mynixos/commit/b9bd14cb6e2a3a5ffeb5b025a624d6d526159f6e))
* **network,radicle:** every machine connected by its configuration alone (RD8) ([8f88951](https://github.com/i-am-logger/mynixos/commit/8f88951f688c3db2589dfd5828bdee339cbc2d6f))


### Bug Fixes

* **devenv:** a non-empty lock at its path no longer hangs evaluation ([9c31111](https://github.com/i-am-logger/mynixos/commit/9c31111000c4e99a30f9dddb7983cde3b684fc83))
* **core:** the system Nix no longer hangs on a non-empty lock at its path ([b3e9381](https://github.com/i-am-logger/mynixos/commit/b3e938192303add7be0a908e3a0afdb7560a372b))
* **nix:** stale locks are told by what their path names, on NFS too ([3a89e65](https://github.com/i-am-logger/mynixos/commit/3a89e6586c98ec7fb766adfeea2a276ff13d1af1))
* **yubico:** a switch that changes system packages no longer stops pcscd ([d29cea3](https://github.com/i-am-logger/mynixos/commit/d29cea32776ee26579940511606c751660adcd57))
* **radicle:** CI with no served reports declares no nginx account ([7b884c8](https://github.com/i-am-logger/mynixos/commit/7b884c8f15580e68a949bea4bb9616cf29014112))
* **rke2:** an airgapped node starts, and shuts down clean ([f1d0ba1](https://github.com/i-am-logger/mynixos/commit/f1d0ba1c16faa6cfec1e24d51c7d637b94464dc8))
* **security:** the locked audit rules load at boot (S3) ([1f4a914](https://github.com/i-am-logger/mynixos/commit/1f4a914d000c1831b9f98c7244e987f3ca24dab5))
* **claude-code:** a bind-mounted account folder is skipped silently ([dc90d50](https://github.com/i-am-logger/mynixos/commit/dc90d501fe676fb06560c8d7f76f5566fa4ef26f))
* **infra:** a signing instance taken out leaves no socket file behind ([bc577e4](https://github.com/i-am-logger/mynixos/commit/bc577e46bf23b1e418828b18ef0130009ea94fbb))
* **storage:** a machine keeps its id across reboots ([12ac5c7](https://github.com/i-am-logger/mynixos/commit/12ac5c7c28067d02852b11d2e4f1eee5e8c70340))
* **storage:** machine-id commit runs only while there is an id to commit ([2358fc1](https://github.com/i-am-logger/mynixos/commit/2358fc1cdb543465865c077aba3f9d40fe223259))
* **scripts:** the pre-push guard checks the pushed commit, not the working tree ([168091c](https://github.com/i-am-logger/mynixos/commit/168091c2d3b392d0cd920248411901febfbfd4c3))
* **performance:** user services don't inherit the user manager's OOM shield ([c883723](https://github.com/i-am-logger/mynixos/commit/c8837239a6493f8694984f604f361efae9d374f7))
* **scripts:** the pre-push guard runs each pushed commit's nix flake check ([c117642](https://github.com/i-am-logger/mynixos/commit/c117642745ce7ca09ae5a2203e88ddfb430a478f))
* **scripts:** the guard's flake check reads the pushed commit from git ([c58e87d](https://github.com/i-am-logger/mynixos/commit/c58e87d97215a84c65abb9f5e6a6561c1e42dca2))
* **security:** the passwordless rebuild is pinned to rebuild-system's lines (S2b) ([cf178c5](https://github.com/i-am-logger/mynixos/commit/cf178c55101ec62ade508854d02fe65d27777f3f))
* **scripts:** the pre-push guard checks every commit a push adds ([3a08796](https://github.com/i-am-logger/mynixos/commit/3a087962175071d7101558721ae57dadb9d0d6d7))
* **flake:** Home Manager pinned by commit, not by the fork's branch (MN1) ([89f9130](https://github.com/i-am-logger/mynixos/commit/89f9130463f00e749887bf4162cd67c3a7cdefaa))
* **flake:** every input pinned by commit, none following a branch (MN2) ([cf59f28](https://github.com/i-am-logger/mynixos/commit/cf59f289145f247b5598408935f147313e08f0f8))
* clear the four deprecation warnings on the current nixpkgs (IV95) ([7797b62](https://github.com/i-am-logger/mynixos/commit/7797b62616d7ca1cb326c2ee157539cfbeaee74f))
* **scripts:** the guard leaves host builds to check-hosts.sh (PP1d) ([4f7e89e](https://github.com/i-am-logger/mynixos/commit/4f7e89eee17b737682c1e82518242ff451f357b4))
* **claude-code:** accounts under ~/.claude/accounts, booting without a cycle (BR1c) ([1ca1eab](https://github.com/i-am-logger/mynixos/commit/1ca1eabf64aa650e3cc167c71ea7b21ed36373b5))
* **openssh:** persist only the host keys, so sshd starts on a fresh /persist (SSH1) ([a46f247](https://github.com/i-am-logger/mynixos/commit/a46f247d43b089fb63ded7e8b1cae8f2819d2f71))
* **boot:** a boot install clears the firmware's pinned default entry (BL1) ([9b45706](https://github.com/i-am-logger/mynixos/commit/9b45706fd9c108bb2e62a93969d3ad1839e4fc15))
* **gptfdisk:** sgdisk flushes only its own target, not every disk (LD2s) ([96c6328](https://github.com/i-am-logger/mynixos/commit/96c6328d0b2b4da8894dc8169881fb4f22ef9c8e))
* **incus:** clear an empty network pid file before incus starts (IN1b) ([aae74ff](https://github.com/i-am-logger/mynixos/commit/aae74ff08adc0388f2367bbadeeddf294b60f8dc))
* **incus:** the preseed makes the pool's source, after its mount (IN1e) ([bbdf9a6](https://github.com/i-am-logger/mynixos/commit/bbdf9a60806f33eac4866ab702417f672b3f421f))
* **network:** the side tailnet's join never ends failed, and it uploads no logs (RD8f) ([6b5225a](https://github.com/i-am-logger/mynixos/commit/6b5225ac34706999d3ca1c9ec687439dc693274c))
* **radicle:** seeded repositories are fetched on the node's events (RD8h, RD8i) ([fd8818f](https://github.com/i-am-logger/mynixos/commit/fd8818fb3db704d87939d44825e8f6db477c7530))

## [0.44.1](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.44.0...mynixos-v0.44.1) (2026-11-28)


### Bug Fixes

* **claude-code:** usage-latest.json carries saved_at and the rate_limits wrapper ([9f48494](https://github.com/i-am-logger/mynixos/commit/9f48494e2e8a44216404b78c123523fef9204d7d))

## [0.44.0](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.43.1...mynixos-v0.44.0) (2026-11-27)


### Features

* **claude-code:** usageRecord, a status line that records rate limits ([91b5a42](https://github.com/i-am-logger/mynixos/commit/91b5a428016c0e36ffa62414a15b4b61eee5f987))

## [0.43.1](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.43.0...mynixos-v0.43.1) (2026-11-27)


### Bug Fixes

* **claude-code:** account links wait for their persist mounts ([459f1f9](https://github.com/i-am-logger/mynixos/commit/459f1f96a30ffa0a54cebe58282ac9a9a4ba288b))

## [0.43.0](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.42.0...mynixos-v0.43.0) (2026-11-27)


### Features

* **claude-code:** persisted account folders and their links ([ff7524f](https://github.com/i-am-logger/mynixos/commit/ff7524f7ee84cc73b8e7436eb31f5e0dc2b6e0d8))

## [0.42.0](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.41.0...mynixos-v0.42.0) (2026-11-27)


### ⚠ BREAKING CHANGES

* remove clauth (app, package, daemon and herdr plugin)

### Features

* remove clauth (app, package, daemon and herdr plugin) ([e837260](https://github.com/i-am-logger/mynixos/commit/e83726088e6f76d989a91c18dd7075902dc05c27))

## [0.41.0](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.40.0...mynixos-v0.41.0) (2026-11-26)


### ⚠ BREAKING CHANGES

* password managers and sops are per-user apps; mc is base CLI again

### Features

* password managers and sops are per-user apps; mc is base CLI again ([c326e69](https://github.com/i-am-logger/mynixos/commit/c326e69650bb649b6c0cf6daf91ad5c9abe0755b))


### Miscellaneous

* **deps:** baud 7fd7830 ([b8806c4](https://github.com/i-am-logger/mynixos/commit/b8806c48d85aa820e0986b22de4be24e993f4fa0))

## [0.40.0](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.39.0...mynixos-v0.40.0) (2026-11-26)


### ⚠ BREAKING CHANGES

* features own their groups, devices and packages (audit batch 2)

### Code Refactoring

* features own their groups, devices and packages (audit batch 2) ([b2e765c](https://github.com/i-am-logger/mynixos/commit/b2e765c4bedc3cbac93653bdf5d85c64349ba902))
* **scripts:** the switch script carries no override block ([5dfbd10](https://github.com/i-am-logger/mynixos/commit/5dfbd106d0c8f790802c9ce042d72079b99def23))

## [0.39.0](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.38.0...mynixos-v0.39.0) (2026-11-26)


### ⚠ BREAKING CHANGES

* each feature owns its plumbing; no root-equivalent or build-tool defaults

### Bug Fixes

* each feature owns its plumbing; no root-equivalent or build-tool defaults ([fae49a0](https://github.com/i-am-logger/mynixos/commit/fae49a05831c6fb5f5ef46a1be02fd478260bf0a))
* **scripts:** a switch builds from flake.lock only; local trees on --local ([cd14d27](https://github.com/i-am-logger/mynixos/commit/cd14d27c93b2641d8a6ba70e34e0da9510a1b3d5))

## [0.38.0](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.37.0...mynixos-v0.38.0) (2026-11-26)


### ⚠ BREAKING CHANGES

* **streaming:** OBS's virtual camera follows graphical.streaming; my.video removed

### Bug Fixes

* **vms:** quickemu starts on the host-only QEMU -- no smb= share without smbd ([007a1d0](https://github.com/i-am-logger/mynixos/commit/007a1d04d6e684aa8457c1ba226f58a9e7437fdd))


### Code Refactoring

* **streaming:** OBS's virtual camera follows graphical.streaming; my.video removed ([9b306d5](https://github.com/i-am-logger/mynixos/commit/9b306d54e264e09133a11ba9b9a7dfb0915746f3))


### Miscellaneous

* **deps:** vogix 0.16.1 ([5be8d94](https://github.com/i-am-logger/mynixos/commit/5be8d9438dec56a5f7f03456d7166899a4d1aa0f))

## [0.37.0](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.36.2...mynixos-v0.37.0) (2026-11-26)


### Features

* **dev:** the dev workspace -- development CLIs in one devenv, not on the host ([3a00ff9](https://github.com/i-am-logger/mynixos/commit/3a00ff9359b5d66a0e194f7f5295b264de94b23e))

## [0.36.2](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.36.1...mynixos-v0.36.2) (2026-11-26)


### Bug Fixes

* no development tooling on the running system ([85afa66](https://github.com/i-am-logger/mynixos/commit/85afa66e992d518634c8f610400106ddf0ab2c0e))

## [0.36.1](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.36.0...mynixos-v0.36.1) (2026-11-26)


### Bug Fixes

* one QEMU per host, no 32-bit graphics without a 32-bit consumer ([0ec43bb](https://github.com/i-am-logger/mynixos/commit/0ec43bb9c2eea1adc97b5638e06f6a108bb8f517))
* runtime-lean overrides -- Hyprland unwrapped, no speech stack, webapps on Brave ([6e543ce](https://github.com/i-am-logger/mynixos/commit/6e543cea2c2e874e349a733b113395deea7c8551))

## [0.36.0](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.35.0...mynixos-v0.36.0) (2026-11-26)


### Features

* **performance:** runs.slice is exempt from systemd-oomd ([cddc0eb](https://github.com/i-am-logger/mynixos/commit/cddc0eb170511a414ed5594cab2d79706da2f003))


### Bug Fixes

* **communication:** persist Signal, Slack and Element profiles ([54d3247](https://github.com/i-am-logger/mynixos/commit/54d32471b0e8ee1f8a1c101717ad5892e2d3771a))

## [0.35.0](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.34.0...mynixos-v0.35.0) (2026-11-26)


### ⚠ BREAKING CHANGES

* **virtualisation:** my.dev.containers.{backend,autoStart}, my.virtualisation.containers (list) and my.virtualisation.libvirt are gone; use my.virtualisation.containers.{podman,docker,darwin,guests} and my.virtualisation.vms.libvirt.

### Features

* **performance:** runs.slice memory budget for releasable's runs ([b6053a9](https://github.com/i-am-logger/mynixos/commit/b6053a9ea52e9e4c25abb83545f07347cc694d01))
* **virtualisation:** one domain for container engines, Incus and VMs ([c773d18](https://github.com/i-am-logger/mynixos/commit/c773d188091612d215d4a66d6e3a5119f63ee5e8))
* **vms:** install media pinned by SHA-256 and kept with the VM ([9fa60b3](https://github.com/i-am-logger/mynixos/commit/9fa60b31e335c773a4b61066944a1eb38294f67d))


### Bug Fixes

* no build toolchains or dev libraries on the main OS ([ff325c8](https://github.com/i-am-logger/mynixos/commit/ff325c81a9f901bc4d2bbb6ea6d291213edc8584))

## [0.34.0](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.33.0...mynixos-v0.34.0) (2026-11-25)


### Features

* **elgato:** 4K X ships a patched uvcvideo for its settings mailbox ([dc0a92e](https://github.com/i-am-logger/mynixos/commit/dc0a92e4f01a6c83389040f56d2ebf631ba3f161))
* **peripherals:** Elgato Game Capture 4K X, vendor controls without sudo ([5ca5c65](https://github.com/i-am-logger/mynixos/commit/5ca5c65aaa55c68dce0dc6b1d79a47d6f1528eb1))
* **peripherals:** Logi Bolt receiver -- udev rules, ltunify and Solaar ([7a3d951](https://github.com/i-am-logger/mynixos/commit/7a3d9514ab3ed26d9733f6d9cdc1b4af06598911))
* **power-supplies:** Corsair HX1200i Series 2025 profile, sensors only ([beb9c27](https://github.com/i-am-logger/mynixos/commit/beb9c27655c09274397d5a91b759527e77dcd35b))
* **virtualisation:** libvirt, full VMs through libvirtd and virt-manager ([baf1052](https://github.com/i-am-logger/mynixos/commit/baf10528dce8c56fc73fe64221d86794c3491f85))


### Bug Fixes

* **display:** VRR only for fullscreen game/video content by default ([39afc01](https://github.com/i-am-logger/mynixos/commit/39afc01df94ae882e312d7b5ba55bfc146046bb1))
* **hyprland:** auto-HDR off, so a fullscreen SDR app keeps the HDR signal ([5077f8c](https://github.com/i-am-logger/mynixos/commit/5077f8c6cae2f66a284aae858c51116543fbb1c6))
* **hyprland:** set cm_auto_hdr through hl.config, where Hyprland reads it ([1b88eb2](https://github.com/i-am-logger/mynixos/commit/1b88eb2a37917eb8392a0b888d780a709f359e61))


### Code Refactoring

* **elgato:** the 4K X owns its HDMI workaround and the 4K X rule its speed modes ([7463791](https://github.com/i-am-logger/mynixos/commit/74637911ea07554041f29cba305f3fe11b6446b9))

## [0.33.0](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.32.0...mynixos-v0.33.0) (2026-11-25)


### Features

* **display:** my.hardware.display — monitor models, layout, HDR on by default ([933b826](https://github.com/i-am-logger/mynixos/commit/933b82699b0291dfeb7b17687daa72ed8105427a))
* **herdr:** clauth's plugin on wherever clauth is ([b5711f7](https://github.com/i-am-logger/mynixos/commit/b5711f76dd4d9bff5a19866f6463b0eb3ea98a36))


### Bug Fixes

* **clauth:** write ~/.claude.json through a bind mount or a symlink ([d82f4e5](https://github.com/i-am-logger/mynixos/commit/d82f4e558b7d517d147e70f02b3e805f8cf670dc))
* **display:** refuse mirror chains, prefix twins and shared workspaces ([d12d94c](https://github.com/i-am-logger/mynixos/commit/d12d94c640f61183b58466106a53bbf25b61d65b))

## [0.32.0](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.31.0...mynixos-v0.32.0) (2026-11-17)


### Features

* **darwin:** keep privacy grants across switches; sign baud; one zsh dump ([5e66538](https://github.com/i-am-logger/mynixos/commit/5e66538b0bc745f55cefa65cb33ff4e2c576828f))


### Miscellaneous

* **deps:** vogix 0.16.0, notification clicks send activation tokens ([34f7b4d](https://github.com/i-am-logger/mynixos/commit/34f7b4d7ac76d22a8707fb117ce9a0e7de44e737))

## [0.31.0](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.30.0...mynixos-v0.31.0) (2026-11-16)


### Features

* **nix:** one nixpkgs, pinned wherever nixpkgs is named ([8714e39](https://github.com/i-am-logger/mynixos/commit/8714e398b297d0ebc61b8c1ba421b12b93d7241f))


### Bug Fixes

* **brave:** re-pin the darwin DMG to 1.99.56 ([c74b18b](https://github.com/i-am-logger/mynixos/commit/c74b18b4d55ed3e4da0b89b5395073062dd19932))

## [0.30.0](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.29.0...mynixos-v0.30.0) (2026-11-16)


### Features

* **claude-code:** fleetWake, declarative fleet-mail wake units ([c42cec5](https://github.com/i-am-logger/mynixos/commit/c42cec5708ee8f8a9229e2d78fe196436ea63ad7))


### Bug Fixes

* every host evaluates on the updated nixpkgs ([45eeace](https://github.com/i-am-logger/mynixos/commit/45eeace25c84e2e2b5a356544fd86d313524cfd4))
* **hyprland:** leave the portal to NixOS ([f005ec2](https://github.com/i-am-logger/mynixos/commit/f005ec2af17edb149f98964b651dfd434f3743a1))
* **packages:** build on nixpkgs that links system libraries ([4ca9bb2](https://github.com/i-am-logger/mynixos/commit/4ca9bb2634c0e75c75348f6d3f823ad0211eddea))
* **radicle:** permit radicle-node 1.10.3 where radicle is in use ([a8b99c8](https://github.com/i-am-logger/mynixos/commit/a8b99c8d12a2a6d7fb60f81555d310f936ae2d20))
* **yubico:** build ripasso-cursive with its bundled libgit2 ([b752753](https://github.com/i-am-logger/mynixos/commit/b752753d06c76af1cd62bd5f980f97a4eddcc99b))


### Miscellaneous

* **deps:** vogix 0.14.2 and every input updated ([be8c767](https://github.com/i-am-logger/mynixos/commit/be8c767fe12fdfb78e826be97b8ba6074b0f7ea4))
* **deps:** vogix 0.15.0 ([e175dc3](https://github.com/i-am-logger/mynixos/commit/e175dc32bf2223aa97c4bed0508faaad1f58f230))

## [0.29.0](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.28.0...mynixos-v0.29.0) (2026-11-16)


### Features

* **hyprland:** Lua is the default config engine ([455bd19](https://github.com/i-am-logger/mynixos/commit/455bd19e9bb462052cc26b3b9327e39d431b3e32))
* **hyprland:** one cursor theme with every shape ([d2c82f6](https://github.com/i-am-logger/mynixos/commit/d2c82f6e5d94b67291d0ca1df98629ba16e6817d))
* **security-keys:** offer only the cards that live here; sudo trusts every key ([9110d41](https://github.com/i-am-logger/mynixos/commit/9110d415cc4bd96c0fe7505996b0fa27c115978e))

## [0.28.0](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.27.0...mynixos-v0.28.0) (2026-11-15)


### Features

* **claude-code:** merge settings into ~/.claude/settings.json ([b1a745d](https://github.com/i-am-logger/mynixos/commit/b1a745d1c2836c7eff703c4ef458e306cff5f1a1))
* **hardware:** add the Gigabyte TRX50 AERO D motherboard profile ([5ef7de3](https://github.com/i-am-logger/mynixos/commit/5ef7de3fe52d0de25d3ef19313bdccfc7e740493))
* **input:** per-user fcitx5 input method ([179f5b3](https://github.com/i-am-logger/mynixos/commit/179f5b33acb1f02937efb44b4347197e2017616c))
* **system:** /etc/nixos as a link to the flake checkout ([7d692fb](https://github.com/i-am-logger/mynixos/commit/7d692fbb9f6f492fdcaed16a61b245d189786edf))
* **terminals:** baud config module ([567cb83](https://github.com/i-am-logger/mynixos/commit/567cb83bb0d0e7f801d951c694c8af72d0ab8efb))
* **terminals:** baud is the default terminal ([b1b7c9f](https://github.com/i-am-logger/mynixos/commit/b1b7c9f8e79a05a2b5c337239998bc4b3648d3a8))
* **theming:** follow the vogix polarity in the GNOME color-scheme ([98caed3](https://github.com/i-am-logger/mynixos/commit/98caed300e4e162dd7b9a6adba2e80845c43f355))
* **users:** state the account database as derived, not writable ([191f4de](https://github.com/i-am-logger/mynixos/commit/191f4ded31611cad028d73693311735e003e2800))
* **yubico:** cache the PIN for 400 days ([ce30e60](https://github.com/i-am-logger/mynixos/commit/ce30e608c2886f925d5646262aef2fdf18e91782))


### Bug Fixes

* **environment:** install the selected terminal ([99ee8c6](https://github.com/i-am-logger/mynixos/commit/99ee8c6dde4ab350d0ddd53a7800a10a5a6376df))
* **impermanence:** adopt an identical machine-id on a live switch ([08f69c0](https://github.com/i-am-logger/mynixos/commit/08f69c00321dd41f43404cfc6e581f1fff63d9c8))
* **impermanence:** keep boot state across reboots ([2a50f05](https://github.com/i-am-logger/mynixos/commit/2a50f05f55275a908b5bf1dec05088aebb133ad3))


### Miscellaneous

* **deps:** vogix 0.14.0; theme fcitx5 and baud per user ([6b14221](https://github.com/i-am-logger/mynixos/commit/6b14221791c65140f4165e1f82567d0da3ebb475))
* **deps:** vogix 0.14.1 ([19b207c](https://github.com/i-am-logger/mynixos/commit/19b207ca2e6b30d4b92d3456f0a87448eafe9fae))

## [0.27.0](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.26.1...mynixos-v0.27.0) (2026-10-28)


### Features

* **herdr:** plugins and clauth; drop the claude-code account wrapper ([c46ff60](https://github.com/i-am-logger/mynixos/commit/c46ff60d3bac69fa7741047c66a0f8541c7adcc4))


### Bug Fixes

* **hyprland:** raise repeat_delay so a slow keypress is not a repeat ([d519097](https://github.com/i-am-logger/mynixos/commit/d519097a0336d29803bf084249d8f773922531e6))
* **x870e-aorus-elite:** gate the board's config on the board being enabled ([b1ca93e](https://github.com/i-am-logger/mynixos/commit/b1ca93ed531088763581d386582be311e588cefb))


### Miscellaneous

* **deps:** vogix 0.12.3 ([6cccbc9](https://github.com/i-am-logger/mynixos/commit/6cccbc9154a3b5d1158a4c326596cbc86a15a4d0))

## [0.26.1](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.26.0...mynixos-v0.26.1) (2026-09-26)


### Bug Fixes

* **deps:** pin vogix to v0.12.2 ([751a8c1](https://github.com/i-am-logger/mynixos/commit/751a8c135c176f380df24b0227e05da4c5531514))

## [0.26.0](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.25.0...mynixos-v0.26.0) (2026-09-25)


### ⚠ BREAKING CHANGES

* **vogix:** needs a vogix with the machine module (vogix.machine, vogix.hardware.devices). With the vogix v0.11.0 pin, a host with vogix theming on fails to read my.system.persistence ("attribute 'machine' missing").

### Features

* **rke2:** replace k3s with RKE2 and Cilium ([4b3c2a1](https://github.com/i-am-logger/mynixos/commit/4b3c2a198654914638cb25be426522738db59844))
* **vogix:** persist the machine owner's drop zone; hardware leaves the user apply hooks ([e0347b2](https://github.com/i-am-logger/mynixos/commit/e0347b238167b792ec64c287e5df21f41e20c0d2))


### Bug Fixes

* **persistence:** a persisted directory is created with the owner tmpfiles gives it ([1158474](https://github.com/i-am-logger/mynixos/commit/1158474473ac144c079137b227d8e532b5f92566))
* **radicle:** systemd owns the node's control socket ([a5a496a](https://github.com/i-am-logger/mynixos/commit/a5a496a2b2016c1d41734089f34ea7cf6d81e78b))
* **tailscale:** a switch over Tailscale SSH must not restart tailscaled ([8864669](https://github.com/i-am-logger/mynixos/commit/88646693d82bc5e16ef0a23e59d5ce700e13e209))
* **tailscale:** resolve through systemd-resolved, so a link flap cannot strand DNS ([414470a](https://github.com/i-am-logger/mynixos/commit/414470a7b5ecba4fb0cd47ab6367debc6c1c0a28))
* **vogix:** a host without a machine owner keeps its Kraken and K2 HE, without their devices ([13746a8](https://github.com/i-am-logger/mynixos/commit/13746a8ee319c5bab1d2dc749ea7cddcd70cb362))


### Documentation

* platforms/oci-variant is a variant, not a fourth platform ([ca0c53d](https://github.com/i-am-logger/mynixos/commit/ca0c53d052d51d6962137b1933d61d7697638c13))
* **vogix:** the module header no longer claims it wires kanata ([547a2be](https://github.com/i-am-logger/mynixos/commit/547a2be3caa22b4b88231e30afba90031b08609f))


### Miscellaneous

* **deps:** pin vogix to v0.12.0 ([0e1176d](https://github.com/i-am-logger/mynixos/commit/0e1176d837f5d7e9737b30e1c2567b30e16eadaf))

## [0.25.0](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.24.1...mynixos-v0.25.0) (2026-09-22)


### Features

* **nixpkgs-fixes:** build Brave on darwin from the signed DMG ([cc4737c](https://github.com/i-am-logger/mynixos/commit/cc4737c652c627097e3c65495db098e9a8bf8931))


### Bug Fixes

* **openssh:** hand darwin's authorized keys to nix-darwin instead of writing them by hand ([854f614](https://github.com/i-am-logger/mynixos/commit/854f6141242fee972523d50eaa03db572dfa827d))
* **systemd:** journald retention through settings.Journal, not the removed extraConfig ([2d6f1d2](https://github.com/i-am-logger/mynixos/commit/2d6f1d2be9e974da8346e04b395b6d51284f515b))


### Miscellaneous

* **deps:** update flake inputs ([4629cb9](https://github.com/i-am-logger/mynixos/commit/4629cb9e931304d9d745744407f189eaad9388c1))
* **devenv:** the release gate as devenv tasks ([1568f56](https://github.com/i-am-logger/mynixos/commit/1568f5636c7d7d43215d156303911a60ad1628a2))

## [0.24.1](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.24.0...mynixos-v0.24.1) (2026-09-05)


### Bug Fixes

* **legion-16irx8h:** gate GRUB on !secureBoot so lanzaboote can take over ([#169](https://github.com/i-am-logger/mynixos/issues/169)) ([2e75a9b](https://github.com/i-am-logger/mynixos/commit/2e75a9b2a23ba3724ed0e38b29bc098e6b95a91c))

## [0.24.0](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.23.0...mynixos-v0.24.0) (2026-09-05)


### Features

* **ai:** install opencv and unify CUDA behind cudaSupport ([#167](https://github.com/i-am-logger/mynixos/issues/167)) ([b618bcb](https://github.com/i-am-logger/mynixos/commit/b618bcb79fd9019f57092bd85e7cada9f5288e87))

## [0.23.0](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.22.0...mynixos-v0.23.0) (2026-09-04)


### Features

* **ai:** package the babysitter CLI as a per-user app ([40d2150](https://github.com/i-am-logger/mynixos/commit/40d2150e20c07c0a1c8c794b2a96f122cd51e945))
* **bespec:** remove the visualizer and its package ([24b21d8](https://github.com/i-am-logger/mynixos/commit/24b21d83a656acfac79dd8b08bcee88fd0350788))
* **dev:** podman as the default container backend ([961616d](https://github.com/i-am-logger/mynixos/commit/961616dfd34d68b45d83ca2fd239cf04e89e5aa2))
* **infra:** my.infra.ociRoles — a host runs a role, written once ([5d13bea](https://github.com/i-am-logger/mynixos/commit/5d13bea7d139f62f03d66b4debda07b0bd20f48c))
* **lib:** mkSystem gains platform = "oci" ([5dcbc33](https://github.com/i-am-logger/mynixos/commit/5dcbc33fbb99bfd2c69d2b07a80813d8da9e23e5))
* **network:** a tailnet liveness probe that takes a dead role down ([f2f7ce7](https://github.com/i-am-logger/mynixos/commit/f2f7ce72620892dd69dbf75dd08f73524fd87056))
* **oci:** a role's journal reaches the host that runs it ([49acdc8](https://github.com/i-am-logger/mynixos/commit/49acdc8340c9dd39c413aac4bbbc08f8c5cefc63))
* **radicle:** a role serves its own CI reports, and the explorer proxies them ([9bde3f7](https://github.com/i-am-logger/mynixos/commit/9bde3f7f5b00911852f9174b7b1e63bc34188f13))
* **radicle:** deliver a role's node key as a file, not through sops ([894b407](https://github.com/i-am-logger/mynixos/commit/894b4072d278774cd94065b9d6eb7b3aa1e62a97))
* **radicle:** explorer UI over HTTPS, local avatars, and a CI report page ([8747dce](https://github.com/i-am-logger/mynixos/commit/8747dcea85e2008ac910b485a0e61f907fee397d))
* **radicle:** give the builder openssh, rad, and a signing identity ([70f6008](https://github.com/i-am-logger/mynixos/commit/70f60086e1c205ef97c689e056989ee8dc2a1550))
* **radicle:** make a CI failure readable, and let a builder sandbox ([463805e](https://github.com/i-am-logger/mynixos/commit/463805e940a8971f2988f0e550713dc5a6e331cd))
* **radicle:** seed and builder become services, not system builders ([9276a01](https://github.com/i-am-logger/mynixos/commit/9276a0103638d72ab21b1da4e4f36eac3eda65d8))
* **radicle:** tailnet-private radicle forge with multi-arch CI and GitHub mirror ([4ec3374](https://github.com/i-am-logger/mynixos/commit/4ec3374b81a38e88f10aa56ffd7351bed92e0711))
* **radicle:** the mirror can run in a role ([6b94d7b](https://github.com/i-am-logger/mynixos/commit/6b94d7b8aa93c03bd8bcb00b5c5aa0a93b279976))
* **secrets:** refuse sops files in /nix/store by default ([4473887](https://github.com/i-am-logger/mynixos/commit/447388726c3d8d7585ef32d9c72183ea600e8d38))
* **security-keys:** cache the PIN, and let touch be the presence check ([70b8b26](https://github.com/i-am-logger/mynixos/commit/70b8b26ed7899a1c4c5f626cf6fce68b4126ed3e))
* **security:** sudo can answer to the agent the caller forwarded ([e47c5fd](https://github.com/i-am-logger/mynixos/commit/e47c5fd270bf72a611129269d296e9170f4bd541))
* **system:** fail when two accounts share a uid or gid ([eee87e9](https://github.com/i-am-logger/mynixos/commit/eee87e9b68fcf1a099c85a869506e71ad4d17d6a))
* **tailscale:** the tailnet name follows the machine's hostname ([89f22c6](https://github.com/i-am-logger/mynixos/commit/89f22c6f495149968d131c26618824756a850906))
* **users:** HUD wiring — per-user font size, keyboard layouts, clipboard secret filter ([687a5b2](https://github.com/i-am-logger/mynixos/commit/687a5b223bbb3711c529a0633528067c641b32ee))


### Bug Fixes

* **graphical:** re-raise the Hyprland session when the user manager restarts ([644aacc](https://github.com/i-am-logger/mynixos/commit/644aaccbf2f52f44dda5d7e727b29455853fc7e8))
* **graphical:** touch-to-login at the greeter — non-interactive pam_u2f, password as backup ([3685440](https://github.com/i-am-logger/mynixos/commit/36854406233a6e47488ba14b0262eb2f11d46d8d))
* **impermanence:** two features may need the same directory persisted ([b7cc632](https://github.com/i-am-logger/mynixos/commit/b7cc6329f32f194605f95fcae45142cfc405d7be))
* **login:** SDDM wayland sessions no longer die to the VT release signal ([b6af2b9](https://github.com/i-am-logger/mynixos/commit/b6af2b97199a4616a7ea09e372f10622a27435b3))
* **radicle:** a seed role's name is the node name, not a suffix ([5c9d9c3](https://github.com/i-am-logger/mynixos/commit/5c9d9c3634c68b1f528e9f36e3b004957994fa21))
* **radicle:** deliver the node's RAD_HOME by symlink, not by bind mount ([7172fa5](https://github.com/i-am-logger/mynixos/commit/7172fa56634da87058a41d2658fefaa4e1d5d4de))
* **radicle:** every unit needs the container treatment, and a builder owns its toolchain ([85aa978](https://github.com/i-am-logger/mynixos/commit/85aa978f3968fc32ecd9f95ddbae7778e1b95898))
* **radicle:** leave PrivateUsers alone -- it stopped the broker ([5952c50](https://github.com/i-am-logger/mynixos/commit/5952c50486eb6832a05c58a597dc3db513bf53ee))
* **radicle:** let a containerised builder sandbox its builds ([3eeb42c](https://github.com/i-am-logger/mynixos/commit/3eeb42cb3321c5fc4799ea394353e6cd602e407c))
* **radicle:** link the node key from where the host put it, and wait for the node ([5074870](https://github.com/i-am-logger/mynixos/commit/5074870fc69ac2d0661d186d4153555526be73f4))
* **radicle:** point the CI adapter's rad at the node profile ([83dffe9](https://github.com/i-am-logger/mynixos/commit/83dffe9c089d9784ea17d8b82960083441486ded))
* **radicle:** proxy /raw, so a README's own images render ([77cfad4](https://github.com/i-am-logger/mynixos/commit/77cfad4756e2e14755c80197e4cb3de3e2282555))
* **radicle:** seeding a repository now acquires it, and waits for a node that is really serving ([22d1ec2](https://github.com/i-am-logger/mynixos/commit/22d1ec23986d052bb2489d921d1fe5fc3837bfd9))
* **radicle:** systemd confinement cannot work in a container ([c80bbd3](https://github.com/i-am-logger/mynixos/commit/c80bbd34a151c7542217aec1a7dd3ceec6f61489))
* **radicle:** the CI broker waits for the node's socket instead of racing it ([7be95aa](https://github.com/i-am-logger/mynixos/commit/7be95aa436337272ed915d1c6f29ddacf3f7019f))
* **security-keys:** one gpg default-key, chosen by a primary flag ([f157f03](https://github.com/i-am-logger/mynixos/commit/f157f036bec7b7c9f85402b1a7c8c917ab0f29fb))
* **security:** sudo cannot be authorized by a key kept in the machine ([780e29f](https://github.com/i-am-logger/mynixos/commit/780e29fb3c6fdc162b60a52940a4c2683a8f19c1))
* **system:** the id guard must not fail the rebuild that repairs the collision ([abf739e](https://github.com/i-am-logger/mynixos/commit/abf739e75aaa37027ae6f90806f582726e36d4da))
* **system:** the unique-ids timer must re-arm from inactive ([47e3228](https://github.com/i-am-logger/mynixos/commit/47e32284f835ccd3f3a3fca5976ee78f5ca8257e))
* **tailscale:** a role picks its own WireGuard port, and a host can relay for them ([3ac704e](https://github.com/i-am-logger/mynixos/commit/3ac704ed0f6fe2685a4deab20c8f885e77f41fc9))
* **virtualisation:** a nix build needs SYS_ADMIN, not just an unmasked /proc ([d3a01ce](https://github.com/i-am-logger/mynixos/commit/d3a01ce38806dc430e32507b863a6392988c40ec))
* **virtualisation:** a nix build needs two syscalls, not a capability ([03467b0](https://github.com/i-am-logger/mynixos/commit/03467b03e272d36f12d7acb27038613a38115869))
* **virtualisation:** discriminate a bare system from an entry explicitly ([418397b](https://github.com/i-am-logger/mynixos/commit/418397b4dd44e12564428188f4d692cc2f980006))
* **virtualisation:** patch the pasta NULL deref that kills a guest's network ([82aac98](https://github.com/i-am-logger/mynixos/commit/82aac987a1138209f24c059bcfcf17e91c1f6cf5))
* **virtualisation:** restart pacing, and a guest journal the host can read ([bd654c2](https://github.com/i-am-logger/mynixos/commit/bd654c264a70e2a8a90a9aa397e9dc08ea46561d))
* **vogix:** track the branch that has the option this flake sets ([cef3f64](https://github.com/i-am-logger/mynixos/commit/cef3f64adc1fff8a76c9106d33a7ee8f1149e289))
* **yubikey:** a PIN prompt should be a window, not a captured terminal ([9c41b92](https://github.com/i-am-logger/mynixos/commit/9c41b9229b7b13713995347bff8ee44e99f5e99f))
* **yubikey:** jj signs with the inserted card, like git already does ([d23feb4](https://github.com/i-am-logger/mynixos/commit/d23feb4a69b0eefbdd46dbeef4d61e5c3ab41420))


### Code Refactoring

* a container image is an output of a machine, not a kind of machine ([a453a96](https://github.com/i-am-logger/mynixos/commit/a453a9654764144ed1f3cd319023cdc371ed7966))
* my.virtualisation.containers -- a host runs other mynixos systems ([1b2ee70](https://github.com/i-am-logger/mynixos/commit/1b2ee7001adb29920c892092619ed7cd3b764ef7))


### Documentation

* **radicle:** correct the claims the implementation disproved ([ec7e933](https://github.com/i-am-logger/mynixos/commit/ec7e9337c9b91e052e226002a68ecf2573573900))
* **radicle:** say where the sops file may live ([cfad8d0](https://github.com/i-am-logger/mynixos/commit/cfad8d06795d5a5b92a888c2c93dfea47821b23b))
* **radicle:** the host seed is retired; record what retiring one touches ([994fb47](https://github.com/i-am-logger/mynixos/commit/994fb47a21e088191c760f74ea9d72986ea13182))
* the container architecture as built, and CLAUDE.md brought current ([1630a7d](https://github.com/i-am-logger/mynixos/commit/1630a7dc2b326ad89ea65410225b14394250ac1b))


### Miscellaneous

* **deps:** pin vogix to v0.11.0 instead of the hud-live branch ([9dcb699](https://github.com/i-am-logger/mynixos/commit/9dcb6999878052d4eb7682eccc60e453510f625f))
* **deps:** update flake inputs ([7a2c344](https://github.com/i-am-logger/mynixos/commit/7a2c344d561a0ade64e8659171c4c5e35b7f2678))

## [0.22.0](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.21.1...mynixos-v0.22.0) (2026-08-29)


### ⚠ BREAKING CHANGES

* **graphical:** the desktop is the vogix shell — waybar, mako, hyprlock, walker and the old login deleted ([#163](https://github.com/i-am-logger/mynixos/issues/163))

### Features

* **graphical:** the desktop is the vogix shell — waybar, mako, hyprlock, walker and the old login deleted ([#163](https://github.com/i-am-logger/mynixos/issues/163)) ([0a28dbf](https://github.com/i-am-logger/mynixos/commit/0a28dbfdc04d385b05cd197283cf97d268d65162))

## [0.21.1](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.21.0...mynixos-v0.21.1) (2026-08-29)


### Bug Fixes

* **ai:** guard ollama state dir against DynamicUser EXDEV migration ([ee25313](https://github.com/i-am-logger/mynixos/commit/ee25313a4e068ef11055680bb7d021f51e6ed4ac))

## [0.21.0](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.20.0...mynixos-v0.21.0) (2026-08-29)


### Features

* **claude-code:** route claude to an account by working directory ([cd305f2](https://github.com/i-am-logger/mynixos/commit/cd305f2861ed038296bb0621017ef495c9f1935a))
* **graphical:** render Hyprland's Lua config dialect ([#161](https://github.com/i-am-logger/mynixos/issues/161)) ([ceedfc8](https://github.com/i-am-logger/mynixos/commit/ceedfc86de7bc438351a31ecc47d44f5495b98e0))


### Bug Fixes

* **claude-code:** name the wrapped package like upstream ([bb7e104](https://github.com/i-am-logger/mynixos/commit/bb7e104d469956d10e55effdbeada49b6cda71c1))
* **claude-code:** resolve ~ in account directories at eval time ([ac48ca2](https://github.com/i-am-logger/mynixos/commit/ac48ca26f6d997200b81bffbe8c80790fa763935))

## [0.20.0](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.19.0...mynixos-v0.20.0) (2026-08-20)


### Features

* **system:** rebuild-system update, and stop shipping an update that cannot run ([e050fdb](https://github.com/i-am-logger/mynixos/commit/e050fdb29967a6031507cfdf1415e6642dc4b03d))

## [0.19.0](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.18.4...mynixos-v0.19.0) (2026-08-17)


### Features

* **users:** zsh is the default login shell on every platform ([#157](https://github.com/i-am-logger/mynixos/issues/157)) ([c728107](https://github.com/i-am-logger/mynixos/commit/c7281076ab9d3475be79d0e7ebbcf0390442e7ef))

## [0.18.4](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.18.3...mynixos-v0.18.4) (2026-08-16)


### Bug Fixes

* zero-warning evaluations — HM rebase, rust-overlay bump, fzf API ([#155](https://github.com/i-am-logger/mynixos/issues/155)) ([f7e5237](https://github.com/i-am-logger/mynixos/commit/f7e5237406f3e5b63ddb05e521b0bea30aa50895))

## [0.18.3](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.18.2...mynixos-v0.18.3) (2026-08-16)


### Bug Fixes

* **system:** skip the localInputs override when the checkout matches the lock ([#153](https://github.com/i-am-logger/mynixos/issues/153)) ([ebc6563](https://github.com/i-am-logger/mynixos/commit/ebc65630e1306a6b779d288a315c7b09cd606b0b))

## [0.18.2](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.18.1...mynixos-v0.18.2) (2026-08-16)


### Miscellaneous

* **deps:** vogix 0.8.4 ([#151](https://github.com/i-am-logger/mynixos/issues/151)) ([2566c2a](https://github.com/i-am-logger/mynixos/commit/2566c2a6bcba9339feb4e503799f4e9f5f9c3a9e))

## [0.18.1](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.18.0...mynixos-v0.18.1) (2026-08-15)


### Miscellaneous

* **deps:** flake update — nixpkgs 2026-08-13 + vogix concurrent-spawn test fixes ([#149](https://github.com/i-am-logger/mynixos/issues/149)) ([488fa2c](https://github.com/i-am-logger/mynixos/commit/488fa2cae8d165330a991f65dad6a0c94668dea4))

## [0.18.0](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.17.1...mynixos-v0.18.0) (2026-08-11)


### Features

* **network:** Tailscale SSH on Linux, Remote Login keys and hardening on darwin ([#147](https://github.com/i-am-logger/mynixos/issues/147)) ([77ff4fb](https://github.com/i-am-logger/mynixos/commit/77ff4fbe9af7b68615a6803fb9d86ceef2572deb))

## [0.17.1](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.17.0...mynixos-v0.17.1) (2026-08-10)


### Miscellaneous

* **deps:** vogix 0.8.3 ([#145](https://github.com/i-am-logger/mynixos/issues/145)) ([8f00119](https://github.com/i-am-logger/mynixos/commit/8f0011966f6839effca77830de5023ac572e9ccf))

## [0.17.0](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.16.0...mynixos-v0.17.0) (2026-08-10)


### Features

* Apple/Sipeed peripherals, RustDesk and qobine apps ([#143](https://github.com/i-am-logger/mynixos/issues/143)) ([1ec4a4e](https://github.com/i-am-logger/mynixos/commit/1ec4a4edece743b80ab88f939775933fb824c96e))

## [0.16.0](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.15.1...mynixos-v0.16.0) (2026-08-10)


### Features

* **apps:** herdr as the default multiplexer, discord per platform ([#141](https://github.com/i-am-logger/mynixos/issues/141)) ([912a0e3](https://github.com/i-am-logger/mynixos/commit/912a0e346e9ce798bba27634ac84a76dee3ffa48))

## [0.15.1](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.15.0...mynixos-v0.15.1) (2026-08-04)


### Bug Fixes

* **wezterm:** repair line editing, window sizing and transparency on macOS ([#139](https://github.com/i-am-logger/mynixos/issues/139)) ([a623c0b](https://github.com/i-am-logger/mynixos/commit/a623c0b25f3bc43bb66a346743a613e84642157c))

## [0.15.0](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.14.0...mynixos-v0.15.0) (2026-08-04)


### Features

* **platforms:** first-class nix-darwin support ([#137](https://github.com/i-am-logger/mynixos/issues/137)) ([606cb98](https://github.com/i-am-logger/mynixos/commit/606cb98a7dfa31c27c2457d1fbe063d27f16b6ac))

## [0.14.0](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.13.0...mynixos-v0.14.0) (2026-07-04)


### Features

* **git:** add glab and gitlab.com SSH URL rewrite ([#135](https://github.com/i-am-logger/mynixos/issues/135)) ([ac4c558](https://github.com/i-am-logger/mynixos/commit/ac4c5584e0b1d65e36a7d26331672e2f451d3ac1))

## [0.13.0](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.12.0...mynixos-v0.13.0) (2026-07-01)


### Features

* **system:** build the kernel from a local source tree ([#133](https://github.com/i-am-logger/mynixos/issues/133)) ([4db4f5e](https://github.com/i-am-logger/mynixos/commit/4db4f5ec8a2fcd4e62760f4e452cd48af7fc33e2))

## [0.12.0](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.11.2...mynixos-v0.12.0) (2026-07-01)


### Features

* **forensics:** unify diagnostics under my.forensics ([#131](https://github.com/i-am-logger/mynixos/issues/131)) ([0a30c6c](https://github.com/i-am-logger/mynixos/commit/0a30c6cde9e7cb2813fca4cfb919acbe6d8cdc0b))

## [0.11.2](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.11.1...mynixos-v0.11.2) (2026-06-19)


### Bug Fixes

* **deps:** vogix 0.8.1 — WmAction ontology (presets sourced from praxis) ([92eef69](https://github.com/i-am-logger/mynixos/commit/92eef690c865181eb986b2baa5369e53736ba945))

## [0.11.1](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.11.0...mynixos-v0.11.1) (2026-06-17)


### Bug Fixes

* **deps:** vogix 0.8.0 + nixpkgs deprecation fixes ([#127](https://github.com/i-am-logger/mynixos/issues/127)) ([d4e7f32](https://github.com/i-am-logger/mynixos/commit/d4e7f32b820144330fab8b13d27d9c9d4d8a3365))

## [0.11.0](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.10.5...mynixos-v0.11.0) (2026-06-15)


### Features

* **security:** add my.security.tpm to suppress unused NvPCR measured-boot setup ([#123](https://github.com/i-am-logger/mynixos/issues/123)) ([d86fed5](https://github.com/i-am-logger/mynixos/commit/d86fed57a365f7008347558c6889b3172013bfcd))

## [0.10.5](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.10.4...mynixos-v0.10.5) (2026-06-15)


### Bug Fixes

* **hardware/k2-he:** correct the OpenRGB registration note ([#124](https://github.com/i-am-logger/mynixos/issues/124)) ([1667a0b](https://github.com/i-am-logger/mynixos/commit/1667a0b74d3364499b98457a8da76694c92f2ad8))

## [0.10.4](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.10.3...mynixos-v0.10.4) (2026-06-12)


### Bug Fixes

* **apps:** mkApp must source pkgs from config — hotfix for broken real builds ([#119](https://github.com/i-am-logger/mynixos/issues/119) regression) ([#121](https://github.com/i-am-logger/mynixos/issues/121)) ([7d38cd9](https://github.com/i-am-logger/mynixos/commit/7d38cd91e85e529bc853d5f44445b2e43b6110db))

## [0.10.3](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.10.2...mynixos-v0.10.3) (2026-06-12)


### Code Refactoring

* mkApp DSL helper, evidence-based type-safety, dead-code removal, and a booting VM test ([#119](https://github.com/i-am-logger/mynixos/issues/119)) ([633add7](https://github.com/i-am-logger/mynixos/commit/633add78968d1f071de5cba2a5a934ad6b7c66d5))

## [0.10.2](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.10.1...mynixos-v0.10.2) (2026-06-11)


### Bug Fixes

* **hm:** align with home-manager 26.11 — bump stateVersion to 26.11, pin changed defaults (yazi wrapper, hyprland configType, xdg.userDirs), swww-&gt;awww ([8303225](https://github.com/i-am-logger/mynixos/commit/8303225feb58267a98c6673b1035244788779b67))
* **security:** bound lanzaboote boot menu (configurationLimit = 10) ([0a2bfec](https://github.com/i-am-logger/mynixos/commit/0a2bfecef3bc8044df3876870230ee09b8d50db5))
* **security:** drop inert lanzaboote loader.conf signing keys (silence boot 'Unknown line' warnings) ([e3fe525](https://github.com/i-am-logger/mynixos/commit/e3fe525c2baae44a24548dd513fc8cafe027bab3))
* **ssh:** migrate programs.ssh.matchBlocks -&gt; settings (HM 26.11 deprecation) ([7cdccc3](https://github.com/i-am-logger/mynixos/commit/7cdccc3250d33af96721d516f1bb5d1cc6daa4c4))
* **webapps:** rename programs.webApps -&gt; programs.webapps; bump HM lock ([10ca744](https://github.com/i-am-logger/mynixos/commit/10ca74495b845cb6149f80cd2aaecdc78508bcfd))


### Miscellaneous

* **flake:** bump home-manager (webapps rebased onto HM 26.11; fixes HM/nixpkgs version skew) ([694a384](https://github.com/i-am-logger/mynixos/commit/694a384e15f8e78242fbda99cb170c7c8b8392e1))
* **flake:** nix flake update (disko, lanzaboote) ([91dc8b5](https://github.com/i-am-logger/mynixos/commit/91dc8b574dfcedebb406c04dbc015ccc12ac326e))

## [0.10.1](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.10.0...mynixos-v0.10.1) (2026-06-10)


### Miscellaneous

* **flake:** update inputs (crane, disko, git-hooks, …) ([e943a6c](https://github.com/i-am-logger/mynixos/commit/e943a6cf83b28a68608fc357d6cec3d75284076f))

## [0.10.0](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.9.6...mynixos-v0.10.0) (2026-06-10)


### Features

* **bespec:** bump to 1.7.0-linux-pipewire fork ([c163679](https://github.com/i-am-logger/mynixos/commit/c1636790c8e81790efb1bc515cc842aa8feb560a))
* bridge vogix hardware modules from mynixos config ([c5f4a4c](https://github.com/i-am-logger/mynixos/commit/c5f4a4cd5bbf04de4eb07942270adc72b4763bb3))
* **performance:** keep the per-user systemd manager off the OOM killer ([9b05e01](https://github.com/i-am-logger/mynixos/commit/9b05e010fe72ec77b1a7e9c1c5cb8084d9c803ce))
* vogix app integration (bespec, wezterm, btop, helix) ([5a92380](https://github.com/i-am-logger/mynixos/commit/5a923806be82570da2eae18fed69908bdacecdba))
* vogix behavior system + hardware RGB + console ([de4906c](https://github.com/i-am-logger/mynixos/commit/de4906c53c92a48d0e2b9e8bf890c6d99dd0cb81))


### Bug Fixes

* **environment:** launch Hyprland via start-hyprland in greetd ([4694050](https://github.com/i-am-logger/mynixos/commit/46940506496b9545e6aa5600d5f32753aa05fa7e))
* **graphical:** drop hardcoded WAYLAND_DISPLAY (broke GDM greeter on GNOME 50) ([7d8843c](https://github.com/i-am-logger/mynixos/commit/7d8843ca68e7be3edc544bf708f87e47ba10ad2f))
* **hardware/amd:** disable GFXOFF on the Raphael iGPU + restore machine-driver pattern ([c32e709](https://github.com/i-am-logger/mynixos/commit/c32e709c9cca95d509f9b00f94adda979512afc7))
* **hyprland:** concatenate vogix-generated windowrules instead of clobbering ([350dd89](https://github.com/i-am-logger/mynixos/commit/350dd89508bcc9f1301983f5a7df0a8e92161035))
* **hyprland:** drop the redundant partial session-env import ([f79e525](https://github.com/i-am-logger/mynixos/commit/f79e5256b8423e027724dccdf5f7548a43535803))
* **keychron/k2-he:** unregister from OpenRGB QMK devices ([c78e30d](https://github.com/i-am-logger/mynixos/commit/c78e30d3dc9054c81f2c49098de9a54c7cb15bf6))
* remove return config and duplicate require from wezterm ([8e0d6f6](https://github.com/i-am-logger/mynixos/commit/8e0d6f69bce3de967514c0670b40b640a41754b2))


### Code Refactoring

* move console window/workspace rules to vogix ([2d9730a](https://github.com/i-am-logger/mynixos/commit/2d9730a155b57af6925acffdfc4ccd941e611b40))
* remove opencode integration ([e4608b0](https://github.com/i-am-logger/mynixos/commit/e4608b0c486a1f08e1e8e446f1c44affb738e3dd))
* remove wezterm keybindings (now in vogix) ([367cf4c](https://github.com/i-am-logger/mynixos/commit/367cf4c25c29ecc2afcc6d26d2fda461c33a867f))
* rename my.themes to my.theming ([2fad41f](https://github.com/i-am-logger/mynixos/commit/2fad41facd19ff97740cb1f8822e4608ab9c99ed))
* strip hyprland to infrastructure — vogix owns appearance + behavior ([6647b85](https://github.com/i-am-logger/mynixos/commit/6647b85c24849a0fd08dd5e09b24c98f679b3ca2))
* wire programs.vogix.appearance for scheme/theme/variant ([a4102c6](https://github.com/i-am-logger/mynixos/commit/a4102c62163611f90cc7ffacd12881e4c9522a08))


### Miscellaneous

* clear all statix lints (inherit-from, attrpath collapse, let-in merge) ([7041ccf](https://github.com/i-am-logger/mynixos/commit/7041ccfcd592f9f84dda1424afda3686985d7d7e))
* flake.lock bump — sops-nix, stylix, vogix, nixpkgs ([4558838](https://github.com/i-am-logger/mynixos/commit/455883862d6172b19d628112d360e74e643103f1))
* treefmt the unifi reconciler script (shfmt) ([feb70c9](https://github.com/i-am-logger/mynixos/commit/feb70c9a7110039d57ccd0c1e3c9f4b4c23a57e8))

## [0.9.6](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.9.5...mynixos-v0.9.6) (2026-03-19)


### Bug Fixes

* **streaming:** add cudatoolkit to advanced-scene-switcher on NVIDIA systems ([867df22](https://github.com/i-am-logger/mynixos/commit/867df22a4d4952f9f49523f1b5b40156d0e4dc22))

## [0.9.5](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.9.4...mynixos-v0.9.5) (2026-03-19)


### Bug Fixes

* **performance:** remove inotify sysctls (now nixpkgs defaults) ([39d9945](https://github.com/i-am-logger/mynixos/commit/39d99457fbff1e2dbee8bfa8b4a6ea92258fe1f1))
* **performance:** remove vm.max_map_count (nixpkgs default is 1048576) ([f7e935a](https://github.com/i-am-logger/mynixos/commit/f7e935a381284d018e991f336d1d3100ded614a8))

## [0.9.4](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.9.3...mynixos-v0.9.4) (2026-03-19)


### Bug Fixes

* **legion,security,performance:** port skyspy-dev hardware fixes ([#112](https://github.com/i-am-logger/mynixos/issues/112)) ([cb03c72](https://github.com/i-am-logger/mynixos/commit/cb03c723b667aee52ac3360de7de816aab8ceaf4))

## [0.9.3](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.9.2...mynixos-v0.9.3) (2026-03-19)


### Bug Fixes

* **hyprland:** use layoutmsg for togglesplit (removed in newer Hyprland) ([4e9e76c](https://github.com/i-am-logger/mynixos/commit/4e9e76cf8f99ae06b1ccc92fd12eff40d61a460b))

## [0.9.2](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.9.1...mynixos-v0.9.2) (2026-03-19)


### Bug Fixes

* **hypr-vogix:** use exec instead of exec-once for live reload on switch ([6ae5eb8](https://github.com/i-am-logger/mynixos/commit/6ae5eb8322e6d17cf1755b696d0ae35a0082cc91))

## [0.9.1](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.9.0...mynixos-v0.9.1) (2026-03-19)


### Bug Fixes

* **openclaw:** disable PrivateDevices (needs os.networkInterfaces) ([70c8d9e](https://github.com/i-am-logger/mynixos/commit/70c8d9e616ef1b774d558cf9da54059121443406))

## [0.9.0](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.8.0...mynixos-v0.9.0) (2026-03-19)


### ⚠ BREAKING CHANGES

* rename claudeProxy to claudeCodeProxy, auto-enable tor onion service

### Code Refactoring

* rename claudeProxy to claudeCodeProxy, auto-enable tor onion service ([4fb05ba](https://github.com/i-am-logger/mynixos/commit/4fb05ba199c3a3bb212c852b71ceb158007c000b))

## [0.8.0](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.7.0...mynixos-v0.8.0) (2026-03-19)


### Features

* **claude-proxy:** upgrade to 0.4.0, bind to 127.0.0.1, pass API key via env ([2afec7b](https://github.com/i-am-logger/mynixos/commit/2afec7b226a9b806d2b56a02f3270155b09b5ce1))


### Bug Fixes

* **openclaw:** dedicated openclaw group for client config access ([2e5390a](https://github.com/i-am-logger/mynixos/commit/2e5390a33a83a248b38298f063fbfbd9f1784f02))
* **openclaw:** security hardening and review fixes ([5b99273](https://github.com/i-am-logger/mynixos/commit/5b99273597cd7dfe203a6d5ebe17bde133780a8e))

## [0.7.0](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.6.0...mynixos-v0.7.0) (2026-03-19)


### Features

* **claude-code:** enable experimental agent teams env var ([1d6cfe2](https://github.com/i-am-logger/mynixos/commit/1d6cfe2ca20bc7260233c7f26e78bb8538b82380))
* **network:** headscale + tailscale + tor mesh VPN modules ([93adb06](https://github.com/i-am-logger/mynixos/commit/93adb06878e180575969f815219b841c8d7597ec))
* **openssh:** auto-populate authorized_keys from YubiKey SSH public keys ([858fd9d](https://github.com/i-am-logger/mynixos/commit/858fd9db7b6aa868103686e857241aca937e9a8a))


### Bug Fixes

* **network:** resolve CI lint warnings (statix, deadnix) ([63aba06](https://github.com/i-am-logger/mynixos/commit/63aba06239aadd5e76e1222bb26cbef2cff31fc7))
* **network:** security and review hardening for mesh VPN modules ([e9eed02](https://github.com/i-am-logger/mynixos/commit/e9eed022bd826da00ec58a8529ad0d1c245c4234))
* **network:** security hardening, openssh module, local DERP map ([30d1b6b](https://github.com/i-am-logger/mynixos/commit/30d1b6b4788fa183b6caea4ae06dceb676e8cdb4))

## [0.6.0](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.5.0...mynixos-v0.6.0) (2026-03-19)


### Features

* **ai:** claude-code-proxy module, ollama enable option, openclaw provider auto-detect ([93e1f72](https://github.com/i-am-logger/mynixos/commit/93e1f7245f5860f8dd7126360b4d20569c3aa8db))
* **ai:** GPU-agnostic ollama + openclaw gateway module ([680d33e](https://github.com/i-am-logger/mynixos/commit/680d33e20dbeacacdf3b7b5fbd19413416ef6c4d))
* **claude-code:** add cloneConfigRepo option for syncing ~/.claude across machines ([2422934](https://github.com/i-am-logger/mynixos/commit/242293464aa87effeb7579d8d86d1f7ccc658824))
* **claude-proxy:** use claude-code-proxy 0.3.0 from crates.io ([6cc4857](https://github.com/i-am-logger/mynixos/commit/6cc4857a3533373917b911052e18fc5cfd166108))
* **claude-proxy:** use claude-proxy 0.2.0 from crates.io ([ff894e9](https://github.com/i-am-logger/mynixos/commit/ff894e90c2d4544b2ccefb536e9a2b6e8a4239db))


### Bug Fixes

* statix + treefmt lint warnings in AI modules ([8da40cd](https://github.com/i-am-logger/mynixos/commit/8da40cdf9cba8f780a42d2b309cf1f3c163947e4))
* use stateDir variable, fix treefmt formatting in AI modules ([a6bd304](https://github.com/i-am-logger/mynixos/commit/a6bd3048d4f4c89484aca012c767ddfd29a4bf15))

## [0.5.0](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.4.0...mynixos-v0.5.0) (2026-03-18)


### Features

* architecture review fixes, network defense expansion, and input deduplication ([83d7cfe](https://github.com/i-am-logger/mynixos/commit/83d7cfecc894c4c1739ee13893fb489af6a64cec))

## [0.4.0](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.3.0...mynixos-v0.4.0) (2026-03-17)


### Features

* add network defense docs and rename TSCM to network defense ([2e71ee5](https://github.com/i-am-logger/mynixos/commit/2e71ee59a1714716e1efbe6992c86e16c6cde312))

## [0.3.0](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.2.0...mynixos-v0.3.0) (2026-03-17)


### Features

* add hypr-vogix demo video and recording script ([3078ebb](https://github.com/i-am-logger/mynixos/commit/3078ebb6beaa4ef193ab2cc6c55fa01e65afdb64))

## [0.2.0](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.1.6...mynixos-v0.2.0) (2026-03-17)


### Features

* add network monitoring module (TSCM) ([1906c76](https://github.com/i-am-logger/mynixos/commit/1906c76086099aac998a601916b72df9b78679b1))
* integrate hypr-vogix as my.theming.hypr-vogix ([acb461e](https://github.com/i-am-logger/mynixos/commit/acb461ebcacd2c92e581dc429dffaacd3247c370))


### Bug Fixes

* updates ([efd91ed](https://github.com/i-am-logger/mynixos/commit/efd91ed90f440f8327bbb5efc3713f29579117a1))

## [0.1.6](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.1.5...mynixos-v0.1.6) (2026-03-13)


### Bug Fixes

* remove pkgs from option-definition time to prevent infinite recursion ([#76](https://github.com/i-am-logger/mynixos/issues/76)) ([1950d93](https://github.com/i-am-logger/mynixos/commit/1950d936e2cfb9633695429085cfbd0508f1f14d)), closes [#75](https://github.com/i-am-logger/mynixos/issues/75)

## [0.1.5](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.1.4...mynixos-v0.1.5) (2026-03-13)


### Bug Fixes

* add CI concurrency to cancel stale workflow runs ([d406df7](https://github.com/i-am-logger/mynixos/commit/d406df7ca1a20d54e5c3a5d2e009ce52227fb5a3))
* correct app option paths and add missing terminal options ([99d9e0d](https://github.com/i-am-logger/mynixos/commit/99d9e0d274bac3ba4db423a7119a1177961f14a9))
* force Node.js 24 for GitHub Actions runners ([453b1e7](https://github.com/i-am-logger/mynixos/commit/453b1e7547990d7d8deb842ebb4f65008945a9a7))
* make refactor commits trigger minor version bumps ([1c04508](https://github.com/i-am-logger/mynixos/commit/1c045086bc14af9ccddb789211e340408be71f7d))
* update GitHub Actions to Node.js 24 compatible versions ([547547b](https://github.com/i-am-logger/mynixos/commit/547547b1e346d4b20e27202f5c1aa2c60554b9c3))


### Code Refactoring

* add browser dependency guard for webapps ([#71](https://github.com/i-am-logger/mynixos/issues/71)) ([c6c78bf](https://github.com/i-am-logger/mynixos/commit/c6c78bf24c054fe835196659bf0d77232bd2e3c2)), closes [#52](https://github.com/i-am-logger/mynixos/issues/52)
* add path validation for persistence options ([#65](https://github.com/i-am-logger/mynixos/issues/65)) ([a189d09](https://github.com/i-am-logger/mynixos/commit/a189d0900fb7c2be62edf40a17eef131e7684856)), closes [#49](https://github.com/i-am-logger/mynixos/issues/49)
* add typed options for common Hyprland settings ([#69](https://github.com/i-am-logger/mynixos/issues/69)) ([e80b5bb](https://github.com/i-am-logger/mynixos/commit/e80b5bb1b2b9072725875e15de3d139105753d57)), closes [#48](https://github.com/i-am-logger/mynixos/issues/48)
* extract shared flake discovery script ([#59](https://github.com/i-am-logger/mynixos/issues/59)) ([59ef81b](https://github.com/i-am-logger/mynixos/commit/59ef81b40d3cf3613583f7319fda9b830b400ac1)), closes [#43](https://github.com/i-am-logger/mynixos/issues/43)
* remove commented-out stylix configuration ([#56](https://github.com/i-am-logger/mynixos/issues/56)) ([fd38b30](https://github.com/i-am-logger/mynixos/commit/fd38b30058a8963694366b45f85a56465b792b7f)), closes [#42](https://github.com/i-am-logger/mynixos/issues/42)
* remove dead appHelpers.shouldEnable API ([#55](https://github.com/i-am-logger/mynixos/issues/55)) ([3b8fe2c](https://github.com/i-am-logger/mynixos/commit/3b8fe2cec4e9130161408f6a4797272df749b60d)), closes [#41](https://github.com/i-am-logger/mynixos/issues/41)
* standardize app module enable check pattern ([#63](https://github.com/i-am-logger/mynixos/issues/63)) ([9cd0df3](https://github.com/i-am-logger/mynixos/commit/9cd0df3ec7a535187bf058aa1e37d6e11a30967a)), closes [#46](https://github.com/i-am-logger/mynixos/issues/46)
* standardize directory naming to kebab-case ([#72](https://github.com/i-am-logger/mynixos/issues/72)) ([11fceb8](https://github.com/i-am-logger/mynixos/commit/11fceb8d8813b2a2f36da1a477f7423e9e763dca)), closes [#51](https://github.com/i-am-logger/mynixos/issues/51)
* standardize feature flag derivation pattern ([#68](https://github.com/i-am-logger/mynixos/issues/68)) ([ff90cd0](https://github.com/i-am-logger/mynixos/commit/ff90cd0f65aec0d7d7bc2047c5958e771a57ad7f)), closes [#50](https://github.com/i-am-logger/mynixos/issues/50)


### Documentation

* add product overview document ([#73](https://github.com/i-am-logger/mynixos/issues/73)) ([205a3a1](https://github.com/i-am-logger/mynixos/commit/205a3a1f99f242575f662d1b85796ef77734e271))
* update README with version badge and current features ([#57](https://github.com/i-am-logger/mynixos/issues/57)) ([2e3eed4](https://github.com/i-am-logger/mynixos/commit/2e3eed4590c0e6bc07b0b517e1ca345d920bee57)), closes [#54](https://github.com/i-am-logger/mynixos/issues/54)

## [0.1.4](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.1.3...mynixos-v0.1.4) (2026-03-13)


### Code Refactoring

* extract activeUsers helper for filterAttrs fullName pattern ([8d4291b](https://github.com/i-am-logger/mynixos/commit/8d4291bdf492c18ff22f5cf8653b30ca47b5c2b0))
* extract activeUsers helper for filterAttrs fullName pattern ([25392ce](https://github.com/i-am-logger/mynixos/commit/25392cee549ce7bdaf9c691d87ee2ee31f202e17)), closes [#45](https://github.com/i-am-logger/mynixos/issues/45)
* replace attrsOf anything with proper types ([b8ebe41](https://github.com/i-am-logger/mynixos/commit/b8ebe4159a264e42dcb3cb4ba1be4c7579ed0238))
* replace attrsOf anything with proper types ([3fcf133](https://github.com/i-am-logger/mynixos/commit/3fcf133a8c9952e51c69f428625e8982aea69ecd)), closes [#47](https://github.com/i-am-logger/mynixos/issues/47)
* standardize allowUnfreePredicate into single source ([f532a7d](https://github.com/i-am-logger/mynixos/commit/f532a7dcc8f27016a7c07310eb1b99cf27382a90))
* standardize allowUnfreePredicate into single source ([45e4d80](https://github.com/i-am-logger/mynixos/commit/45e4d80dfe7258813d474b991c9de645005a29ae)), closes [#44](https://github.com/i-am-logger/mynixos/issues/44)

## [0.1.3](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.1.2...mynixos-v0.1.3) (2026-03-13)


### Bug Fixes

* gate release-please on CI with always() to handle skipped jobs ([bf48a14](https://github.com/i-am-logger/mynixos/commit/bf48a148fb083f11095ee5cea4c92a6592cb7f34))
* make release-please independent of CI jobs to prevent auto-skip ([80a0e34](https://github.com/i-am-logger/mynixos/commit/80a0e34ac9e2b897d8ae962b38104287beecd3a1))

## [0.1.2](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.1.1...mynixos-v0.1.2) (2026-03-13)


### Features

* Add backward-compatible namespace aliases for core and motd ([f9851b1](https://github.com/i-am-logger/mynixos/commit/f9851b1702b69225b399016820f00506c29d170c))
* add claude-code module, fix Hyprland compat, update flake inputs ([a1d3690](https://github.com/i-am-logger/mynixos/commit/a1d3690627ddcbabd0698fa27b33547b94b23a6d))
* Add cooling module options to flake.nix ([ec91cf0](https://github.com/i-am-logger/mynixos/commit/ec91cf0d60942af7ae0191baa6553117c1144a20))
* add HDMI audio EDID firmware and update hyprland config ([c945c56](https://github.com/i-am-logger/mynixos/commit/c945c56239044717068f0d3613ef841dfe8a9cb6))
* Add my.hardware namespace for motherboards, laptops, and cooling ([6926cbb](https://github.com/i-am-logger/mynixos/commit/6926cbbe4408791efbefb5c89913ead2ecefe1c6))
* Add user creation support with groups, avatar, and password ([ecea621](https://github.com/i-am-logger/mynixos/commit/ecea62124ae010a497e88b0000e36971554bdc48))
* Add user-level media and terminal feature categories ([27ee547](https://github.com/i-am-logger/mynixos/commit/27ee547be79ae40a788b30adeef655f9c8f40644))
* add vogix theming support and update vogix input to GitHub ([07c4418](https://github.com/i-am-logger/mynixos/commit/07c441817d6dc03c6787bf69d5010e39e46cdfab))
* added support for ccache ([f247bab](https://github.com/i-am-logger/mynixos/commit/f247bab87d80bfa7c0adb85ad6724cd9fbf381a6))
* change distribution name from nixos to mynixos ([eaa9f00](https://github.com/i-am-logger/mynixos/commit/eaa9f0047616d6769d0764be351915f1db27e430))
* Consolidate development tools and improve opinionated defaults ([a916f3d](https://github.com/i-am-logger/mynixos/commit/a916f3d97209e0a8edd163744d0df0884811cff1))
* github-runner auto-enables k3s directly, no manual setup needed ([f6dd503](https://github.com/i-am-logger/mynixos/commit/f6dd503d3886e6428c44d7b39cfa99a9d6ae4115))
* Hardware module restructuring with composable components ([57f177e](https://github.com/i-am-logger/mynixos/commit/57f177e630f6fe42de100c6426dd3cda24098d1d))
* **hardware:** Add NZXT Kraken Elite 240 RGB cooling module ([6405ddd](https://github.com/i-am-logger/mynixos/commit/6405dddefc9b740bae300f2a5bcfb5d60d6b83ad))
* initial mynixos implementation with typed functional DSL ([e094d09](https://github.com/i-am-logger/mynixos/commit/e094d0982194da2e703881c88017f326fdfc693e))
* Motherboard/laptop modules automatically set cpu/gpu/bluetooth/audio ([58de6ef](https://github.com/i-am-logger/mynixos/commit/58de6ef580f6a7b2095c899e8dd105e42b9ab900))
* Move element to user-level configuration ([1ffaf6c](https://github.com/i-am-logger/mynixos/commit/1ffaf6ccf8ce81febd9f7c899dd297c29eea8301))
* Move GitHub config to user.github namespace ([17f5ce4](https://github.com/i-am-logger/mynixos/commit/17f5ce4b04023fd870b81e5e5314e94360d194e2))
* Move signal and slack to user-level configuration ([0da4205](https://github.com/i-am-logger/mynixos/commit/0da4205b8959252700d8e9b1d311deffb2c69ee6))
* Move terminals (kitty, ghostty, wezterm) to user-level ([41931d4](https://github.com/i-am-logger/mynixos/commit/41931d4d78c7f938dab0a11e110e57beacab80f7))
* Populate read-only system flags in graphical/dev/streaming ([f2de256](https://github.com/i-am-logger/mynixos/commit/f2de256ab489633c4d91a795d7c0ef05fa31c451))
* Replace GDM with greetd for minimal Hyprland setup ([253daa2](https://github.com/i-am-logger/mynixos/commit/253daa2ef06f8c7b46ce680c944c53f84203c197))


### Bug Fixes

* add home.activation to automatically import YubiKey GPG keys ([c5dcbca](https://github.com/i-am-logger/mynixos/commit/c5dcbcaeb497ad19a7d9ed29123a731308a38d5b))
* Add my.video.streamdeck namespace and fix streaming module ([cd1130b](https://github.com/i-am-logger/mynixos/commit/cd1130b10039aade009a266cceadac59ffcc18e9))
* address code quality issues from review ([c551e61](https://github.com/i-am-logger/mynixos/commit/c551e61fa167b75abc832bf651338e5ff167eb0c))
* Address critical audit findings and add migration plan ([10a4533](https://github.com/i-am-logger/mynixos/commit/10a4533570bde553e3ba70af55a73cfbb1ad5db0))
* code quality improvements (issues [#11](https://github.com/i-am-logger/mynixos/issues/11)-[#34](https://github.com/i-am-logger/mynixos/issues/34)) ([f849b2d](https://github.com/i-am-logger/mynixos/commit/f849b2da0b95ff148c4241360d42d81328d92fd1))
* Complete architectural refactoring of mynixos (16 fixes across 3 rounds) ([46e5e42](https://github.com/i-am-logger/mynixos/commit/46e5e42192865f5e9aa2d6b14d10dd9d7588d58c))
* disable stylix module due to nixpkgs compatibility issues ([913d8c0](https://github.com/i-am-logger/mynixos/commit/913d8c020e36984de01bbd44e9b23517f4f10322))
* fix app persistence aggregation and distribute hardcoded paths to modules ([a88066a](https://github.com/i-am-logger/mynixos/commit/a88066acf95f99ef7931abf34a3c53f8c75203c4))
* fix CI by removing installer-iso job and formatting nix files ([5281c50](https://github.com/i-am-logger/mynixos/commit/5281c50cd4b3032a913ea1fe47fb030e8b36a5eb))
* Fix laptop module syntax and structure ([1e1ac62](https://github.com/i-am-logger/mynixos/commit/1e1ac62a486d1a0175be36b43215e83429d2b877))
* make cava stylix theming conditional on themes being enabled ([e0d9458](https://github.com/i-am-logger/mynixos/commit/e0d94586e67ce40243d64d488a53423abc6754a2))
* make cava-extended module work when stylix is disabled ([6e8eb4f](https://github.com/i-am-logger/mynixos/commit/6e8eb4fe3448e1ce06c797c9d7255060280589d2))
* Make v4l2loopback kernel module conditional on my.video.virtual.enable ([515cd7d](https://github.com/i-am-logger/mynixos/commit/515cd7d7900cbbc1a1d7581a0e480404597fc9be))
* Merge duplicate environment.systemPackages in github-runner ([e767c9d](https://github.com/i-am-logger/mynixos/commit/e767c9ddf20bee4ed1b8b6ab063e0ebab027d987))
* Merge duplicate systemd.services in github-runner ([227c508](https://github.com/i-am-logger/mynixos/commit/227c50854076546ed55281eb7db20244009e6e23))
* Move enable check into hardware directory modules ([061c097](https://github.com/i-am-logger/mynixos/commit/061c097f2118987484d585f2869608895ea13c9a))
* only disable identitiesOnly when YubiKey is present ([303aea8](https://github.com/i-am-logger/mynixos/commit/303aea8e30d5777188528b293e6634f23eb56ea6))
* pass token to release-please action to fix 401 on release creation ([eaf4268](https://github.com/i-am-logger/mynixos/commit/eaf426806b748581bcfbc9f09e55d1fb5cfbe6c9))
* Prevent infinite recursion in github-runner by requiring development to be enabled ([b99fcf7](https://github.com/i-am-logger/mynixos/commit/b99fcf706222498af1cc019e9f6e3dafdf7ba286))
* Remove conflicting greetd settings merge ([f2e90be](https://github.com/i-am-logger/mynixos/commit/f2e90be1fa89463685c8be1c874c2007c4e85303))
* Remove deprecated modules/ directory ([d7cd3da](https://github.com/i-am-logger/mynixos/commit/d7cd3da1600496a1f1a75d69488c31c7f472c8c0))
* Remove duplicate config (vm.max_map_count, NetworkManager, usbmuxd) ([73de1a0](https://github.com/i-am-logger/mynixos/commit/73de1a058de199be50564aff90ef373b8ba9b1cb))
* Remove duplicate xdg-desktop-portal-hyprland from home packages ([5ee9c5c](https://github.com/i-am-logger/mynixos/commit/5ee9c5c1f59f82c2b8c17954719b265309fccc3b))
* Remove extra closing paren in laptop module ([93563cd](https://github.com/i-am-logger/mynixos/commit/93563cda756a3c78c238f2724bc84791a386bce1))
* Remove k3s config from github-runner, only assert it's enabled ([9be0e0d](https://github.com/i-am-logger/mynixos/commit/9be0e0d5b705d3c96d7504ae8be2c5d921e8fbb3))
* Remove option definitions from CPU/GPU modules to avoid type conflicts ([9bbec68](https://github.com/i-am-logger/mynixos/commit/9bbec687407063497d17e524bd9865258763cd6d))
* Remove ROCm config from motherboard module to avoid attribute conflict ([385866b](https://github.com/i-am-logger/mynixos/commit/385866b80e582eca4e495966b834dd188f243eff))
* Resolve configurationLimit conflict in Legion laptop ([492f914](https://github.com/i-am-logger/mynixos/commit/492f914cf417fd1e758e9a3b165d02fca0e20b21))
* Resolve infinite recursion and undefined cfg in development.nix ([ef95007](https://github.com/i-am-logger/mynixos/commit/ef9500768fba876ca2f6ef2da135f124f7eb9232))
* set CCACHE_DIR system-wide for user ccache access ([87fbac6](https://github.com/i-am-logger/mynixos/commit/87fbac63abe424c9d92d6d5bce8a7b722ebd3606))
* set identitiesOnly = false for GitHub/GitLab/BitBucket to allow gpg-agent SSH keys ([50d9490](https://github.com/i-am-logger/mynixos/commit/50d9490cab300d001045cf150e0344398615a7c5))
* Standardize browser option to types.package for consistency ([42efeea](https://github.com/i-am-logger/mynixos/commit/42efeea49f2d52e624329b5d727ff8d5001ac2d0))
* Update home-manager and fix deprecated options ([ecb4f29](https://github.com/i-am-logger/mynixos/commit/ecb4f294c4fd06a3093d60e1344ef75b7ef11a75))
* Update home-manager deprecated options and add missing applications ([dbc6de2](https://github.com/i-am-logger/mynixos/commit/dbc6de2d113e2ac13ca5b8049936d4ae512b5ae9))
* Update infra modules to use new flattened paths ([69c1bad](https://github.com/i-am-logger/mynixos/commit/69c1bad4c716eb843f25661de1b9c7be902458cc))
* Use conditional imports for hardware wrapper modules ([d4da82a](https://github.com/i-am-logger/mynixos/commit/d4da82a876d39b6a43d330be35496a67a5e36f26))
* use manifest-based release-please config instead of standalone mode ([bcfdb81](https://github.com/i-am-logger/mynixos/commit/bcfdb8144aa14b25471795850f9a2fa3ad8480db))
* use mkDefault for networking.wireless.enable to avoid conflicts ([2464f18](https://github.com/i-am-logger/mynixos/commit/2464f1864553b7a49566af0bdb873b8cdf6ea7df))
* Use regular priority for environment variables to override nixpkgs defaults ([2d3ec4c](https://github.com/i-am-logger/mynixos/commit/2d3ec4cc5493a9e40461f3db448f52c937c11676))
* use systemd user service instead of home.activation for GPG key import ([4ae6d7a](https://github.com/i-am-logger/mynixos/commit/4ae6d7abe5cc6d0c232ed86c0c62175afb3f4c4d))
* **users:** Add missing home and group settings for created users ([872faca](https://github.com/i-am-logger/mynixos/commit/872faca56a58ff0e285c0afb16279d9fc264c902))


### Code Refactoring

* Add flattened API namespaces alongside existing structure ([3eaf5f6](https://github.com/i-am-logger/mynixos/commit/3eaf5f6f3b9c009b659e14f896c896d7e158c27b))
* Add user defaults namespace and fix EDITOR environment variable ([11aad94](https://github.com/i-am-logger/mynixos/commit/11aad941544a4602961bb4f30cbb8b612260a4c0))
* extract flake options to separate files and implement environment API ([7a6242c](https://github.com/i-am-logger/mynixos/commit/7a6242c6be85f253b49f20359cb66a3826030b49))
* Fix architecture violations and improve display manager API ([bc9285c](https://github.com/i-am-logger/mynixos/commit/bc9285c40e3dc849eccab4cf16536729135c64fa))
* Implement consistent user feature API across dev, ai, and webapps ([7bb5abc](https://github.com/i-am-logger/mynixos/commit/7bb5abc556c6d1a1a815724807c34e1edc5fe266))
* Merge my.features.core into my.system namespace ([18680cb](https://github.com/i-am-logger/mynixos/commit/18680cbe5297b67ac3f0f158e81bf8c0cb8b2bd1))
* Move browsers to user-level configuration ([773f984](https://github.com/i-am-logger/mynixos/commit/773f984abd5eee2f8379f5d83c7ae85e53b553a8))
* Move dev system services to my/dev/ ([1be8ff9](https://github.com/i-am-logger/mynixos/commit/1be8ff9059fdcd4ac3976a076f5d8fa3cbc1cecf))
* Move direnv and vscode to user-level apps ([fa39b69](https://github.com/i-am-logger/mynixos/commit/fa39b69ad5c25bcb47fda479dd3abb1262d25041))
* Move editors to user-level configuration ([db6fafe](https://github.com/i-am-logger/mynixos/commit/db6fafea56893a6f767ef0163a8dcb234f596004))
* Move fileManagers, multiplexers, viewers to user-level ([0f05b74](https://github.com/i-am-logger/mynixos/commit/0f05b74e408befd0fa21384eb51ff0f412b895eb))
* Move fileUtils, sysinfo, visualizers to user-level ([4abe380](https://github.com/i-am-logger/mynixos/commit/4abe380c833d75ed9e3ec24b913129166edae80f))
* Move final categories (dev, media, art, network, fun, finance) to user-level ([bfd29d3](https://github.com/i-am-logger/mynixos/commit/bfd29d362949b049a797c656617b4603040d2c88))
* Move github-runner under development feature ([3400909](https://github.com/i-am-logger/mynixos/commit/340090931fad2cd7dc9956a40f0d7b6ed5af9746))
* Move graphical system services to my/graphical/ ([af6080e](https://github.com/i-am-logger/mynixos/commit/af6080e3c97bdd9d37731c424c84460240bc4502))
* Move launchers, sync, utils to user-level ([80f899a](https://github.com/i-am-logger/mynixos/commit/80f899aab7464db617ba7e8ccbf2f91b09bdda84))
* Move shells and prompts to user-level configuration ([d25b645](https://github.com/i-am-logger/mynixos/commit/d25b645203a4eaf5d4f97d7cc556491e2042a45b))
* Move StreamDeck to hardware.peripherals.elgato ([39618de](https://github.com/i-am-logger/mynixos/commit/39618dec9d38161f1913cc387d9eae3b72dce2c5))
* Move TRIM service to storage hardware module ([83461bb](https://github.com/i-am-logger/mynixos/commit/83461bbc2abfd61c4daba1efec30d96f858f217e))
* remove dead terminal options and duplicate package code, guard git module ([036d84c](https://github.com/i-am-logger/mynixos/commit/036d84cc864cb0489332b4e47f2cf334479df748))
* Remove deprecated my.features namespace ([972f942](https://github.com/i-am-logger/mynixos/commit/972f942087600d80cdf8819d60bfd0a65135bede))
* Rename user defaults to environment for consistency ([dc67c77](https://github.com/i-am-logger/mynixos/commit/dc67c775f53d1ff57d83f09bcb3b025402f3fc26))
* Restructure mynixos from modules/ to my/ directory ([637e21d](https://github.com/i-am-logger/mynixos/commit/637e21d24f7f74b1e4b325792cb0f8306c5433f9))
* Separate v4l2loopback system config from user streaming config ([1cc623e](https://github.com/i-am-logger/mynixos/commit/1cc623ee4975cd1c0dcac98c3bff6f3cc4532f28))
* Simplify Docker to user-level (runs as user) ([179f621](https://github.com/i-am-logger/mynixos/commit/179f621fca34e6a91c34b1996045ca4687451120))
* Update webapps and remaining modules to new API ([e16456c](https://github.com/i-am-logger/mynixos/commit/e16456c14b3735057ecaf5ae05247c65b69a16d4))


### Documentation

* add comprehensive README and .gitignore ([664761e](https://github.com/i-am-logger/mynixos/commit/664761ea7cb6ce2f68842e000bae21485302e93e))
* fixed readme,md added contributing ([b7e327e](https://github.com/i-am-logger/mynixos/commit/b7e327e92eee967d82b7992e2e1b9c3d42158618))
* Update learning journals with media/terminal feature task feedback ([7ae18d1](https://github.com/i-am-logger/mynixos/commit/7ae18d174936a308c48d0ea6d009b5b85572019d))


### Miscellaneous

* **master:** release mynixos 0.1.1 ([d2fdcf0](https://github.com/i-am-logger/mynixos/commit/d2fdcf0e59ac50ad74ac9d47d01905e4ff25b8fb))
* **master:** release mynixos 0.1.1 ([81dd771](https://github.com/i-am-logger/mynixos/commit/81dd7714c003a525c9843be19023ea38d3af7a4c))
* update flake inputs ([048dbea](https://github.com/i-am-logger/mynixos/commit/048dbea7c22fd648b6876f88fa92dbb458960024))
* update flake inputs and format helix config ([87765c6](https://github.com/i-am-logger/mynixos/commit/87765c60bef25fc410fd220508078363c074d4f2))

## [0.1.1](https://github.com/i-am-logger/mynixos/compare/mynixos-v0.1.0...mynixos-v0.1.1) (2026-03-12)


### Features

* Add backward-compatible namespace aliases for core and motd ([f9851b1](https://github.com/i-am-logger/mynixos/commit/f9851b1702b69225b399016820f00506c29d170c))
* add claude-code module, fix Hyprland compat, update flake inputs ([a1d3690](https://github.com/i-am-logger/mynixos/commit/a1d3690627ddcbabd0698fa27b33547b94b23a6d))
* Add cooling module options to flake.nix ([ec91cf0](https://github.com/i-am-logger/mynixos/commit/ec91cf0d60942af7ae0191baa6553117c1144a20))
* add HDMI audio EDID firmware and update hyprland config ([c945c56](https://github.com/i-am-logger/mynixos/commit/c945c56239044717068f0d3613ef841dfe8a9cb6))
* Add my.hardware namespace for motherboards, laptops, and cooling ([6926cbb](https://github.com/i-am-logger/mynixos/commit/6926cbbe4408791efbefb5c89913ead2ecefe1c6))
* Add user creation support with groups, avatar, and password ([ecea621](https://github.com/i-am-logger/mynixos/commit/ecea62124ae010a497e88b0000e36971554bdc48))
* Add user-level media and terminal feature categories ([27ee547](https://github.com/i-am-logger/mynixos/commit/27ee547be79ae40a788b30adeef655f9c8f40644))
* add vogix theming support and update vogix input to GitHub ([07c4418](https://github.com/i-am-logger/mynixos/commit/07c441817d6dc03c6787bf69d5010e39e46cdfab))
* added support for ccache ([f247bab](https://github.com/i-am-logger/mynixos/commit/f247bab87d80bfa7c0adb85ad6724cd9fbf381a6))
* change distribution name from nixos to mynixos ([eaa9f00](https://github.com/i-am-logger/mynixos/commit/eaa9f0047616d6769d0764be351915f1db27e430))
* Consolidate development tools and improve opinionated defaults ([a916f3d](https://github.com/i-am-logger/mynixos/commit/a916f3d97209e0a8edd163744d0df0884811cff1))
* github-runner auto-enables k3s directly, no manual setup needed ([f6dd503](https://github.com/i-am-logger/mynixos/commit/f6dd503d3886e6428c44d7b39cfa99a9d6ae4115))
* Hardware module restructuring with composable components ([57f177e](https://github.com/i-am-logger/mynixos/commit/57f177e630f6fe42de100c6426dd3cda24098d1d))
* **hardware:** Add NZXT Kraken Elite 240 RGB cooling module ([6405ddd](https://github.com/i-am-logger/mynixos/commit/6405dddefc9b740bae300f2a5bcfb5d60d6b83ad))
* initial mynixos implementation with typed functional DSL ([e094d09](https://github.com/i-am-logger/mynixos/commit/e094d0982194da2e703881c88017f326fdfc693e))
* Motherboard/laptop modules automatically set cpu/gpu/bluetooth/audio ([58de6ef](https://github.com/i-am-logger/mynixos/commit/58de6ef580f6a7b2095c899e8dd105e42b9ab900))
* Move element to user-level configuration ([1ffaf6c](https://github.com/i-am-logger/mynixos/commit/1ffaf6ccf8ce81febd9f7c899dd297c29eea8301))
* Move GitHub config to user.github namespace ([17f5ce4](https://github.com/i-am-logger/mynixos/commit/17f5ce4b04023fd870b81e5e5314e94360d194e2))
* Move signal and slack to user-level configuration ([0da4205](https://github.com/i-am-logger/mynixos/commit/0da4205b8959252700d8e9b1d311deffb2c69ee6))
* Move terminals (kitty, ghostty, wezterm) to user-level ([41931d4](https://github.com/i-am-logger/mynixos/commit/41931d4d78c7f938dab0a11e110e57beacab80f7))
* Populate read-only system flags in graphical/dev/streaming ([f2de256](https://github.com/i-am-logger/mynixos/commit/f2de256ab489633c4d91a795d7c0ef05fa31c451))
* Replace GDM with greetd for minimal Hyprland setup ([253daa2](https://github.com/i-am-logger/mynixos/commit/253daa2ef06f8c7b46ce680c944c53f84203c197))


### Bug Fixes

* add home.activation to automatically import YubiKey GPG keys ([c5dcbca](https://github.com/i-am-logger/mynixos/commit/c5dcbcaeb497ad19a7d9ed29123a731308a38d5b))
* Add my.video.streamdeck namespace and fix streaming module ([cd1130b](https://github.com/i-am-logger/mynixos/commit/cd1130b10039aade009a266cceadac59ffcc18e9))
* Address critical audit findings and add migration plan ([10a4533](https://github.com/i-am-logger/mynixos/commit/10a4533570bde553e3ba70af55a73cfbb1ad5db0))
* Complete architectural refactoring of mynixos (16 fixes across 3 rounds) ([46e5e42](https://github.com/i-am-logger/mynixos/commit/46e5e42192865f5e9aa2d6b14d10dd9d7588d58c))
* disable stylix module due to nixpkgs compatibility issues ([913d8c0](https://github.com/i-am-logger/mynixos/commit/913d8c020e36984de01bbd44e9b23517f4f10322))
* fix app persistence aggregation and distribute hardcoded paths to modules ([a88066a](https://github.com/i-am-logger/mynixos/commit/a88066acf95f99ef7931abf34a3c53f8c75203c4))
* fix CI by removing installer-iso job and formatting nix files ([5281c50](https://github.com/i-am-logger/mynixos/commit/5281c50cd4b3032a913ea1fe47fb030e8b36a5eb))
* Fix laptop module syntax and structure ([1e1ac62](https://github.com/i-am-logger/mynixos/commit/1e1ac62a486d1a0175be36b43215e83429d2b877))
* make cava stylix theming conditional on themes being enabled ([e0d9458](https://github.com/i-am-logger/mynixos/commit/e0d94586e67ce40243d64d488a53423abc6754a2))
* make cava-extended module work when stylix is disabled ([6e8eb4f](https://github.com/i-am-logger/mynixos/commit/6e8eb4fe3448e1ce06c797c9d7255060280589d2))
* Make v4l2loopback kernel module conditional on my.video.virtual.enable ([515cd7d](https://github.com/i-am-logger/mynixos/commit/515cd7d7900cbbc1a1d7581a0e480404597fc9be))
* Merge duplicate environment.systemPackages in github-runner ([e767c9d](https://github.com/i-am-logger/mynixos/commit/e767c9ddf20bee4ed1b8b6ab063e0ebab027d987))
* Merge duplicate systemd.services in github-runner ([227c508](https://github.com/i-am-logger/mynixos/commit/227c50854076546ed55281eb7db20244009e6e23))
* Move enable check into hardware directory modules ([061c097](https://github.com/i-am-logger/mynixos/commit/061c097f2118987484d585f2869608895ea13c9a))
* only disable identitiesOnly when YubiKey is present ([303aea8](https://github.com/i-am-logger/mynixos/commit/303aea8e30d5777188528b293e6634f23eb56ea6))
* Prevent infinite recursion in github-runner by requiring development to be enabled ([b99fcf7](https://github.com/i-am-logger/mynixos/commit/b99fcf706222498af1cc019e9f6e3dafdf7ba286))
* Remove conflicting greetd settings merge ([f2e90be](https://github.com/i-am-logger/mynixos/commit/f2e90be1fa89463685c8be1c874c2007c4e85303))
* Remove deprecated modules/ directory ([d7cd3da](https://github.com/i-am-logger/mynixos/commit/d7cd3da1600496a1f1a75d69488c31c7f472c8c0))
* Remove duplicate config (vm.max_map_count, NetworkManager, usbmuxd) ([73de1a0](https://github.com/i-am-logger/mynixos/commit/73de1a058de199be50564aff90ef373b8ba9b1cb))
* Remove duplicate xdg-desktop-portal-hyprland from home packages ([5ee9c5c](https://github.com/i-am-logger/mynixos/commit/5ee9c5c1f59f82c2b8c17954719b265309fccc3b))
* Remove extra closing paren in laptop module ([93563cd](https://github.com/i-am-logger/mynixos/commit/93563cda756a3c78c238f2724bc84791a386bce1))
* Remove k3s config from github-runner, only assert it's enabled ([9be0e0d](https://github.com/i-am-logger/mynixos/commit/9be0e0d5b705d3c96d7504ae8be2c5d921e8fbb3))
* Remove option definitions from CPU/GPU modules to avoid type conflicts ([9bbec68](https://github.com/i-am-logger/mynixos/commit/9bbec687407063497d17e524bd9865258763cd6d))
* Remove ROCm config from motherboard module to avoid attribute conflict ([385866b](https://github.com/i-am-logger/mynixos/commit/385866b80e582eca4e495966b834dd188f243eff))
* Resolve configurationLimit conflict in Legion laptop ([492f914](https://github.com/i-am-logger/mynixos/commit/492f914cf417fd1e758e9a3b165d02fca0e20b21))
* Resolve infinite recursion and undefined cfg in development.nix ([ef95007](https://github.com/i-am-logger/mynixos/commit/ef9500768fba876ca2f6ef2da135f124f7eb9232))
* set CCACHE_DIR system-wide for user ccache access ([87fbac6](https://github.com/i-am-logger/mynixos/commit/87fbac63abe424c9d92d6d5bce8a7b722ebd3606))
* set identitiesOnly = false for GitHub/GitLab/BitBucket to allow gpg-agent SSH keys ([50d9490](https://github.com/i-am-logger/mynixos/commit/50d9490cab300d001045cf150e0344398615a7c5))
* Standardize browser option to types.package for consistency ([42efeea](https://github.com/i-am-logger/mynixos/commit/42efeea49f2d52e624329b5d727ff8d5001ac2d0))
* Update home-manager and fix deprecated options ([ecb4f29](https://github.com/i-am-logger/mynixos/commit/ecb4f294c4fd06a3093d60e1344ef75b7ef11a75))
* Update home-manager deprecated options and add missing applications ([dbc6de2](https://github.com/i-am-logger/mynixos/commit/dbc6de2d113e2ac13ca5b8049936d4ae512b5ae9))
* Update infra modules to use new flattened paths ([69c1bad](https://github.com/i-am-logger/mynixos/commit/69c1bad4c716eb843f25661de1b9c7be902458cc))
* Use conditional imports for hardware wrapper modules ([d4da82a](https://github.com/i-am-logger/mynixos/commit/d4da82a876d39b6a43d330be35496a67a5e36f26))
* use manifest-based release-please config instead of standalone mode ([bcfdb81](https://github.com/i-am-logger/mynixos/commit/bcfdb8144aa14b25471795850f9a2fa3ad8480db))
* use mkDefault for networking.wireless.enable to avoid conflicts ([2464f18](https://github.com/i-am-logger/mynixos/commit/2464f1864553b7a49566af0bdb873b8cdf6ea7df))
* Use regular priority for environment variables to override nixpkgs defaults ([2d3ec4c](https://github.com/i-am-logger/mynixos/commit/2d3ec4cc5493a9e40461f3db448f52c937c11676))
* use systemd user service instead of home.activation for GPG key import ([4ae6d7a](https://github.com/i-am-logger/mynixos/commit/4ae6d7abe5cc6d0c232ed86c0c62175afb3f4c4d))
* **users:** Add missing home and group settings for created users ([872faca](https://github.com/i-am-logger/mynixos/commit/872faca56a58ff0e285c0afb16279d9fc264c902))


### Code Refactoring

* Add flattened API namespaces alongside existing structure ([3eaf5f6](https://github.com/i-am-logger/mynixos/commit/3eaf5f6f3b9c009b659e14f896c896d7e158c27b))
* Add user defaults namespace and fix EDITOR environment variable ([11aad94](https://github.com/i-am-logger/mynixos/commit/11aad941544a4602961bb4f30cbb8b612260a4c0))
* extract flake options to separate files and implement environment API ([7a6242c](https://github.com/i-am-logger/mynixos/commit/7a6242c6be85f253b49f20359cb66a3826030b49))
* Fix architecture violations and improve display manager API ([bc9285c](https://github.com/i-am-logger/mynixos/commit/bc9285c40e3dc849eccab4cf16536729135c64fa))
* Implement consistent user feature API across dev, ai, and webapps ([7bb5abc](https://github.com/i-am-logger/mynixos/commit/7bb5abc556c6d1a1a815724807c34e1edc5fe266))
* Merge my.features.core into my.system namespace ([18680cb](https://github.com/i-am-logger/mynixos/commit/18680cbe5297b67ac3f0f158e81bf8c0cb8b2bd1))
* Move browsers to user-level configuration ([773f984](https://github.com/i-am-logger/mynixos/commit/773f984abd5eee2f8379f5d83c7ae85e53b553a8))
* Move dev system services to my/dev/ ([1be8ff9](https://github.com/i-am-logger/mynixos/commit/1be8ff9059fdcd4ac3976a076f5d8fa3cbc1cecf))
* Move direnv and vscode to user-level apps ([fa39b69](https://github.com/i-am-logger/mynixos/commit/fa39b69ad5c25bcb47fda479dd3abb1262d25041))
* Move editors to user-level configuration ([db6fafe](https://github.com/i-am-logger/mynixos/commit/db6fafea56893a6f767ef0163a8dcb234f596004))
* Move fileManagers, multiplexers, viewers to user-level ([0f05b74](https://github.com/i-am-logger/mynixos/commit/0f05b74e408befd0fa21384eb51ff0f412b895eb))
* Move fileUtils, sysinfo, visualizers to user-level ([4abe380](https://github.com/i-am-logger/mynixos/commit/4abe380c833d75ed9e3ec24b913129166edae80f))
* Move final categories (dev, media, art, network, fun, finance) to user-level ([bfd29d3](https://github.com/i-am-logger/mynixos/commit/bfd29d362949b049a797c656617b4603040d2c88))
* Move github-runner under development feature ([3400909](https://github.com/i-am-logger/mynixos/commit/340090931fad2cd7dc9956a40f0d7b6ed5af9746))
* Move graphical system services to my/graphical/ ([af6080e](https://github.com/i-am-logger/mynixos/commit/af6080e3c97bdd9d37731c424c84460240bc4502))
* Move launchers, sync, utils to user-level ([80f899a](https://github.com/i-am-logger/mynixos/commit/80f899aab7464db617ba7e8ccbf2f91b09bdda84))
* Move shells and prompts to user-level configuration ([d25b645](https://github.com/i-am-logger/mynixos/commit/d25b645203a4eaf5d4f97d7cc556491e2042a45b))
* Move StreamDeck to hardware.peripherals.elgato ([39618de](https://github.com/i-am-logger/mynixos/commit/39618dec9d38161f1913cc387d9eae3b72dce2c5))
* Move TRIM service to storage hardware module ([83461bb](https://github.com/i-am-logger/mynixos/commit/83461bbc2abfd61c4daba1efec30d96f858f217e))
* remove dead terminal options and duplicate package code, guard git module ([036d84c](https://github.com/i-am-logger/mynixos/commit/036d84cc864cb0489332b4e47f2cf334479df748))
* Remove deprecated my.features namespace ([972f942](https://github.com/i-am-logger/mynixos/commit/972f942087600d80cdf8819d60bfd0a65135bede))
* Rename user defaults to environment for consistency ([dc67c77](https://github.com/i-am-logger/mynixos/commit/dc67c775f53d1ff57d83f09bcb3b025402f3fc26))
* Restructure mynixos from modules/ to my/ directory ([637e21d](https://github.com/i-am-logger/mynixos/commit/637e21d24f7f74b1e4b325792cb0f8306c5433f9))
* Separate v4l2loopback system config from user streaming config ([1cc623e](https://github.com/i-am-logger/mynixos/commit/1cc623ee4975cd1c0dcac98c3bff6f3cc4532f28))
* Simplify Docker to user-level (runs as user) ([179f621](https://github.com/i-am-logger/mynixos/commit/179f621fca34e6a91c34b1996045ca4687451120))
* Update webapps and remaining modules to new API ([e16456c](https://github.com/i-am-logger/mynixos/commit/e16456c14b3735057ecaf5ae05247c65b69a16d4))


### Documentation

* add comprehensive README and .gitignore ([664761e](https://github.com/i-am-logger/mynixos/commit/664761ea7cb6ce2f68842e000bae21485302e93e))
* fixed readme,md added contributing ([b7e327e](https://github.com/i-am-logger/mynixos/commit/b7e327e92eee967d82b7992e2e1b9c3d42158618))
* Update learning journals with media/terminal feature task feedback ([7ae18d1](https://github.com/i-am-logger/mynixos/commit/7ae18d174936a308c48d0ea6d009b5b85572019d))


### Miscellaneous

* update flake inputs ([048dbea](https://github.com/i-am-logger/mynixos/commit/048dbea7c22fd648b6876f88fa92dbb458960024))
* update flake inputs and format helix config ([87765c6](https://github.com/i-am-logger/mynixos/commit/87765c60bef25fc410fd220508078363c074d4f2))

## [Unreleased]

### Removed (BREAKING CHANGE)

- **Removed `my.apps.*` namespace** - Use `my.users.<name>.apps.*` instead
  - The system-level `my.apps` namespace has been removed to eliminate duplication and confusion
  - All app configurations are now per-user via `my.users.<name>.apps.*`
  - This reduces flake.nix by 205 lines and provides clearer semantics
  - **Migration:** Change `my.apps.browsers.brave` to `my.users.<your-name>.apps.browsers.brave`
  - **Rationale:** Apps are inherently user preferences, not system-wide settings
  - Related fixes: alacritty and warp terminal modules now properly check per-user config

### Fixed

- **Terminal app namespace bugs** (alacritty, warp)
  - Fixed modules incorrectly using system-level `config.my.apps.terminals`
  - Now properly check per-user `userCfg.apps.terminals.*`
  - Prevents apps from being installed globally when only one user enables them

- **Removed deprecated options**
  - `my.hostname` (use `my.system.hostname`)
  - `my.users.<name>.githubUsername` (use `my.users.<name>.github.username`)
  - `my.users.<name>.editor` string (use `my.users.<name>.environment.editor` package)
  - `my.users.<name>.browser` string (use `my.users.<name>.environment.browser` package)

- **Impermanence Firefox persistence**
  - Changed from checking `config.my.apps.browsers.firefox` (wrong namespace)
  - Now unconditionally persists `.mozilla` directory (simpler and more reliable)

- **StreamDeck installation scope**
  - Changed from installing for ALL users when hardware enabled
  - Now only installs for users with `graphical.streaming.enable = true`
  - Prevents unnecessary packages for non-streaming users

### Added

- **Complete flake.nix Migration (Phases 1-4)**
  - **Phase 1**: Removed `my.apps.*` namespace (-205 lines)
  - **Phase 2**: Extracted all system options to 17 organized files (-1,528 lines)
  - **Phase 3**: Split users.nix into 10 specialized subdirectory files
  - **Phase 4**: Created reusable app option library (lib/app-options.nix)
  - **Final result**: flake.nix reduced from 2,018 to 259 lines (87.2% reduction)
  - **Total extracted**: 1,906 lines across 28 organized option files

- **New Directory Structure**
  - `options/` - All option definitions organized by namespace
  - `options/users/` - User-specific options in 10 focused files
  - `lib/app-options.nix` - Reusable library for app option patterns
  - Clean separation of concerns and improved maintainability

- **FLAKE_MIGRATION_PLAN.md**
  - Comprehensive plan for extracting flake.nix option definitions
  - All phases successfully completed
  - Exceeded targets (goal: 800-1000 lines, achieved: 259 lines)

## [0.1.0] - 2025-12-06

### Added

- Initial release of mynixos typed functional DSL
- Comprehensive hardware auto-detection (motherboards, laptops, CPUs, GPUs, peripherals)
- Feature-based configuration system (graphical, dev, ai, streaming, security)
- User-level configuration with opinionated defaults
- Impermanence support with automatic persistence
- YubiKey integration for SSH and GPG
- Secure boot support via Lanzaboote
- K3s and GitHub Actions runner infrastructure
- Stylix theming integration
- Home-manager integration with per-user packages
- AMD ROCm support for AI workloads (Ollama)
- OBS Studio streaming setup with virtual camera
- Hyprland window manager with opinionated defaults

---

**Note:** This project follows the philosophy that the API is unstable during initial development.
Breaking changes are acceptable and will be documented in this changelog.
