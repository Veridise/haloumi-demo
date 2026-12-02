# Haloumi Demo

This repository prepares a demo of extracting Keccak/SHA3 using Haloumi and
Midnight `midnight-zk-stdlib-v3.0.0-rc.2` (`midnight-proofs 0.9.0-rc.2`).

## Setup

Run the `prepare.sh` script to prepare the environment. This script will:

1. Installs `cargo-haloumi` from [Haloumi PR #37](https://github.com/project-llzk/haloumi/pull/37) at commit `ad60af5`.
2. Clones `sha3-circuit` at the commit used to create the patch.
3. Apply a patch that adds the extraction harnesses and Haloumi's configuration.
4. Runs `direnv allow` to install the necessary dependencies.

The patch pins Midnight to the rc.2 release commit and Haloumi to PR #37's
commit. The PR is required until its Midnight 0.9 changes are released.
If an older `sha3-circuit` checkout already exists, move it aside before
running `prepare.sh`; the script checks for the new patch and preserves that
checkout.


To check that everything builds properly, go to the `sha3-circuit` directory and run the following command:

```
RUST_LOG=info cargo haloumi --dry-run
```

That command will build the extractor on the fly, applying the configuration.
The `--dry-run` flag stops the tool right before extracting. To actually run the extractor,
run `RUST_LOG=info cargo haloumi` from the same directory.

Pass the `--help` flag for a complete list of CLI parameters.


## What's Happening While the Tool Runs

1. The `sha3-circuit` crate is copied to a temporary workspace under `sha3-circuit/target/haloumi/.crates`.
2. The tool patches `midnight-proofs` with the Midnight 0.9 integration spec in `sha3-circuit/.haloumi/specs`.
3. It injects a runner binary that loads all the harnesses and runs the extractor (similar in concept to `cargo test`).
4. It compiles and executes the runner binary.
5. The extractor inside the runner synthesizes the circuit defined in each harness and emits the IR.
6. The generated IR is in `target/haloumi/llzk` for LLZK and `target/haloumi/picus` for Picus.

### Outputs

The extractor writes both LLZK and Picus output for all seven harnesses. To
convert LLZK to PCL, use `llzk-opt` and `llzk-translate`.

## Stuff to Highlight Inside `sha3-circuit`

### `.haloumi/specs/midnight-proofs.toml`

This integrates Midnight 0.9's Halo2 crate with Haloumi. The tool applies the
spec on the fly, so the upstream crate needs no manual edits. The spec comes
from Haloumi PR #37.

### `.haloumi/cfg.toml`

This selects the extraction feature, backends, and the extractor runner from
Haloumi PR #37.

### `src/sha3_256_gadget.rs` Lines 234–359

This is one of the harnesses that we ported from the old extractor. The new model revolves around defining the harnesses next to the circuit itself. We plan to leverage macros similar to the one used for defining groups (`picus::group`).

### `src/lib.rs`

This includes supporting code for working with their lookups, including the code that gets injected to represent every lookup and the special Picus modules `Spread` and `Unspread`.

It also includes the gate callbacks (the `gate_callbacks` module), which every harness passes to `extract_circuit_with_callbacks`. The packed Keccak chip splits noisy spread words into clean parts with its `"bootstrap constraint"` gate, `acc[r+1] = 2·acc[r] + part[r+1]`. Picus can't derive that the parts are unique from range bounds alone, so on each row where the gate is enabled, the `BootstrapAxioms` pattern emits the gate's constraint plus one axiom:

```
det(acc[r+1]) → det(acc[r]) ∧ det(part[r+1])
```

The pattern reads the cells off the gate's polynomial and fails if the polynomial has any other shape. `keccakf` gets 2,065 of these axioms, which replace about 550K lookup-based ones. Gate callbacks were merged in Haloumi [PR #33](https://github.com/project-llzk/haloumi/pull/33). The rc.2 extraction produces Picus output; that output still needs independent verification.
